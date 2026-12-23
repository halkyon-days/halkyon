package one.halky.taygete

import kotlin.random.Random
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The music chosen by cadence (ADR 0030, D47, D48). */
class MusicConductorTest {
  private val fast = BeatTrack("fast", 172.0)
  private val slow = BeatTrack("slow", 88.0)
  private val mid = BeatTrack("mid", 150.0)
  private val other = BeatTrack("other", 174.0)

  @Test
  fun `a track fits at its tempo, its half or its double, within 6 %`() {
    val conductor = MusicConductor(emptyList())
    assertEquals(1.0, conductor.fitOf(fast, 172)!!, 1e-9)
    assertEquals(176.0 / 176.0, conductor.fitOf(slow, 176)!!, 1e-9)
    assertEquals(180 / 172.0, conductor.fitOf(fast, 180)!!, 1e-9)
    assertNull(conductor.fitOf(fast, 190))
    assertNull(conductor.fitOf(mid, 172))
  }

  @Test
  fun `the first cadence plays a fitting track at once, without a fade`() {
    val action = MusicConductor(listOf(mid, fast), Random(1)).cadence(170)
    assertEquals(MusicAction.Play(fast, 170 / 172.0, fade = false), action)
  }

  @Test
  fun `a cadence within the stretch retunes, a small wobble does nothing`() {
    val conductor = MusicConductor(listOf(fast), Random(1))
    conductor.cadence(172)
    assertNull(conductor.cadence(173))
    assertEquals(MusicAction.Speed(176 / 172.0), conductor.cadence(176))
  }

  @Test
  fun `beyond the stretch it fades into a track that fits`() {
    val conductor = MusicConductor(listOf(fast, mid), Random(1))
    conductor.cadence(172)
    assertEquals(MusicAction.Play(mid, 152 / 150.0, fade = true), conductor.cadence(152))
  }

  @Test
  fun `a plan's new step picks anew even where the track fits`() {
    val conductor = MusicConductor(listOf(fast, other), Random(1))
    val first = (conductor.cadence(173) as MusicAction.Play).track
    val next = conductor.cadence(173, anew = true) as MusicAction.Play
    assertTrue(next.fade)
    assertTrue(next.track != first)
  }

  @Test
  fun `every fitting track plays once before any plays again`() {
    val tracks = (1..5).map { BeatTrack("t$it", 170.0 + it) }
    val conductor = MusicConductor(tracks, Random(3))
    conductor.cadence(173)
    val heard = mutableListOf(conductor.playing!!.path)
    repeat(4) { heard += (conductor.ended() as MusicAction.Play).track.path }
    assertEquals(tracks.map { it.path }.toSet(), heard.toSet())
    val again = (conductor.ended() as MusicAction.Play).track.path
    assertTrue(again != heard.last())
  }

  @Test
  fun `where nothing fits, the nearest plays as near as the stretch allows`() {
    val conductor = MusicConductor(listOf(mid, fast), Random(1))
    val action = conductor.cadence(200) as MusicAction.Play
    assertEquals(fast, action.track)
    assertEquals(1.06, action.speed, 1e-9)
  }

  @Test
  fun `without tracks it ticks a metronome at the cadence`() {
    val conductor = MusicConductor(emptyList())
    assertEquals(MusicAction.Metronome(168), conductor.cadence(168))
    assertNull(conductor.cadence(169))
    assertEquals(MusicAction.Metronome(176), conductor.cadence(176))
    assertNull(conductor.ended())
  }

  @Test
  fun `the cadence is the steps over the last 30 s, none until they span 10 s, none after a pause`() {
    val meter = CadenceMeter()
    for (i in 0 until 20) meter.step(i * 350L)
    assertNull(meter.cadence(20 * 350L))
    for (i in 20 until 100) meter.step(i * 350L)
    assertEquals(171, meter.cadence(99 * 350L))
    meter.clear()
    assertNull(meter.cadence(99 * 350L))
  }
}
