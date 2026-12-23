package one.halky.taygete

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** The barometer's readings averaged every 5 s (ADR 0030, D49). */
class PressureAverageTest {
  @Test
  fun `a window's readings come out as their mean in tenths of a pascal, once it closes`() {
    val average = PressureAverage()
    assertNull(average.add(0, 1000.0f))
    assertNull(average.add(2_000, 1000.2f))
    assertEquals(1_000_100L, average.add(5_000, 1000.1f))
    assertNull(average.add(5_200, 990.0f))
    assertEquals(990_000L, average.add(10_200, 990.0f))
  }
}
