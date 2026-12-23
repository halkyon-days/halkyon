package one.halky.taygete

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

// Auto-pause by each activity's best signal (ADR 0030, D16): steps on foot,
// GPS speed on a bike, and GPS speed on foot where steps aren't allowed (D19).
class AutoPauseTest {
  /** Feeds [steps] (seconds) to a pause on foot, ticking each second up to [until], and returns its changes by second. */
  private fun onFoot(steps: List<Int>, until: Int, fixes: Map<Int, Double> = emptyMap()): Map<Int, Boolean> {
    val pause = AutoPause(AutoPause.Signal.STEPS)
    val changes = mutableMapOf<Int, Boolean>()
    for (second in 0..until) {
      val at = second * 1000L
      fixes[second]?.let { kmh -> pause.speed(at, kmh / 3.6)?.let { changes[second] = it } }
      if (second in steps) pause.step(at)?.let { changes[second] = it }
      pause.tick(at)?.let { changes[second] = it }
    }
    return changes
  }

  private fun byBike(kmh: List<Double>, signal: AutoPause.Signal = AutoPause.Signal.BIKE_SPEED): Map<Int, Boolean> {
    val pause = AutoPause(signal)
    val changes = mutableMapOf<Int, Boolean>()
    kmh.forEachIndexed { second, speed ->
      pause.speed(second * 1000L, speed / 3.6)?.let { changes[second] = it }
      pause.tick(second * 1000L)?.let { changes[second] = it }
    }
    return changes
  }

  @Test
  fun `on foot it pauses five seconds after the last step and goes on with two steps close together`() {
    val changes = onFoot(steps = listOf(0, 1, 2, 3, 12, 20, 21, 22), until = 25)

    // Paused at 8 (no step since 3); a lone step at 12 is a jostle, not a start.
    assertEquals(mapOf(8 to true, 21 to false), changes)
  }

  @Test
  fun `on foot GPS moving faster than walking keeps it going without steps`() {
    val changes = onFoot(
      steps = listOf(0, 1),
      until = 12,
      fixes = (0..12).associateWith { 12.0 },
    )

    assertEquals(emptyMap<Int, Boolean>(), changes)
  }

  @Test
  fun `on foot a step detector that never sends leaves it to GPS speed from the start`() {
    // GrapheneOS with Sensors off: steps allowed, none ever counted.
    val walking = onFoot(steps = emptyList(), until = 40, fixes = (0..40).associateWith { 4.0 })
    val standing = onFoot(steps = emptyList(), until = 10, fixes = (0..10).associateWith { 1.0 })

    assertEquals(emptyMap<Int, Boolean>(), walking)
    assertEquals(mapOf(5 to true), standing)
  }

  @Test
  fun `on foot a step detector gone silent 30 s while GPS moves leaves it to GPS speed`() {
    val changes = onFoot(steps = (0..10).toList(), until = 50, fixes = (0..50).associateWith { 4.0 })

    // Paused 5 s after the last step, going on by GPS 30 s after it.
    assertEquals(mapOf(15 to true, 40 to false), changes)
  }

  @Test
  fun `by bike it pauses below 3 kmh for five seconds and goes on above 5 kmh`() {
    val changes = byBike(listOf(20.0, 18.0, 2.0, 1.0, 0.0, 0.0, 0.0, 0.0, 4.0, 4.5, 6.0, 15.0))

    assertEquals(mapOf(7 to true, 10 to false), changes)
  }

  @Test
  fun `by bike slowing down a moment pauses nothing`() {
    val changes = byBike(listOf(20.0, 2.0, 2.0, 2.0, 8.0, 2.0, 2.0, 2.0, 2.0, 9.0))

    assertEquals(emptyMap<Int, Boolean>(), changes)
  }

  @Test
  fun `on foot without steps it pauses below 2 kmh and goes on above 3 kmh`() {
    val changes = byBike(listOf(6.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 2.5, 3.5), AutoPause.Signal.FOOT_SPEED)

    assertEquals(mapOf(6 to true, 8 to false), changes)
  }

  @Test
  fun `a pause by hand is left alone, and going on by hand starts afresh`() {
    val pause = AutoPause(AutoPause.Signal.STEPS)
    pause.step(0)
    pause.byHand(paused = true)

    assertNull(pause.tick(10_000))
    assertNull(pause.step(11_000))
    assertNull(pause.step(11_500))

    pause.byHand(paused = false, at = 12_000)
    assertNull(pause.tick(16_000))
    assertEquals(true, pause.tick(17_000))
  }

  @Test
  fun `a row pauses 5 s after its last stroke, and goes on with the next`() {
    val pause = AutoPause(AutoPause.Signal.STROKES)
    val changes = mutableMapOf<Int, Boolean>()
    for (second in 0..20) {
      val at = second * 1000L
      // Strokes every 2 s up to 6, then none until 15.
      if (second <= 6 && second % 2 == 0 || second == 15) pause.stroke(at)?.let { changes[second] = it }
      pause.tick(at)?.let { changes[second] = it }
    }

    // The one stroke at 15 is followed by none again: paused at 20.
    assertEquals(mapOf(11 to true, 15 to false, 20 to true), changes)
  }

  @Test
  fun `by bike the wheel decides while it sends, GPS once it has been silent 5 s`() {
    val pause = AutoPause(AutoPause.Signal.BIKE_SPEED)
    // GPS drifting fast on a trainer, the wheel still, a frame a second: paused.
    for (at in 0L..5_000L step 1_000L) {
      pause.wheel(at, 0.0)
      assertNull(pause.speed(at, 3.0))
    }
    assertEquals(true, pause.tick(5_000))
    // GPS fast says nothing while the wheel sends; the wheel turning goes on.
    pause.wheel(6_000, 0.0)
    assertNull(pause.speed(6_500, 3.0))
    assertEquals(false, pause.wheel(7_000, 2.0))
    // The wheel silent 5 s: GPS's slowness counts again.
    assertNull(pause.speed(12_100, 0.5))
    assertNull(pause.tick(16_000))
    assertEquals(true, pause.tick(17_200))
  }

  @Test
  fun `the wheel's speed is its turns by its round over the time between frames, none where its count reset`() {
    val speed = WheelSpeed(2_100)
    assertNull(speed.add(0, 12_340L))
    assertNull(speed.add(200, 12_341L))
    assertEquals(8.4, speed.add(1_000, 12_344L)!!, 0.001)
    assertEquals(0.0, speed.add(2_000, 12_344L)!!, 0.001)
    // A sensor that reset its count: no speed for that frame, then on from there.
    assertNull(speed.add(3_000, 2L))
    assertEquals(8.4, speed.add(4_000, 6L)!!, 0.001)
  }

  @Test
  fun `on foot the wheel says nothing`() {
    assertNull(AutoPause(AutoPause.Signal.STEPS).wheel(0, 5.0))
    assertNull(AutoPause(AutoPause.Signal.FOOT_SPEED).wheel(0, 0.0))
  }
}
