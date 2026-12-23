package one.halky.taygete

import java.time.Instant
import java.time.ZoneId

/**
 * What the person chose for reminders to move and suggested workouts (ADR
 * 0037, D3): the times are minutes of the day, the days ISO's (1 Monday to
 * 7 Sunday).
 */
data class MovementSettings(
  val remind: Boolean,
  val idleMinutes: Int,
  val from: Int,
  val until: Int,
  val breakFrom: Int,
  val breakUntil: Int,
  val days: Set<Int>,
  val suggest: Boolean,
)

/** The step counter's count at a moment (it counts up from the phone's start). */
data class StepReading(val atMs: Long, val steps: Long)

/** What the job keeps between its runs: the last readings, and when it last reminded and suggested. */
data class MovementState(
  val readings: List<StepReading> = emptyList(),
  val remindedMs: Long? = null,
  val suggestedMs: Long? = null,
)

/** A nudge to the person: get up, or record what they seem to be doing. */
sealed interface MovementNudge {
  data object Remind : MovementNudge

  /** [activity] as the app names it: `walking` or `running`. */
  data class Suggest(val activity: String) : MovementNudge
}

/**
 * Whether to remind or suggest, from the step counter's readings (ADR 0037,
 * D1, D2): pure, so it is tested on the JVM.
 */
object Movement {
  /** Fewer steps than this over the idle time is idle. */
  const val IDLE_STEPS = 50L

  /** Steps a minute, averaged over the last span, for a walk and for a run. */
  const val WALKING = 80.0
  const val RUNNING = 140.0

  /** The span a suggestion averages over: about one run of the job. */
  private const val SPAN_MIN_MS = 10 * 60_000L
  private const val SPAN_MAX_MS = 25 * 60_000L

  /** At most one suggestion an hour. */
  const val SUGGEST_GAP_MS = 60 * 60_000L

  /** How long readings are kept. */
  const val KEEP_MS = 2 * 60 * 60_000L

  /** The job's runs drift: a reading this much short of the idle time still counts. */
  private const val SLACK_MS = 2 * 60_000L

  /**
   * [state] with [reading] added, those older than [KEEP_MS] let go, and all
   * before it where the counter went back (the phone started again).
   */
  fun withReading(state: MovementState, reading: StepReading): MovementState {
    val restarted = state.readings.lastOrNull()?.let { it.steps > reading.steps } == true
    val kept = if (restarted) emptyList() else state.readings.filter { reading.atMs - it.atMs in 0..KEEP_MS }
    return state.copy(readings = kept + reading)
  }

  /**
   * The nudge for now, the newest of [state]'s readings being now's; null for
   * none. A suggestion goes before a reminder.
   */
  fun decide(
    state: MovementState,
    settings: MovementSettings,
    zone: ZoneId,
    recording: Boolean,
    inCar: Boolean,
  ): MovementNudge? {
    val now = state.readings.lastOrNull() ?: return null
    if (recording || inCar) return null
    return suggestion(state, settings, now) ?: reminder(state, settings, zone, now)
  }

  /** [state] once [nudge] was given at [atMs]. */
  fun after(state: MovementState, nudge: MovementNudge, atMs: Long): MovementState =
    when (nudge) {
      MovementNudge.Remind -> state.copy(remindedMs = atMs)
      is MovementNudge.Suggest -> state.copy(suggestedMs = atMs)
    }

  private fun suggestion(state: MovementState, settings: MovementSettings, now: StepReading): MovementNudge? {
    if (!settings.suggest) return null
    if (state.suggestedMs?.let { now.atMs - it < SUGGEST_GAP_MS } == true) return null
    val before =
      state.readings.lastOrNull { now.atMs - it.atMs in SPAN_MIN_MS..SPAN_MAX_MS } ?: return null
    val perMinute = (now.steps - before.steps) / ((now.atMs - before.atMs) / 60_000.0)
    return when {
      perMinute >= RUNNING -> MovementNudge.Suggest("running")
      perMinute >= WALKING -> MovementNudge.Suggest("walking")
      else -> null
    }
  }

  private fun reminder(
    state: MovementState,
    settings: MovementSettings,
    zone: ZoneId,
    now: StepReading,
  ): MovementNudge? {
    if (!settings.remind) return null
    val idleMs = settings.idleMinutes * 60_000L
    if (state.remindedMs?.let { now.atMs - it < idleMs } == true) return null
    val since = state.readings.lastOrNull { it.atMs <= now.atMs - idleMs + SLACK_MS } ?: return null
    if (now.steps - since.steps >= IDLE_STEPS) return null
    // All of the idle time within the person's hours, on their day, and none of it in their break.
    val start = Instant.ofEpochMilli(since.atMs).atZone(zone)
    val end = Instant.ofEpochMilli(now.atMs).atZone(zone)
    if (start.toLocalDate() != end.toLocalDate()) return null
    if (end.dayOfWeek.value !in settings.days) return null
    val startMinute = start.hour * 60 + start.minute
    val endMinute = end.hour * 60 + end.minute
    if (startMinute < settings.from || endMinute > settings.until) return null
    if (startMinute < settings.breakUntil && endMinute > settings.breakFrom) return null
    return MovementNudge.Remind
  }
}
