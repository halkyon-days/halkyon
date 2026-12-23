package one.halky.taygete

import android.content.Context
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Handler
import android.os.Looper
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import java.io.File
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin

/**
 * Plays what [MusicConductor] chooses in the recording service (ADR 0030, D47, D48): a track
 * through Media3's ExoPlayer at the speed asked, its pitch kept; a new one faded over from the
 * one playing in 3 s, by a second player; [onEnded] once a track ends. The player playing holds
 * the audio focus, so the cues duck it. The metronome is a click looped by an [AudioTrack].
 * On the service's thread.
 */
class MusicPlayer(private val context: Context, private val onEnded: () -> Unit) {
  private val handler = Handler(Looper.getMainLooper())
  private val attributes =
    AudioAttributes.Builder().setUsage(C.USAGE_MEDIA).setContentType(C.AUDIO_CONTENT_TYPE_MUSIC).build()
  private var current: ExoPlayer? = null
  private var fading: ExoPlayer? = null
  private var fade: Runnable? = null
  private var metronome: AudioTrack? = null
  private var paused = false

  fun act(action: MusicAction) {
    when (action) {
      is MusicAction.Play -> play(action.track, action.speed, action.fade)
      is MusicAction.Speed -> current?.playbackParameters = PlaybackParameters(action.speed.toFloat())
      is MusicAction.Metronome -> tick(action.spm)
    }
  }

  /** Stops for a pause the person made, until [resume]. */
  fun pause() {
    paused = true
    fading?.pause()
    current?.pause()
    metronome?.pause()
  }

  fun resume() {
    paused = false
    current?.play()
    metronome?.play()
  }

  fun close() {
    fade?.let(handler::removeCallbacks)
    fading?.release()
    fading = null
    current?.release()
    current = null
    metronome?.release()
    metronome = null
  }

  private fun player(track: BeatTrack, speed: Double, focus: Boolean): ExoPlayer =
    ExoPlayer.Builder(context).build().apply {
      setAudioAttributes(attributes, focus)
      setMediaItem(MediaItem.fromUri(File(track.path).toURI().toString()))
      playbackParameters = PlaybackParameters(speed.toFloat())
      addListener(
        object : Player.Listener {
          override fun onPlaybackStateChanged(state: Int) {
            if (state == Player.STATE_ENDED && this@apply === current) onEnded()
          }

          override fun onPlayerError(error: androidx.media3.common.PlaybackException) {
            // A file that won't play is skipped, as if it had ended.
            if (this@apply === current) onEnded()
          }
        },
      )
      prepare()
      playWhenReady = !paused
    }

  private fun play(track: BeatTrack, speed: Double, crossfade: Boolean) {
    fade?.let(handler::removeCallbacks)
    fading?.release()
    fading = null
    val before = current
    if (!crossfade || before == null) {
      before?.release()
      current = player(track, speed, focus = true)
      return
    }
    // The new one plays without the focus until the old one lets it go.
    val next = player(track, speed, focus = false).apply { volume = 0f }
    fading = before
    current = next
    val steps = 30
    var step = 0
    fade =
      object : Runnable {
        override fun run() {
          step++
          val share = step.toFloat() / steps
          next.volume = share
          before.volume = 1 - share
          if (step < steps) {
            handler.postDelayed(this, 100)
          } else {
            before.release()
            if (fading === before) fading = null
            next.setAudioAttributes(attributes, true)
          }
        }
      }.also { handler.postDelayed(it, 100) }
  }

  /** Loops a click at [spm] clicks a minute. */
  private fun tick(spm: Int) {
    metronome?.release()
    val rate = 44_100
    val length = rate * 60 / spm.coerceIn(60, 240)
    val samples =
      ShortArray(length) { i ->
        val t = i.toDouble() / rate
        if (t > 0.03) 0 else (sin(2 * PI * 1_500 * t) * exp(-t * 150) * 12_000).toInt().toShort()
      }
    metronome =
      AudioTrack.Builder()
        .setAudioAttributes(
          android.media.AudioAttributes.Builder()
            .setUsage(android.media.AudioAttributes.USAGE_MEDIA)
            .setContentType(android.media.AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build(),
        )
        .setAudioFormat(
          AudioFormat.Builder()
            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
            .setSampleRate(rate)
            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
            .build(),
        )
        .setTransferMode(AudioTrack.MODE_STATIC)
        .setBufferSizeInBytes(length * 2)
        .build()
        .apply {
          write(samples, 0, length)
          setLoopPoints(0, length, -1)
          if (!paused) play()
        }
  }
}
