package one.halky.taygete

import java.time.LocalDateTime
import java.time.ZoneId
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Reminders to move and workouts suggested from the step counter (ADR 0037). */
class MovementTest {
  private val zone = ZoneId.of("Europe/Berlin")
  private val settings =
    MovementSettings(
      remind = true,
      idleMinutes = 30,
      from = 9 * 60,
      until = 18 * 60,
      breakFrom = 12 * 60,
      breakUntil = 13 * 60,
      days = setOf(1, 2, 3, 4, 5),
      suggest = true,
    )

  /** Monday 2 Nov 2026 at [hour]:[minute], Berlin's time. */
  private fun at(hour: Int, minute: Int = 0, day: Int = 2): Long =
    LocalDateTime.of(2026, 11, day, hour, minute).atZone(zone).toInstant().toEpochMilli()

  /** The state after readings of [steps] at each of [times]. */
  private fun read(vararg readings: Pair<Long, Long>, state: MovementState = MovementState()): MovementState =
    readings.fold(state) { kept, (time, steps) -> Movement.withReading(kept, StepReading(time, steps)) }

  private fun decide(
    state: MovementState,
    settings: MovementSettings = this.settings,
    recording: Boolean = false,
    inCar: Boolean = false,
  ) = Movement.decide(state, settings, zone, recording, inCar)

  @Test
  fun `still for the idle time within the hours, the person is reminded`() {
    val state = read(at(10) to 5000, at(10, 15) to 5010, at(10, 30) to 5020)
    assertEquals(MovementNudge.Remind, decide(state))
  }

  @Test
  fun `a reading a little short of the idle time still counts, as the job drifts`() {
    assertEquals(MovementNudge.Remind, decide(read(at(10, 1) to 5000, at(10, 30) to 5010)))
  }

  @Test
  fun `steps over the idle time, or too little known yet, remind nobody`() {
    assertNull(decide(read(at(10) to 5000, at(10, 30) to 5100)))
    assertNull(decide(read(at(10, 15) to 5000, at(10, 30) to 5000)))
    assertNull(decide(read(at(10, 30) to 5000)))
  }

  @Test
  fun `reminded once each idle time, not at every run`() {
    val first = read(at(10) to 5000, at(10, 30) to 5000)
    val reminded = Movement.after(first, MovementNudge.Remind, at(10, 30))
    assertNull(decide(read(at(10, 45) to 5000, state = reminded)))
    assertEquals(MovementNudge.Remind, decide(read(at(10, 45) to 5000, at(11) to 5000, state = reminded)))
  }

  @Test
  fun `outside the hours, over the break, on another day or switched off, nobody is reminded`() {
    assertNull(decide(read(at(8, 30) to 0, at(9) to 0)), "idle since before nine")
    assertEquals(MovementNudge.Remind, decide(read(at(9) to 0, at(9, 30) to 0)))
    assertNull(decide(read(at(17, 45) to 0, at(18, 15) to 0)), "past six")
    assertNull(decide(read(at(11, 45) to 0, at(12, 15) to 0)), "into the break")
    assertNull(decide(read(at(12, 45) to 0, at(13, 15) to 0)), "out of the break")
    assertEquals(MovementNudge.Remind, decide(read(at(13) to 0, at(13, 30) to 0)))
    // Saturday 7 Nov.
    assertNull(decide(read(at(10, day = 7) to 0, at(10, 30, day = 7) to 0)))
    assertNull(decide(read(at(10) to 0, at(10, 30) to 0), settings.copy(remind = false)))
  }

  @Test
  fun `while recording or in a car, nothing is said`() {
    val idle = read(at(10) to 0, at(10, 30) to 0)
    assertNull(decide(idle, recording = true))
    assertNull(decide(idle, inCar = true))
    val walking = read(at(10) to 0, at(10, 15) to 1500)
    assertNull(decide(walking, recording = true))
  }

  @Test
  fun `a walking or running cadence over the last span suggests the workout, once an hour`() {
    val walking = read(at(10) to 0, at(10, 15) to 1500)
    assertEquals(MovementNudge.Suggest("walking"), decide(walking))
    val running = read(at(10) to 0, at(10, 15) to 2400)
    assertEquals(MovementNudge.Suggest("running"), decide(running))
    assertNull(decide(read(at(10) to 0, at(10, 15) to 900)), "60 a minute: pottering about")
    assertNull(decide(walking, settings.copy(suggest = false)))

    val suggested = Movement.after(walking, MovementNudge.Suggest("walking"), at(10, 15))
    assertNull(decide(read(at(10, 30) to 3000, state = suggested)))
    assertEquals(
      MovementNudge.Suggest("walking"),
      decide(read(at(10, 30) to 3000, at(11, 15) to 4500, at(11, 30) to 6000, state = suggested)),
    )
  }

  @Test
  fun `a span too short or too long suggests nothing`() {
    assertNull(decide(read(at(10) to 0, at(10, 5) to 600)))
    assertNull(decide(read(at(10) to 0, at(10, 40) to 4000)))
  }

  @Test
  fun `readings older than two hours, and those before the phone started again, are let go`() {
    val kept = read(at(8) to 100, at(9) to 200, at(10, 1) to 300)
    assertEquals(listOf(at(9), at(10, 1)), kept.readings.map { it.atMs })
    val restarted = read(at(10) to 5000, at(10, 15) to 20)
    assertEquals(listOf(StepReading(at(10, 15), 20)), restarted.readings)
  }

  private fun assertNull(actual: Any?, message: String) = org.junit.Assert.assertNull(message, actual)
}
