package one.halky.taygete

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

// Rower Data (0x2AD1, Bluetooth SIG's Fitness Machine Service 1.0, 4.8), as a
// rower notifies it (ADR 0030, D8, D28): 16 bits of flags, then each field the
// flags name, in the specification's order, little-endian.
class RowerDataTest {
  private fun frame(vararg bytes: Int) = ByteArray(bytes.size) { bytes[it].toByte() }

  @Test
  fun `the WP 5000's frame as nRF Connect showed it (D8)`() {
    // Stroke rate and count (More Data clear), total distance, pace, power,
    // resistance, energy, heart rate, elapsed time.
    val data =
      RowerData.of(
        frame(
          0xAC, 0x0B,
          50, 0x06, 0x00,
          0x12, 0x00, 0x00,
          0xB7, 0x01,
          0x64, 0x00,
          0x01, 0x00,
          0x01, 0x00, 0xFF, 0xFF, 0xFF,
          0x00,
          0x11, 0x00,
        ),
      )!!

    assertEquals(25.0, data.strokeRate!!, 0.0)
    assertEquals(6, data.strokes)
    assertEquals(18, data.metres)
    assertEquals(439, data.paceSeconds)
    assertEquals(100, data.watts)
    assertEquals(1, data.kcal)
    // 0 is no heart rate: no strap on the console.
    assertNull(data.bpm)
    assertEquals(17, data.elapsedSeconds)
  }

  @Test
  fun `More Data set leaves the stroke out, the rest read on`() {
    // A frame split in two (4.8.1.2): the second carries no stroke, only the
    // distance and the power here.
    val data = RowerData.of(frame(0x25, 0x00, 0x2C, 0x01, 0x00, 0x96, 0x00))!!

    assertNull(data.strokeRate)
    assertNull(data.strokes)
    assertEquals(300, data.metres)
    assertEquals(150, data.watts)
  }

  @Test
  fun `the averages are skipped over, and a stroke rate in halves`() {
    // Stroke (51 = 25.5 a minute), average stroke rate, average pace,
    // average power, heart rate.
    val data =
      RowerData.of(
        frame(0x52, 0x02, 51, 0x10, 0x00, 48, 0x00, 0x02, 0x50, 0x00, 132),
      )!!

    assertEquals(25.5, data.strokeRate!!, 0.0)
    assertEquals(16, data.strokes)
    assertNull(data.watts)
    assertEquals(132, data.bpm)
  }

  @Test
  fun `energy not available reads as none`() {
    val data = RowerData.of(frame(0x01, 0x01, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF))!!

    assertNull(data.kcal)
  }

  @Test
  fun `a frame cut short reads as nothing`() {
    assertNull(RowerData.of(frame()))
    assertNull(RowerData.of(frame(0x00, 0x00, 50)))
    assertNull(RowerData.of(frame(0x05, 0x00, 0x12, 0x00)))
  }
}
