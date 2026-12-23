package one.halky.myrmex

/**
 * Whether a place reminds now (ADR 0033, D32): the pure half of the dwell, so
 * that driving past one EDEKA on the way to the next doesn't, and how often
 * the phone looks where it is. A fix tells when it crosses the circle;
 * [CHECK_AFTER_MILLIS] later this decides.
 */
object LocationDwell {
  /** The circle around a place. */
  const val RADIUS_METRES = 150f

  /** How long after crossing the circle the phone must still be on that side. */
  const val CHECK_AFTER_MILLIS = 120_000L

  /** A fix newer than this says better than the system's last event. */
  const val FRESH_MILLIS = 90_000L

  /** A fix is still inside up to here: its error shouldn't undo an arrival. */
  const val INSIDE_METRES = 200f

  /**
   * Whether the phone is inside the circle: by a fresh fix, [distance] metres
   * away and [age] milliseconds old, else as the system last said, [event].
   */
  fun inside(event: Boolean, distance: Float?, age: Long?): Boolean =
    if (distance != null && age != null && age <= FRESH_MILLIS) {
      distance <= (if (event) INSIDE_METRES else RADIUS_METRES)
    } else {
      event
    }

  /** A fix rougher than this says nothing of a circle of [RADIUS_METRES]. */
  const val USABLE_METRES = 100f

  /** The fastest the phone is taken to travel towards a place: 108 km/h. */
  private const val FASTEST_METRES_A_SECOND = 30f

  /** The soonest next fix, near a circle and moving. */
  const val SOONEST_MILLIS = 30_000L

  /** The latest next fix, whatever the distance. */
  const val LATEST_MILLIS = 300_000L

  /** Moved less than this since the last fix, the phone counts as lying still. */
  private const val STILL_METRES = 50f

  /** Whether a fix of [accuracy] metres can be told from a circle. */
  fun usable(accuracy: Float?): Boolean = accuracy != null && accuracy <= USABLE_METRES

  /** Whether the phone, [before] in or out (null: not known), is inside, a fix [distance] metres away. */
  fun insideAfter(before: Boolean?, distance: Float): Boolean =
    distance <= (if (before == true) INSIDE_METRES else RADIUS_METRES)

  /**
   * Whether that crossed the circle. A first fix outside crossed nothing; one
   * inside did only for a place [fresh]ly planned (a task made or changed
   * there), not for one waiting again on a new day: at home over midnight
   * is no arriving.
   */
  fun crossed(before: Boolean?, inside: Boolean, fresh: Boolean): Boolean =
    if (before == null) fresh && inside else before != inside

  /** Whether the phone, [moved] metres since the last fix, lies still. */
  fun still(moved: Float): Boolean = moved < STILL_METRES

  /**
   * How long without a usable fix, [asked] being the wait asked for, until
   * the fused provider counts as silent and GPS is asked itself. Twice the
   * wait, as one fix late is no silence.
   */
  fun silentAfter(asked: Long): Long = asked * 2

  /**
   * How many fixes the phone has lain still, [before] this one, [moved] metres
   * from the last and [waited] milliseconds after it, [asked] being the wait
   * asked for. A move starts over. A fix sooner than asked says nothing (a
   * quarter short still counts, as Android may hand one over a little early):
   * asking anew brings one at once, and counting those reached the longest
   * wait within a minute or two.
   */
  fun stillFixes(before: Int, moved: Float, waited: Long, asked: Long): Int = when {
    !still(moved) -> 0
    waited * 4 >= asked * 3 -> before + 1
    else -> before
  }

  /**
   * How long until the next fix: as long as reaching the nearest circle,
   * [metres] away, takes at the fastest, doubled for each of [stillFixes]
   * fixes the phone lay still, between [SOONEST_MILLIS] and [LATEST_MILLIS].
   */
  fun interval(metres: Float?, stillFixes: Int): Long {
    val away = ((metres ?: 0f) - RADIUS_METRES).coerceAtLeast(0f)
    val reach = (away / FASTEST_METRES_A_SECOND).toLong() * 1000
    val base = reach.coerceIn(SOONEST_MILLIS, LATEST_MILLIS)
    return (base shl stillFixes.coerceAtMost(MOST_DOUBLINGS)).coerceAtMost(LATEST_MILLIS)
  }

  /** Enough for [SOONEST_MILLIS] to pass [LATEST_MILLIS]. */
  private const val MOST_DOUBLINGS = 4

  /** Whether a crossing just seen, [entering] or not, needs a check at all. */
  fun wanted(arrive: Boolean, entering: Boolean): Boolean = arrive == entering

  /** Whether to notify at the check: still inside on arriving, still outside on leaving. */
  fun notify(arrive: Boolean, inside: Boolean): Boolean = arrive == inside
}
