package one.halky.taygete

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

// Heart Rate Measurement (0x2A37, Bluetooth SIG's Heart Rate Service 1.0), as
// straps send it (ADR 0030, D26, D27): a flags byte, the rate in 8 or 16 bits,
// then the energy expended and R-R intervals where the flags say.
class HeartRateMeasurementTest {
  private fun frame(vararg bytes: Int) = ByteArray(bytes.size) { bytes[it].toByte() }

  @Test
  fun `an 8-bit rate`() {
    assertEquals(72, HeartRateMeasurement.bpmOf(frame(0x00, 72)))
  }

  @Test
  fun `an 8-bit rate above 127 reads unsigned`() {
    assertEquals(182, HeartRateMeasurement.bpmOf(frame(0x00, 182)))
  }

  @Test
  fun `a 16-bit rate, little-endian`() {
    assertEquals(300, HeartRateMeasurement.bpmOf(frame(0x01, 0x2C, 0x01)))
  }

  @Test
  fun `R-R intervals and energy after the rate are left aside`() {
    // As a Polar H10 sends it: contact detected, R-R present, two intervals.
    assertEquals(64, HeartRateMeasurement.bpmOf(frame(0x16, 64, 0x9A, 0x03, 0x8F, 0x03)))
    // Energy expended present (bit 3).
    assertEquals(130, HeartRateMeasurement.bpmOf(frame(0x08, 130, 0x10, 0x00)))
  }

  @Test
  fun `a strap that tells it isn't on the skin gives no rate`() {
    // Contact supported (bit 2), not detected (bit 1 clear).
    assertNull(HeartRateMeasurement.bpmOf(frame(0x04, 80)))
    // Detected.
    assertEquals(80, HeartRateMeasurement.bpmOf(frame(0x06, 80)))
  }

  @Test
  fun `nothing, zero or a frame cut short gives no rate`() {
    assertNull(HeartRateMeasurement.bpmOf(frame()))
    assertNull(HeartRateMeasurement.bpmOf(frame(0x00)))
    assertNull(HeartRateMeasurement.bpmOf(frame(0x00, 0)))
    assertNull(HeartRateMeasurement.bpmOf(frame(0x01, 0x2C)))
  }
}
