package one.halky.taygete

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.ConnectivityManager
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteOrder

/**
 * Music's side (ADR 0030, D47), over `one.halky.taygete/music`: whether the network is metered,
 * as music is downloaded on unmetered ones only; a downloaded track's tempo, the tag its
 * file names, else a minute from its middle decoded by Android's own decoder, mixed down to
 * mono and handed to [Tempo], for [MusicWorker]; the person's Jellyfin token, in
 * [JellyfinTokens] (D52); the music job's list ([MusicWorker.schedule]), and each track it
 * fetched, over `…/music/fetched`.
 */
class MusicBridge(private val context: Context) : MethodChannel.MethodCallHandler {
  private val tokens by lazy { JellyfinTokens.of(context) }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "unmetered" -> {
        val connectivity = context.getSystemService(ConnectivityManager::class.java)
        result.success(connectivity.activeNetwork != null && !connectivity.isActiveNetworkMetered)
      }
      "schedule" -> {
        MusicWorker.schedule(context, call.argument<String>("job"))
        result.success(null)
      }
      "tokenRead" -> result.success(tokens.read(call.argument<String>("person")!!))
      "tokenKeep" -> {
        tokens.keep(call.argument<String>("person")!!, call.argument<String>("token"))
        result.success(null)
      }
      "tokenForgetOthers" -> {
        tokens.forgetOthers(call.argument<String>("person")!!)
        result.success(null)
      }
      else -> result.notImplemented()
    }
  }

  /** Each track the music job fetched, while the app listens. */
  val fetched =
    object : EventChannel.StreamHandler {
      override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        MusicWorker.fetched = { events.success(null) }
      }

      override fun onCancel(arguments: Any?) {
        MusicWorker.fetched = null
      }
    }

  fun close() {
    MusicWorker.fetched = null
  }

  companion object {
    private const val SECONDS = 60
    private const val TIMEOUT_US = 10_000L

    /** The tempo of the track in [file]; null where neither its tag nor its beat says one. */
    fun of(file: File): Double? {
      val head = ByteArray(256 * 1024)
      var read = 0
      file.inputStream().use { input ->
        while (read < head.size) {
          val got = input.read(head, read, head.size - read)
          if (got < 0) break
          read += got
        }
      }
      BpmTag.of(head.copyOf(read))?.let { return it }
      val (samples, rate) = decode(file) ?: return null
      return Tempo.of(samples, rate)
    }

    /** A minute from the middle of [file] in mono, with its sample rate. */
    private fun decode(file: File): Pair<FloatArray, Int>? {
      val extractor = MediaExtractor()
      try {
        extractor.setDataSource(file.path)
        val track =
          (0 until extractor.trackCount).firstOrNull {
            extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
          } ?: return null
        val format = extractor.getTrackFormat(track)
        extractor.selectTrack(track)
        if (format.containsKey(MediaFormat.KEY_DURATION)) {
          val duration = format.getLong(MediaFormat.KEY_DURATION)
          val from = (duration / 2 - SECONDS * 500_000L).coerceAtLeast(0)
          extractor.seekTo(from, MediaExtractor.SEEK_TO_CLOSEST_SYNC)
        }
        val codec = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
        try {
          codec.configure(format, null, null, 0)
          codec.start()
          return drain(extractor, codec, format)
        } finally {
          codec.release()
        }
      } finally {
        extractor.release()
      }
    }

    private fun drain(extractor: MediaExtractor, codec: MediaCodec, format: MediaFormat): Pair<FloatArray, Int>? {
      var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
      var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
      var floats = false
      var samples = FloatArray(rate * SECONDS)
      var count = 0
      var inputDone = false
      val info = MediaCodec.BufferInfo()
      while (count < samples.size) {
        if (!inputDone) {
          val index = codec.dequeueInputBuffer(TIMEOUT_US)
          if (index >= 0) {
            val size = extractor.readSampleData(codec.getInputBuffer(index)!!, 0)
            if (size < 0) {
              codec.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
              inputDone = true
            } else {
              codec.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
              extractor.advance()
            }
          }
        }
        val index = codec.dequeueOutputBuffer(info, TIMEOUT_US)
        when {
          index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
            val now = codec.outputFormat
            rate = now.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            channels = now.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            floats =
              now.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                now.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_FLOAT
            if (count == 0) samples = FloatArray(rate * SECONDS)
          }
          index >= 0 -> {
            val buffer = codec.getOutputBuffer(index)!!.order(ByteOrder.nativeOrder())
            buffer.position(info.offset)
            buffer.limit(info.offset + info.size)
            if (floats) {
              val pcm = buffer.asFloatBuffer()
              while (pcm.remaining() >= channels && count < samples.size) {
                var sum = 0f
                repeat(channels) { sum += pcm.get() }
                samples[count++] = sum / channels
              }
            } else {
              val pcm = buffer.asShortBuffer()
              while (pcm.remaining() >= channels && count < samples.size) {
                var sum = 0f
                repeat(channels) { sum += pcm.get() / 32768f }
                samples[count++] = sum / channels
              }
            }
            codec.releaseOutputBuffer(index, false)
            if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
          }
        }
      }
      return if (count == 0) null else samples.copyOf(count) to rate
    }
  }
}
