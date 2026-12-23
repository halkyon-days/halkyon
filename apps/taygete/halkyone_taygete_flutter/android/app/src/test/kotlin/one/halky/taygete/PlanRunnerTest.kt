package one.halky.taygete

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Running an interval plan in the recorder (ADR 0030, D42). */
class PlanRunnerTest {
  private val none: (String) -> Double? = { null }

  @Test
  fun `a timed step ends on moving time, its last seconds counted down, pauses left out`() {
    val runner = PlanRunner(listOf(RunStep(seconds = 10), RunStep(seconds = 5)), offTargetCues = true)
    val events = mutableListOf<PlanEvent>()
    events += runner.start(0, 0.0)
    for (s in 1..6) events += runner.tick(s * 1000L, paused = false, metres = 0.0, measure = none)
    // Paused for 20 s: the step's clock stands.
    events += runner.tick(7_000, paused = true, metres = 0.0, measure = none)
    events += runner.tick(27_000, paused = false, metres = 0.0, measure = none)
    for (s in 28..30) events += runner.tick(s * 1000L, paused = false, metres = 0.0, measure = none)

    assertEquals(
      listOf(
        PlanEvent.Started(0),
        PlanEvent.Countdown(3),
        PlanEvent.Countdown(2),
        PlanEvent.Countdown(1),
        PlanEvent.Started(1),
      ),
      events,
    )
    assertEquals(1, runner.index)
  }

  @Test
  fun `a measured step ends once it went its distance, a lap tap ends any, and the last ends the plan`() {
    val runner = PlanRunner(listOf(RunStep(metres = 400), RunStep(), RunStep(seconds = 60)), offTargetCues = true)
    runner.start(0, 1_000.0)
    assertEquals(emptyList<PlanEvent>(), runner.tick(1_000, false, 1_399.0, none))
    assertEquals(listOf(PlanEvent.Started(1)), runner.tick(2_000, false, 1_400.0, none))
    // Ends by lap alone.
    assertEquals(emptyList<PlanEvent>(), runner.tick(90_000, false, 2_000.0, none))
    assertEquals(listOf(PlanEvent.Started(2)), runner.lap(2_000.0))
    assertEquals(listOf(PlanEvent.Done), runner.lap(2_000.0))
    assertEquals(emptyList<PlanEvent>(), runner.lap(2_000.0))
  }

  @Test
  fun `off target, a cue says which way, after the grace and at most every 30 s`() {
    val pace = RunTarget("pace", 270.0, 290.0)
    val runner = PlanRunner(listOf(RunStep(seconds = 600, target = pace)), offTargetCues = true)
    runner.start(0, 0.0)
    var value = 320.0 // slower than 4:50
    val events = mutableListOf<PlanEvent>()
    for (s in 1..50) {
      if (s == 40) value = 250.0 // faster than 4:30
      events += runner.tick(s * 1000L, false, 0.0) { value }
    }
    assertEquals(
      listOf(PlanEvent.OffTarget(harder = true), PlanEvent.OffTarget(harder = false)),
      events,
    )
  }

  @Test
  fun `a heart rate below its range asks for more, and none is cued where the plan says so`() {
    val heart = RunTarget("heartRate", 150.0, 165.0)
    val cued = PlanRunner(listOf(RunStep(seconds = 600, target = heart)), offTargetCues = true)
    val quiet = PlanRunner(listOf(RunStep(seconds = 600, target = heart)), offTargetCues = false)
    cued.start(0, 0.0)
    quiet.start(0, 0.0)
    val told = mutableListOf<PlanEvent>()
    val untold = mutableListOf<PlanEvent>()
    for (s in 1..20) {
      told += cued.tick(s * 1000L, false, 0.0) { 140.0 }
      untold += quiet.tick(s * 1000L, false, 0.0) { 140.0 }
    }
    assertEquals(listOf(PlanEvent.OffTarget(harder = true)), told)
    assertEquals(emptyList<PlanEvent>(), untold)
  }

  @Test
  fun `the distance counts fixes precise enough and not paused, the pace over the last 30 s`() {
    val measures = PlanMeasures()
    // About 11.1 m a step north, a fix a second.
    for (s in 0..20) measures.fix(s * 1000L, 52.0 + s * 0.0001, 13.0, accuracyCm = 500)
    measures.fix(21_000, 53.0, 13.0, accuracyCm = 5_000)
    assertEquals(222.4, measures.metres, 0.5)
    // 11.1 m/s: 90 s per km, 40 km/h.
    assertEquals(89.9, measures.measure("pace", 20_000)!!, 0.5)
    assertEquals(40.0, measures.measure("speed", 20_000)!!, 0.2)

    measures.pause(true)
    measures.fix(22_000, 52.1, 13.0, accuracyCm = 500)
    measures.pause(false)
    measures.fix(23_000, 52.2, 13.0, accuracyCm = 500)
    assertEquals(222.4, measures.metres, 0.5)
    assertNull(measures.measure("pace", 23_000))
  }

  @Test
  fun `the rower's metres stand for the distance, its figures fresh for 5 s, the heart rate too`() {
    val measures = PlanMeasures()
    measures.rowed(0, metres = 0, strokeRate = 24.0, watts = 180)
    measures.rowed(20_000, metres = 100, strokeRate = 26.0, watts = 190)
    measures.heart(20_000, 150)
    assertEquals(100.0, measures.metres, 0.0)
    assertEquals(100.0, measures.measure("split", 20_000)!!, 0.1)
    assertEquals(26.0, measures.measure("strokeRate", 24_000)!!, 0.0)
    assertEquals(190.0, measures.measure("watts", 24_000)!!, 0.0)
    assertEquals(150.0, measures.measure("heartRate", 25_000)!!, 0.0)
    assertNull(measures.measure("watts", 26_000))
  }

  @Test
  fun `the rower's distance leaves out the metres rowed while paused, as the saved one does`() {
    val measures = PlanMeasures()
    measures.rowed(0, metres = 0, strokeRate = 24.0, watts = 180)
    measures.rowed(10_000, metres = 50, strokeRate = 24.0, watts = 180)
    measures.pause(true)
    measures.rowed(20_000, metres = 80, strokeRate = 24.0, watts = 180)
    measures.pause(false)
    measures.rowed(30_000, metres = 130, strokeRate = 24.0, watts = 180)
    assertEquals(100.0, measures.metres, 0.0)
  }

  @Test
  fun `on a trainer the wheel's metres stand for the distance, its paused turns left out`() {
    val measures = PlanMeasures()
    measures.wheelMm = 2_000
    // The sensor's totals (WheelCount): 10 m/s, no fix at all.
    for (s in 0..20) measures.wheeled(s * 1000L, revolutions = s * 5L)
    assertEquals(200.0, measures.metres, 0.0)
    assertEquals(36.0, measures.measure("speed", 20_000)!!, 1e-9)
    measures.pause(true)
    measures.wheeled(21_000, revolutions = 110L)
    measures.pause(false)
    measures.wheeled(22_000, revolutions = 115L)
    assertEquals(210.0, measures.metres, 0.0)
  }

  @Test
  fun `the wheel stands for the distance only where GPS fell short of 90 % of it, as the app has it`() {
    val road = PlanMeasures()
    road.wheelMm = 2_000
    // About 11.1 m a fix, and the wheel's 10 m a second: GPS's distance holds.
    for (s in 0..20) {
      road.fix(s * 1000L, 52.0 + s * 0.0001, 13.0, accuracyCm = 500)
      road.wheeled(s * 1000L, revolutions = s * 5L)
    }
    assertEquals(222.4, road.metres, 0.5)
    // Without its size the wheel gives no distance, as in the app.
    val unsized = PlanMeasures()
    for (s in 0..20) unsized.wheeled(s * 1000L, revolutions = s * 5L)
    assertEquals(0.0, unsized.metres, 0.0)
  }
}
