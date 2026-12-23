package one.halky.taygete

import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * A step as the recorder runs it (ADR 0030, D42): how it ends, its target, what is said as it
 * starts, and the cadence its music follows where its target asks for one (D47).
 */
data class RunStep(
  val seconds: Int? = null,
  val metres: Int? = null,
  val target: RunTarget? = null,
  val say: String = "",
  val cadence: Int? = null,
)

/** A target's range, its kind one of `pace`, `speed`, `heartRate`, `split`, `watts`, `strokeRate` (zones come as heart rates). */
data class RunTarget(val kind: String, val low: Double, val high: Double) {
  /** Whether a lower figure is the harder: a pace's, a split's. */
  val lowerIsHarder: Boolean
    get() = kind == "pace" || kind == "split"
}

/** What running a plan gives, for the recorder to write and cue. */
sealed interface PlanEvent {
  data class Started(val index: Int) : PlanEvent

  /** The last seconds of a timed step: 3, 2, 1. */
  data class Countdown(val left: Int) : PlanEvent

  /** Off target: [harder] where the person should push, else ease off. */
  data class OffTarget(val harder: Boolean) : PlanEvent

  data object Done : PlanEvent
}

/**
 * Runs a plan's steps on a recording's moving time and distance (D42): a
 * timed step ends once it has moved that long, a measured one once it went
 * that far, any step with a lap tap; the last three seconds of a timed step
 * are counted down; off target, a cue at most every [offTargetEveryMs],
 * none in a step's first [graceMs], where [offTargetCues].
 */
class PlanRunner(
  private val steps: List<RunStep>,
  private val offTargetCues: Boolean,
  private val graceMs: Long = 15_000,
  private val offTargetEveryMs: Long = 30_000,
) {
  var index = -1
    private set
  private var lastTick = 0L
  private var wasPaused = false
  private var stepMovingMs = 0L
  private var stepFromMetres = 0.0
  private var counted = mutableSetOf<Int>()
  private var lastOffTarget: Long? = null
  private var done = false

  /** Starts the first step at [now], [metres] gone so far. */
  fun start(now: Long, metres: Double): List<PlanEvent> {
    lastTick = now
    return next(metres)
  }

  /**
   * Moves on to [now]: [paused] as the recording is now, [metres] gone in
   * all, [measure] the figure a target's kind has now (null: none).
   */
  fun tick(now: Long, paused: Boolean, metres: Double, measure: (String) -> Double?): List<PlanEvent> {
    if (done || index < 0) return emptyList()
    if (!wasPaused) stepMovingMs += now - lastTick
    lastTick = now
    wasPaused = paused
    val step = steps[index]
    val events = mutableListOf<PlanEvent>()
    step.seconds?.let { seconds ->
      val leftMs = seconds * 1000L - stepMovingMs
      if (leftMs <= 0) return next(metres)
      val left = ((leftMs + 999) / 1000).toInt()
      if (left <= 3 && counted.add(left)) events += PlanEvent.Countdown(left)
    }
    step.metres?.let { if (metres - stepFromMetres >= it) return next(metres) }
    val target = step.target
    if (target != null && offTargetCues && !paused && stepMovingMs >= graceMs) {
      val value = measure(target.kind)
      val since = lastOffTarget
      if (value != null && (since == null || now - since >= offTargetEveryMs)) {
        val below = value < target.low
        val above = value > target.high
        if (below || above) {
          lastOffTarget = now
          events += PlanEvent.OffTarget(harder = if (target.lowerIsHarder) above else below)
        }
      }
    }
    return events
  }

  /** The person tapped Lap: the step ends, whatever it ends by. */
  fun lap(metres: Double): List<PlanEvent> = if (done || index < 0) emptyList() else next(metres)

  private fun next(metres: Double): List<PlanEvent> {
    index++
    stepMovingMs = 0
    stepFromMetres = metres
    counted = mutableSetOf()
    lastOffTarget = null
    if (index >= steps.size) {
      done = true
      return listOf(PlanEvent.Done)
    }
    return listOf(PlanEvent.Started(index))
  }
}

/**
 * What a plan's targets are measured by, as the recorder sees it: the
 * distance as the app saves it (`distanceOf`): the rower's metres, the
 * wheel's where GPS fell short of it (D49), else through fixes precise
 * enough, each counted while not paused (D20); the pace and speed over the
 * last 30 s; the last heart rate, stroke rate and watts, each fresh for 5 s.
 */
class PlanMeasures(private val windowMs: Long = 30_000, private val freshMs: Long = 5_000) {
  private data class At(val at: Long, val metres: Double)

  private var lastLat: Double? = null
  private var lastLon: Double? = null
  private var paused = false
  private var gpsMetres = 0.0
  private var lastRowed: Int? = null
  private var rowedMetres: Double? = null
  private var lastWheel: Long? = null
  private var wheelTurns = 0L
  private val recent = ArrayDeque<At>()
  private var heart: Pair<Long, Int>? = null
  private var rowing: Triple<Long, Double?, Int?>? = null
  private var power: Pair<Long, Int>? = null

  /** The wheel's circumference in millimetres (D49); null: no wheel distance, as in the app. */
  var wheelMm: Int? = null

  /** How far it went so far. */
  val metres: Double
    get() {
      rowedMetres?.let { return it }
      val wheel = wheelMm?.let { wheelTurns * it / 1000.0 }
      // The app's `usesWheel`: GPS below 90 % of the wheel couldn't follow it (a trainer, a tunnel).
      return if (wheel != null && wheel > 0 && gpsMetres < wheel * WHEEL_SHARE) wheel else gpsMetres
    }

  fun fix(at: Long, lat: Double, lon: Double, accuracyCm: Long) {
    if (paused || accuracyCm > MAX_ACCURACY_CM) return
    val fromLat = lastLat
    val fromLon = lastLon
    if (fromLat != null && fromLon != null) gpsMetres += metresBetween(fromLat, fromLon, lat, lon)
    lastLat = lat
    lastLon = lon
    remember(at)
  }

  fun pause(paused: Boolean) {
    this.paused = paused
    // A pause breaks the line, as the app's distance does.
    lastLat = null
    lastLon = null
    recent.clear()
  }

  /** A rower's frame, [metres] its total from the first: its growth counted while not paused, as the app's. */
  fun rowed(at: Long, metres: Int?, strokeRate: Double?, watts: Int?) {
    metres?.let {
      val before = lastRowed
      lastRowed = it
      val grown = if (before != null && !paused && it > before) it - before else 0
      rowedMetres = (rowedMetres ?: 0.0) + grown
      remember(at)
    }
    rowing = Triple(at, strokeRate, watts)
  }

  /** The wheel's [revolutions] from its first frame (`WheelCount`): their growth counted while not paused. */
  fun wheeled(at: Long, revolutions: Long) {
    val before = lastWheel
    lastWheel = revolutions
    if (before != null && !paused && revolutions > before) wheelTurns += revolutions - before
    remember(at)
  }

  /** The bike's power meter's watts (D49), which a watts target reads as it reads the rower's. */
  fun powered(at: Long, watts: Int) {
    power = at to watts
  }

  fun heart(at: Long, bpm: Int) {
    heart = at to bpm
  }

  /** The figure [kind] has at [now]; null where there is none. */
  fun measure(kind: String, now: Long): Double? =
    when (kind) {
      "heartRate" -> heart?.takeIf { now - it.first <= freshMs }?.second?.toDouble()
      "strokeRate" -> rowing?.takeIf { now - it.first <= freshMs }?.second
      "watts" ->
        power?.takeIf { now - it.first <= freshMs }?.second?.toDouble()
          ?: rowing?.takeIf { now - it.first <= freshMs }?.third?.toDouble()
      else -> {
        val first = recent.firstOrNull()
        val last = recent.lastOrNull()
        val seconds = if (first == null || last == null) 0.0 else (last.at - first.at) / 1000.0
        val gone = if (first == null || last == null) 0.0 else last.metres - first.metres
        if (seconds < 10 || gone < 10) {
          null
        } else {
          when (kind) {
            "pace" -> seconds * 1000 / gone
            "speed" -> gone / seconds * 3.6
            "split" -> seconds * 500 / gone
            else -> null
          }
        }
      }
    }

  private fun remember(at: Long) {
    recent.addLast(At(at, metres))
    while (recent.isNotEmpty() && at - recent.first().at > windowMs) recent.removeFirst()
  }

  companion object {
    /** The app's limit for a fix counted (D20). */
    const val MAX_ACCURACY_CM = 2000L

    /** The app's share of the wheel's distance GPS must reach to give the distance (D49). */
    const val WHEEL_SHARE = 0.9

    fun metresBetween(lat1: Double, lon1: Double, lat2: Double, lon2: Double): Double {
      val p1 = Math.toRadians(lat1)
      val p2 = Math.toRadians(lat2)
      val dp = p2 - p1
      val dl = Math.toRadians(lon2 - lon1)
      val h = sin(dp / 2) * sin(dp / 2) + cos(p1) * cos(p2) * sin(dl / 2) * sin(dl / 2)
      return 2 * 6_371_008.8 * asin(sqrt(h))
    }
  }
}
