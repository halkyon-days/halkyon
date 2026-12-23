package one.halky.taygete

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import java.util.Locale

/**
 * A recording's cues: a plan's (ADR 0030, D42), a tone and a vibration as a
 * step changes, a short tone for each of a timed step's last seconds, a
 * double vibration off target; a route's (D45), a tone before a turn, a
 * double vibration off the route, a tone back on it; and a spoken line where
 * the phone has a text-to-speech engine, the distance's announcement (D49)
 * after whatever is being said (GrapheneOS ships none; RHVoice or
 * eSpeak give one), other sound ducked while it speaks.
 */
class Cues(context: Context, locale: String?) : TextToSpeech.OnInitListener {
  private val audio = context.getSystemService(AudioManager::class.java)
  private val tones = runCatching { ToneGenerator(AudioManager.STREAM_MUSIC, 90) }.getOrNull()
  private val vibrator: Vibrator? =
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
      context.getSystemService(VibratorManager::class.java)?.defaultVibrator
    } else {
      @Suppress("DEPRECATION")
      context.getSystemService(Vibrator::class.java)
    }
  private val language = locale?.let(Locale::forLanguageTag)
  private val speech = TextToSpeech(context.applicationContext, this)
  private var speaks = false
  private val handler = Handler(Looper.getMainLooper())
  private val attributes =
    AudioAttributes.Builder()
      .setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE)
      .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
      .build()
  private val focus =
    AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK).setAudioAttributes(attributes).build()

  override fun onInit(status: Int) {
    if (status != TextToSpeech.SUCCESS) return
    val available = language?.let { speech.isLanguageAvailable(it) >= TextToSpeech.LANG_AVAILABLE } ?: true
    if (language != null && available) speech.language = language
    speech.setAudioAttributes(attributes)
    speech.setOnUtteranceProgressListener(
      object : UtteranceProgressListener() {
        override fun onStart(utteranceId: String?) {}

        override fun onDone(utteranceId: String?) {
          audio.abandonAudioFocusRequest(focus)
        }

        @Deprecated("Deprecated in Java")
        override fun onError(utteranceId: String?) {
          audio.abandonAudioFocusRequest(focus)
        }
      },
    )
    speaks = available
  }

  /** A step changed, or the plan is done; [say] spoken. */
  fun change(say: String) {
    tones?.startTone(ToneGenerator.TONE_PROP_BEEP2, 400)
    vibrate(longArrayOf(0, 400))
    speak(say)
  }

  fun countdown() {
    tones?.startTone(ToneGenerator.TONE_PROP_BEEP, 150)
  }

  fun offTarget(say: String) {
    vibrate(longArrayOf(0, 150, 120, 150))
    speak(say)
  }

  /** A turn of the route ahead. */
  fun turn(say: String) {
    tones?.startTone(ToneGenerator.TONE_PROP_ACK, 300)
    // Spoken once the tone has sounded.
    handler.postDelayed({ speak(say) }, 400)
  }

  fun offRoute(say: String) {
    vibrate(longArrayOf(0, 150, 120, 150))
    speak(say)
  }

  fun rejoined(say: String) {
    tones?.startTone(ToneGenerator.TONE_PROP_ACK, 300)
    handler.postDelayed({ speak(say) }, 400)
  }

  /** A distance passed (D49): spoken without a tone, after a cue still speaking. */
  fun announce(say: String) = speak(say, TextToSpeech.QUEUE_ADD)

  fun close() {
    handler.removeCallbacksAndMessages(null)
    speech.stop()
    speech.shutdown()
    tones?.release()
    audio.abandonAudioFocusRequest(focus)
  }

  private fun speak(text: String, queue: Int = TextToSpeech.QUEUE_FLUSH) {
    if (!speaks || text.isBlank()) return
    audio.requestAudioFocus(focus)
    speech.speak(text, queue, null, "cue")
  }

  private fun vibrate(pattern: LongArray) {
    vibrator?.takeIf { it.hasVibrator() }?.vibrate(VibrationEffect.createWaveform(pattern, -1))
  }
}
