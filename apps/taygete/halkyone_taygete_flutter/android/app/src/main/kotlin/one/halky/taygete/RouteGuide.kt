package one.halky.taygete

import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sqrt

/** A turn of the route as the recorder tells it (ADR 0030, D45): at the route's point [index], with what is said. */
data class GuideTurn(val index: Int, val say: String = "")

/** What following a route gives, for the recorder to write and cue. */
sealed interface GuideEvent {
  /** The turn to come is the route's turn [index] now; the number of turns where none is left. */
  data class Next(val index: Int) : GuideEvent

  /** Turn [index] is the lead ahead: told. */
  data class Turn(val index: Int) : GuideEvent

  /** Off the route: [metres] to its nearest point (to 10 m), which lies at [bearing] degrees from north. */
  data class OffRoute(val metres: Int, val bearing: Int) : GuideEvent

  data object Rejoined : GuideEvent

  /** Within [ARRIVED_METRES] of the route's end. */
  data object Arrived : GuideEvent
}

/**
 * Follows a route along its points (D45), offline, on each fix: where on
 * the route the person is, the next turn told [leadMetres] before it; more
 * than [OFF_METRES] off for [OFF_FOR_MS], a cue with the way back to the
 * route's nearest point, again every [OFF_AGAIN_MS] while off, and told
 * again once back within [ON_METRES]. Fixes less precise than the app counts
 * (D20) are left out, as are those while paused (the recorder doesn't hand
 * them in).
 */
class RouteGuide(
  private val lats: DoubleArray,
  private val lons: DoubleArray,
  private val turns: List<GuideTurn>,
  private val leadMetres: Int,
) {
  companion object {
    const val OFF_METRES = 40.0
    const val ON_METRES = 30.0
    const val OFF_FOR_MS = 10_000L
    const val OFF_AGAIN_MS = 60_000L
    const val ARRIVED_METRES = 30.0

    /** How far ahead of where it stands, and behind, a fix is looked for first. */
    private const val AHEAD_METRES = 500.0
    private const val BEHIND_METRES = 100.0

    /** How far past a turn it counts as passed. */
    private const val PASSED_METRES = 10.0
    private const val EARTH_METRES = 6_371_008.8

    /** The bearing from one point to another, in whole degrees from north, clockwise. */
    fun bearing(fromLat: Double, fromLon: Double, toLat: Double, toLon: Double): Int {
      val p1 = Math.toRadians(fromLat)
      val p2 = Math.toRadians(toLat)
      val dl = Math.toRadians(toLon - fromLon)
      val y = Math.sin(dl) * cos(p2)
      val x = cos(p1) * Math.sin(p2) - Math.sin(p1) * cos(p2) * cos(dl)
      return ((Math.toDegrees(atan2(y, x)) + 360).roundToInt()) % 360
    }
  }

  /** How far along the route each point is. */
  private val along =
    DoubleArray(lats.size).also { along ->
      for (i in 1 until lats.size) {
        along[i] = along[i - 1] + PlanMeasures.metresBetween(lats[i - 1], lons[i - 1], lats[i], lons[i])
      }
    }
  private val turnAlong = turns.map { along.getOrElse(it.index) { along.lastOrNull() ?: 0.0 } }

  /** How far along the route the person was last seen on it; null before. */
  private var progress: Double? = null
  private var next = 0
  private var nextTold: Int? = null
  private val told = mutableSetOf<Int>()
  private var offSince: Long? = null
  private var lastOffCue: Long? = null
  private var arrived = false

  /** Whether the person is off the route now. */
  var off = false
    private set

  /** Takes the fix [lat], [lon] at [at] in. */
  fun fix(at: Long, lat: Double, lon: Double, accuracyCm: Long = 0): List<GuideEvent> {
    if (lats.size < 2 || accuracyCm > PlanMeasures.MAX_ACCURACY_CM) return emptyList()
    val events = mutableListOf<GuideEvent>()
    var nearest = nearest(lat, lon, progress)
    if (nearest.metres > OFF_METRES && progress != null) nearest = nearest(lat, lon, null)
    if (nearest.metres > OFF_METRES) {
      val since = offSince ?: at.also { offSince = it }
      val last = lastOffCue
      if (at - since >= OFF_FOR_MS && (last == null || at - last >= OFF_AGAIN_MS)) {
        off = true
        lastOffCue = at
        events +=
          GuideEvent.OffRoute(
            metres = (nearest.metres / 10).roundToInt() * 10,
            bearing = bearing(lat, lon, nearest.lat, nearest.lon),
          )
      }
      return events
    }
    if (off) {
      if (nearest.metres > ON_METRES) return events
      off = false
      lastOffCue = null
      events += GuideEvent.Rejoined
    }
    offSince = null
    val now = nearest.along
    progress = now
    while (next < turns.size && now > turnAlong[next] + PASSED_METRES) next++
    if (nextTold != next) {
      nextTold = next
      events += GuideEvent.Next(next)
    }
    if (next < turns.size && next !in told && turnAlong[next] - now <= leadMetres) {
      told += next
      events += GuideEvent.Turn(next)
    }
    if (!arrived && along.last() - now <= ARRIVED_METRES) {
      arrived = true
      events += GuideEvent.Arrived
    }
    return events
  }

  /** What is said for turn [index]. */
  fun say(index: Int): String = turns.getOrNull(index)?.say.orEmpty()

  private class Nearest(val metres: Double, val along: Double, val lat: Double, val lon: Double)

  /**
   * The route's point nearest to [lat], [lon]: among the segments around
   * [around] where given, else among all.
   */
  private fun nearest(lat: Double, lon: Double, around: Double?): Nearest {
    var best: Nearest? = null
    val metresPerLon = EARTH_METRES * Math.toRadians(1.0) * cos(Math.toRadians(lat))
    val metresPerLat = EARTH_METRES * Math.toRadians(1.0)
    for (i in 0 until lats.size - 1) {
      if (around != null && (along[i] > around + AHEAD_METRES || along[i + 1] < around - BEHIND_METRES)) continue
      // In metres on a plane about the fix, near enough over a segment.
      val ax = (lons[i] - lon) * metresPerLon
      val ay = (lats[i] - lat) * metresPerLat
      val bx = (lons[i + 1] - lon) * metresPerLon
      val by = (lats[i + 1] - lat) * metresPerLat
      val dx = bx - ax
      val dy = by - ay
      val length = dx * dx + dy * dy
      val t = if (length == 0.0) 0.0 else (-(ax * dx + ay * dy) / length).coerceIn(0.0, 1.0)
      val x = ax + t * dx
      val y = ay + t * dy
      val metres = sqrt(x * x + y * y)
      if (best == null || metres < best.metres) {
        best =
          Nearest(
            metres = metres,
            along = along[i] + t * (along[i + 1] - along[i]),
            lat = lats[i] + t * (lats[i + 1] - lats[i]),
            lon = lons[i] + t * (lons[i + 1] - lons[i]),
          )
      }
    }
    return best ?: Nearest(Double.MAX_VALUE, 0.0, lat, lon)
  }
}
