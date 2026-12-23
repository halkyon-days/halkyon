package one.halky.taygete

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

// The bike's sensors (ADR 0030, D49): CSC Measurement (0x2A5B, Bluetooth SIG's Cycling
// Speed and Cadence Service 1.0) and Cycling Power Measurement (0x2A63, Cycling Power
// Service 1.1), little-endian, their fields where the flags say.
class CyclingSensorsTest {
  private fun frame(vararg bytes: Int) = ByteArray(bytes.size) { bytes[it].toByte() }

  @Test
  fun `a CSC frame with the wheel and the crank`() {
    // Wheel: 0x00012345 revolutions at 0x0400/1024 s; crank: 0x0102 at 0x0800/1024 s.
    val csc = CscMeasurement.of(frame(0x03, 0x45, 0x23, 0x01, 0x00, 0x00, 0x04, 0x02, 0x01, 0x00, 0x08))!!
    assertEquals(0x12345L, csc.wheelRevolutions)
    assertEquals(0x0400, csc.wheelTime)
    assertEquals(0x0102, csc.crankRevolutions)
    assertEquals(0x0800, csc.crankTime)
  }

  @Test
  fun `a CSC frame with the crank alone, and one cut short`() {
    val csc = CscMeasurement.of(frame(0x02, 0x0A, 0x00, 0x00, 0x04))!!
    assertNull(csc.wheelRevolutions)
    assertEquals(10, csc.crankRevolutions)
    assertNull(CscMeasurement.of(frame(0x03, 0x45, 0x23)))
  }

  @Test
  fun `a power frame, its watts signed, the crank after the fields before it`() {
    // Flags 0x0021: pedal power balance and crank data; 250 W, balance 50, crank 3 at 0x0C00.
    val power = PowerMeasurement.of(frame(0x21, 0x00, 0xFA, 0x00, 0x32, 0x03, 0x00, 0x00, 0x0C))!!
    assertEquals(250, power.watts)
    assertEquals(3, power.crankRevolutions)
    assertEquals(0x0C00, power.crankTime)
    // Accumulated torque and the wheel come before the crank: flags 0x0034.
    val full =
      PowerMeasurement.of(
        frame(0x34, 0x00, 0x2C, 0x01, 0x10, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x08, 0x05, 0x00, 0x00, 0x10),
      )!!
    assertEquals(300, full.watts)
    assertEquals(5, full.crankRevolutions)
    assertEquals(0x1000, full.crankTime)
    assertEquals(-5, PowerMeasurement.of(frame(0x00, 0x00, 0xFB, 0xFF))!!.watts)
  }

  @Test
  fun `the crank's cadence from two events, over the rollover, nothing new for the same event`() {
    val crank = CrankCadence()
    assertNull(crank.add(at = 0, revolutions = 65_534, time = 65_000))
    // Two revolutions in 1024/1024 s, over both counters' rollover: 120 rpm.
    assertEquals(120, crank.add(at = 1_000, revolutions = 0, time = (65_000 + 1024) and 0xFFFF))
    assertNull(crank.add(at = 1_500, revolutions = 0, time = (65_000 + 1024) and 0xFFFF))
    // No new revolution for 3 s: coasting, 0 rpm.
    assertEquals(0, crank.add(at = 4_100, revolutions = 0, time = (65_000 + 1024) and 0xFFFF))
  }

  @Test
  fun `a coast past the crank time's 64 s span starts the cadence afresh`() {
    val crank = CrankCadence()
    assertNull(crank.add(at = 0, revolutions = 10, time = 0))
    assertEquals(0, crank.add(at = 3_000, revolutions = 10, time = 0))
    // 64.5 s on, one turn: the time wrapped, its 512 ticks say nothing of the gap.
    assertNull(crank.add(at = 64_500, revolutions = 11, time = 512))
    assertEquals(60, crank.add(at = 65_500, revolutions = 12, time = 1536))
  }

  @Test
  fun `a crank count reset starts the cadence afresh`() {
    val crank = CrankCadence()
    assertNull(crank.add(at = 0, revolutions = 5_000, time = 10_000))
    assertEquals(60, crank.add(at = 1_000, revolutions = 5_001, time = 11_024))
    // The sensor slept and woke at 2 turns: no 60 000 rpm.
    assertNull(crank.add(at = 2_000, revolutions = 2, time = 300))
    assertEquals(60, crank.add(at = 3_000, revolutions = 3, time = 1_324))
  }

  @Test
  fun `the wheel's revolutions counted from the first frame, a reset counting on from there`() {
    val wheel = WheelCount()
    assertNull(wheel.add(12_335L))
    assertEquals(10L, wheel.add(12_345L))
    assertNull(wheel.add(12_345L))
    // The sensor reset (sleep, a new battery): its 3 turns since, not 4.29 billion.
    assertEquals(13L, wheel.add(3L))
    assertEquals(23L, wheel.add(13L))
  }

  @Test
  fun `the wheel's speed, none for the frame its count reset at`() {
    val speed = WheelSpeed(mm = 2_000)
    assertNull(speed.add(at = 0, revolutions = 12_345L))
    assertEquals(10.0, speed.add(at = 1_000, revolutions = 12_350L)!!, 1e-9)
    assertNull(speed.add(at = 2_000, revolutions = 3L))
    assertEquals(10.0, speed.add(at = 3_000, revolutions = 8L)!!, 1e-9)
  }
}
