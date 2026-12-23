package one.halky.taygete

import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin
import kotlin.random.Random
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/** A track's tempo from its audio (ADR 0030, D47), on beats of known tempo. */
class TempoTest {
  private val rate = 22_050

  /**
   * [seconds] of a kick on every beat at [bpm], a hi-hat on every off-beat where [hats], over
   * a steady tone and some noise, as a mix of music has them.
   */
  private fun beats(bpm: Double, seconds: Int = 30, hats: Boolean = false, noise: Float = 0.05f): FloatArray {
    val random = Random(7)
    val beat = rate * 60 / bpm
    return FloatArray(rate * seconds) { i ->
      val sinceBeat = (i % beat) / rate
      val sinceHalf = ((i + beat / 2) % beat) / rate
      val kick = exp(-sinceBeat * 30) * sin(2 * PI * 60 * sinceBeat)
      val hat = if (hats) exp(-sinceHalf * 80) * (random.nextDouble() - 0.5) * 0.6 else 0.0
      val tone = 0.2 * sin(2 * PI * 220 * i / rate)
      (kick + hat + tone).toFloat() + (random.nextFloat() - 0.5f) * noise
    }
  }

  @Test
  fun `a steady kick gives its tempo within a beat a minute`() {
    for (bpm in listOf(90.0, 128.0, 140.0, 174.0)) {
      val found = Tempo.of(beats(bpm), rate)
      assertNotNull("$bpm", found)
      assertEquals("$bpm", bpm, found!!, 1.0)
    }
  }

  @Test
  fun `off-beat hi-hats don't double a tempo near 120`() {
    assertEquals(100.0, Tempo.of(beats(100.0, hats = true), rate)!!, 1.0)
  }

  @Test
  fun `a slow tempo may come out doubled, which the player counts as fitting`() {
    val found = Tempo.of(beats(60.0), rate)!!
    val fits = listOf(60.0, 120.0).any { kotlin.math.abs(found - it) <= 1.0 }
    assertEquals("$found", true, fits)
  }

  @Test
  fun `silence, noise and too short a piece have none`() {
    assertNull(Tempo.of(FloatArray(rate * 30), rate))
    val random = Random(3)
    assertNull(Tempo.of(FloatArray(rate * 30) { random.nextFloat() - 0.5f }, rate))
    assertNull(Tempo.of(beats(128.0, seconds = 5), rate))
  }

  @Test
  fun `another sample rate gives the same tempo`() {
    val at44 = 44_100
    val beat = at44 * 60 / 128.0
    val samples = FloatArray(at44 * 20) { i ->
      val since = (i % beat) / at44
      (exp(-since * 30) * sin(2 * PI * 60 * since)).toFloat()
    }
    assertEquals(128.0, Tempo.of(samples, at44)!!, 1.0)
  }
}
