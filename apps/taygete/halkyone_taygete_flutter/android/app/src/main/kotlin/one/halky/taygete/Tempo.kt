package one.halky.taygete

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * A track's tempo worked out from its audio (ADR 0030, D47): the onsets as the spectrum's
 * rise from frame to frame (spectral flux, about 86 frames a second), their autocorrelation
 * over the lags of 50 to 220 beats per minute, weighed towards 120 by an octave either side
 * as people tap along, the peak refined between its neighbours. A track the beat of which
 * repeats too weakly has none. Its half and double fit a cadence too, which the player
 * counts (10c), so a tempo found an octave off still serves.
 */
object Tempo {
  private const val FRAMES_A_SECOND = 86.0
  private const val SLOWEST = 50.0
  private const val FASTEST = 220.0

  /** How strongly the beat must repeat: noise stays well below it. */
  const val STEADY = 0.15

  /** The beats per minute of mono [samples] at [sampleRate]; null where there is no steady beat. */
  fun of(samples: FloatArray, sampleRate: Int): Double? {
    val hop = max(1, (sampleRate / FRAMES_A_SECOND).roundToInt())
    val rate = sampleRate.toDouble() / hop
    val envelope = onsets(samples, hop)
    if (envelope.size < rate * 10) return null
    val mean = envelope.average()
    val centred = DoubleArray(envelope.size) { envelope[it] - mean }
    val energy = centred.sumOf { it * it }
    if (energy <= 0.0) return null
    val shortest = (rate * 60 / FASTEST).toInt()
    val longest = (rate * 60 / SLOWEST).toInt() + 1
    if (longest + 2 >= centred.size) return null
    val correlation = DoubleArray(longest + 2) { lag ->
      if (lag == 0) {
        1.0
      } else {
        var sum = 0.0
        for (i in 0 until centred.size - lag) sum += centred[i] * centred[i + lag]
        sum / energy * centred.size / (centred.size - lag)
      }
    }
    var best = -1
    var bestScore = 0.0
    for (lag in max(shortest, 1)..longest) {
      val peak = correlation[lag] >= correlation[lag - 1] && correlation[lag] >= correlation[lag + 1]
      if (!peak) continue
      val octaves = ln(60 * rate / lag / 120) / ln(2.0)
      val score = correlation[lag] * exp(-0.5 * octaves * octaves)
      if (score > bestScore) {
        best = lag
        bestScore = score
      }
    }
    if (best < 0 || correlation[best] < STEADY) return null
    // The parabola through the peak and its neighbours.
    val left = correlation[best - 1]
    val middle = correlation[best]
    val right = correlation[best + 1]
    val bend = left - 2 * middle + right
    val shift = if (bend == 0.0) 0.0 else 0.5 * (left - right) / bend
    return 60 * rate / (best + shift.coerceIn(-0.5, 0.5))
  }

  /** The spectral flux of [samples], a frame each [hop] samples, its local mean taken off. */
  internal fun onsets(samples: FloatArray, hop: Int): DoubleArray {
    var size = 1
    while (size < hop * 4) size *= 2
    val window = DoubleArray(size) { 0.5 - 0.5 * cos(2 * PI * it / size) }
    val frames = if (samples.size < size) 0 else (samples.size - size) / hop + 1
    val flux = DoubleArray(frames)
    var before = DoubleArray(size / 2)
    val real = DoubleArray(size)
    val imaginary = DoubleArray(size)
    for (frame in 0 until frames) {
      val start = frame * hop
      for (i in 0 until size) {
        real[i] = samples[start + i] * window[i]
        imaginary[i] = 0.0
      }
      fft(real, imaginary)
      val now = DoubleArray(size / 2) { ln(1 + 100 * sqrt(real[it] * real[it] + imaginary[it] * imaginary[it])) }
      if (frame > 0) {
        var rise = 0.0
        for (i in now.indices) rise += max(0.0, now[i] - before[i])
        flux[frame] = rise
      }
      before = now
    }
    // A rise counts against the frames around it, about 0.4 s, so that loud passages don't
    // outweigh the beat.
    val half = (FRAMES_A_SECOND * 0.2).roundToInt()
    val prefix = DoubleArray(frames + 1)
    for (i in 0 until frames) prefix[i + 1] = prefix[i] + flux[i]
    return DoubleArray(frames) {
      val from = max(0, it - half)
      val to = minOf(frames, it + half + 1)
      max(0.0, flux[it] - (prefix[to] - prefix[from]) / (to - from))
    }
  }

  /** The discrete Fourier transform of [real] and [imaginary] in place; their size a power of 2. */
  private fun fft(real: DoubleArray, imaginary: DoubleArray) {
    val n = real.size
    var j = 0
    for (i in 1 until n) {
      var bit = n shr 1
      while (j and bit != 0) {
        j = j xor bit
        bit = bit shr 1
      }
      j = j xor bit
      if (i < j) {
        real[i] = real[j].also { real[j] = real[i] }
        imaginary[i] = imaginary[j].also { imaginary[j] = imaginary[i] }
      }
    }
    var length = 2
    while (length <= n) {
      val angle = -2 * PI / length
      val stepReal = cos(angle)
      val stepImaginary = sin(angle)
      for (start in 0 until n step length) {
        var turnReal = 1.0
        var turnImaginary = 0.0
        for (k in 0 until length / 2) {
          val a = start + k
          val b = a + length / 2
          val bReal = real[b] * turnReal - imaginary[b] * turnImaginary
          val bImaginary = real[b] * turnImaginary + imaginary[b] * turnReal
          real[b] = real[a] - bReal
          imaginary[b] = imaginary[a] - bImaginary
          real[a] += bReal
          imaginary[a] += bImaginary
          val next = turnReal * stepReal - turnImaginary * stepImaginary
          turnImaginary = turnReal * stepImaginary + turnImaginary * stepReal
          turnReal = next
        }
      }
      length *= 2
    }
  }
}
