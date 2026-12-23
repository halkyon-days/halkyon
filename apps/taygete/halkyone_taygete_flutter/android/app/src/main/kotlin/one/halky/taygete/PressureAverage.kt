package one.halky.taygete

import kotlin.math.roundToLong

/**
 * The barometer's readings (hPa, several a second) averaged over [windowMs] (ADR 0030, D49):
 * each window's mean, in tenths of a pascal, as the reading that closes it comes.
 */
class PressureAverage(private val windowMs: Long = 5_000) {
  private var from: Long? = null
  private var sum = 0.0
  private var count = 0

  /** Takes the reading [hPa] at [at]; the window's mean where it closed. */
  fun add(at: Long, hPa: Float): Long? {
    val start = from ?: at.also { from = it }
    sum += hPa
    count++
    if (at - start < windowMs) return null
    val mean = (sum / count * 1_000).roundToLong()
    from = null
    sum = 0.0
    count = 0
    return mean
  }
}
