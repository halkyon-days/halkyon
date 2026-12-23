package one.halky.taygete

import com.polar.sdk.api.model.PolarHrData
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.withTimeoutOrNull
import org.junit.Assert.assertEquals
import org.junit.Test

/** The Loop's heart rate in a recording (ADR 0030, D41). */
class LoopHeartTest {
  private fun sample(hr: Int, contact: Boolean = true, supported: Boolean = true) =
    PolarHrData.PolarHrSample(hr, hr, 0, emptyList(), emptyList(), false, contact, supported)

  @Test
  fun `a rate read on the skin is kept, none or off the skin is not`() {
    assertEquals(142, LoopHeart.bpmOf(sample(142)))
    assertEquals(null, LoopHeart.bpmOf(sample(0)))
    assertEquals(null, LoopHeart.bpmOf(sample(90, contact = false)))
    assertEquals(90, LoopHeart.bpmOf(sample(90, contact = false, supported = false)))
  }

  @Test
  fun `a stream failing, then sending, then stopping is told as a strap's, and asked for again`() {
    val told = mutableListOf<String>()
    var asked = 0
    val streams: List<Flow<PolarHrData>> =
      listOf(
        flow { throw IllegalStateException("not ready") },
        flow {
          emit(PolarHrData(listOf(sample(120), sample(0))))
          emit(PolarHrData(listOf(sample(121))))
        },
        flow { emit(PolarHrData(listOf(sample(125)))) },
      )
    val heart =
      LoopHeart(
        stream = { streams.getOrElse(asked++) { flow { throw IllegalStateException("gone") } } },
        onState = { told += it },
        onBpm = { told += "h $it" },
        againAfterMs = 1,
      )

    runBlocking { withTimeoutOrNull(200) { heart.run() } }

    assertEquals(
      listOf("connecting", "connected", "h 120", "h 121", "lost", "connected", "h 125", "lost"),
      told,
    )
  }
}
