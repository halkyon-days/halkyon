package one.halky.taygete

import com.polar.sdk.api.model.PolarHrData
import kotlin.coroutines.cancellation.CancellationException
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow

/**
 * The Loop's heart rate in a recording (ADR 0030, D41): streamed through
 * Polar's SDK for as long as the recording runs, asked for again a few
 * seconds after the stream stops or fails (the band not ready yet, out of
 * reach), its state told as a strap's is (`connecting` at first, `connected`
 * with its first rate, `lost` as it stops), each rate the band reads on the
 * skin handed on.
 */
class LoopHeart(
  private val stream: () -> Flow<PolarHrData>,
  private val onState: (String) -> Unit,
  private val onBpm: (Int) -> Unit,
  private val againAfterMs: Long = 5_000,
) {
  /** Runs until cancelled with the recording. */
  suspend fun run() {
    onState("connecting")
    while (true) {
      var connected = false
      try {
        stream().collect { data ->
          if (!connected) {
            connected = true
            onState("connected")
          }
          data.samples.mapNotNull(::bpmOf).forEach(onBpm)
        }
      } catch (error: CancellationException) {
        throw error
      } catch (_: Exception) {
        // Not ready, or gone: asked for again below.
      }
      if (connected) onState("lost")
      delay(againAfterMs)
    }
  }

  companion object {
    /** A sample's rate; null where none was read, or the band isn't on the skin. */
    fun bpmOf(sample: PolarHrData.PolarHrSample): Int? =
      sample.hr.takeIf { it > 0 && (!sample.contactStatusSupported || sample.contactStatus) }
  }
}
