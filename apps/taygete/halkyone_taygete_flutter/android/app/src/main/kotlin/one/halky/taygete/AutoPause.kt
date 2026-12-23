package one.halky.taygete

// Auto-pause by each activity's best signal (ADR 0030, D16), decided in the
// service, which runs while the app may not: steps on foot, confirmed by GPS;
// GPS speed on a bike; GPS speed on foot where steps aren't allowed (D19);
// the rower's strokes (D28); on a bike the wheel's speed while its sensor
// sends, GPS's once it has been silent 5 s (D51). On foot by steps, GPS speed
// decides while the step detector hasn't sent yet or has been silent 30 s
// (D65): a detector switched off (GrapheneOS' Sensors) or missing sends none.
// Times in milliseconds; each call returns true where it paused, false where
// it went on, null where nothing changed.

/** Decides when a recording pauses by itself, and when it goes on. */
class AutoPause(private val signal: Signal) {
  enum class Signal {
    /** On foot, by the step detector. */
    STEPS,

    /** On foot, by GPS speed: paused below 2 km/h, going on above 3 km/h. */
    FOOT_SPEED,

    /** By bike, by GPS speed: paused below 3 km/h, going on above 5 km/h. */
    BIKE_SPEED,

    /** On the rower, by its strokes: paused 5 s after the last, going on with the next. */
    STROKES,
  }

  /** Whether it paused by itself. */
  var paused = false
    private set

  private var byHand = false
  private var lastStep: Long? = null

  /** The last step the detector counted, by hand or not. */
  private var lastCounted: Long? = null
  private var slowSince: Long? = null
  private var lastFixAt: Long? = null
  private var lastFixFast = false
  private var lastWheelAt: Long? = null

  /** A step at [at]: two close together go on again (a lone one is a jostle). */
  fun step(at: Long): Boolean? {
    if (signal != Signal.STEPS) return null
    lastCounted = at
    slowSince = null
    if (byHand) return null
    val before = lastStep
    lastStep = at
    if (paused && before != null && at - before <= STEPS_TO_GO_ON_MS) {
      paused = false
      return false
    }
    return null
  }

  /** A new stroke at [at]. */
  fun stroke(at: Long): Boolean? {
    if (signal != Signal.STROKES || byHand) return null
    lastStep = at
    if (paused) {
      paused = false
      return false
    }
    return null
  }

  /** A fix at [at], moving at [metresPerSecond]. */
  fun speed(at: Long, metresPerSecond: Double): Boolean? {
    val kmh = metresPerSecond * 3.6
    lastFixAt = at
    if (signal == Signal.STEPS) {
      // Faster than walking: moving, whatever the steps say (a phone in a
      // bag counts fewer).
      lastFixFast = kmh > 5
      return if (stepless(at)) decide(at, kmh) else null
    }
    // The wheel decides while it sends (D51).
    if (signal == Signal.BIKE_SPEED && lastWheelAt?.let { at - it <= WHEEL_FRESH_MS } == true) return null
    return decide(at, kmh)
  }

  /** The bike's wheel at [at], turning at [metresPerSecond] (D51): it decides in GPS's place. */
  fun wheel(at: Long, metresPerSecond: Double): Boolean? {
    if (signal != Signal.BIKE_SPEED) return null
    lastWheelAt = at
    return decide(at, metresPerSecond * 3.6)
  }

  /** Going on above the activity's upper speed, slow below its lower. */
  private fun decide(at: Long, kmh: Double): Boolean? {
    if (byHand) return null
    val (below, above) = if (signal == Signal.BIKE_SPEED) 3.0 to 5.0 else 2.0 to 3.0
    if (paused) {
      if (kmh > above) {
        paused = false
        slowSince = null
        return false
      }
      return null
    }
    slowSince = if (kmh < below) slowSince ?: at else null
    return null
  }

  /** Time passing, at [at]: where it pauses for having stood still long enough. */
  fun tick(at: Long): Boolean? {
    if (byHand || paused) return null
    val still =
      when {
        signal == Signal.STEPS && stepless(at) -> slowSince?.let { at - it >= STILL_MS } ?: false
        signal == Signal.STROKES -> {
          // Starting counts as a stroke.
          val last = lastStep ?: at.also { lastStep = it }
          at - last >= STILL_MS
        }
        signal == Signal.STEPS -> {
          // Starting counts as a step.
          val last = lastStep ?: at.also { lastStep = it }
          val fixFresh = lastFixAt?.let { at - it <= FRESH_FIX_MS } ?: false
          at - last >= STILL_MS && !(lastFixFast && fixFresh)
        }
        else -> slowSince?.let { at - it >= STILL_MS } ?: false
      }
    if (still) {
      paused = true
      return true
    }
    return null
  }

  /** Whether no step came yet, or none for [STEPLESS_MS]: then GPS speed decides on foot (D65). */
  private fun stepless(at: Long): Boolean = lastCounted?.let { at - it >= STEPLESS_MS } ?: true

  /** Paused, or gone on, by hand at [at]: left alone while paused, starting afresh after. */
  fun byHand(paused: Boolean, at: Long = 0) {
    byHand = paused
    if (!paused) {
      this.paused = false
      lastStep = at
      slowSince = null
    }
  }

  private companion object {
    const val STILL_MS = 5_000L
    const val STEPS_TO_GO_ON_MS = 2_000L
    const val FRESH_FIX_MS = 3_000L
    const val WHEEL_FRESH_MS = 5_000L
    const val STEPLESS_MS = 30_000L
  }
}
