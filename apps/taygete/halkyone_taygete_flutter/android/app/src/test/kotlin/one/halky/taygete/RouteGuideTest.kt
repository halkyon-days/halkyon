package one.halky.taygete

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** Following a route in the recorder (ADR 0030, D45). */
class RouteGuideTest {
  // North along 10° E for about 556 m, then east for about 715 m.
  private val lats = doubleArrayOf(50.0, 50.005, 50.005)
  private val lons = doubleArrayOf(10.0, 10.0, 10.01)
  private val turns = listOf(GuideTurn(index = 1), GuideTurn(index = 2))

  /** A point [metres] north of the start, on the first leg. */
  private fun north(metres: Double) = 50.0 + metres / 111_195.0

  private fun guide(lead: Int = 50) = RouteGuide(lats, lons, turns, leadMetres = lead)

  @Test
  fun `a turn is told once, its lead before it, and the next turn follows it`() {
    val guide = guide()
    val events = mutableListOf<GuideEvent>()
    events += guide.fix(0, north(0.0), 10.0)
    events += guide.fix(1_000, north(400.0), 10.0)
    events += guide.fix(2_000, north(510.0), 10.0)
    events += guide.fix(3_000, north(520.0), 10.0)
    events += guide.fix(4_000, 50.005, 10.001)

    assertEquals(
      listOf(GuideEvent.Next(0), GuideEvent.Turn(0), GuideEvent.Next(1)),
      events,
    )
  }

  @Test
  fun `on a bike a turn is told 100 m before it`() {
    val guide = guide(lead = 100)
    guide.fix(0, north(0.0), 10.0)
    assertEquals(emptyList<GuideEvent>(), guide.fix(1_000, north(440.0), 10.0))
    assertEquals(listOf(GuideEvent.Turn(0)), guide.fix(2_000, north(460.0), 10.0))
  }

  @Test
  fun `more than 40 m off for 10 s, a cue and the way back, told again on rejoining`() {
    val guide = guide()
    guide.fix(0, north(100.0), 10.0)
    // 60 m west of the route: 0.00084° of longitude at 50° N.
    val west = 10.0 - 60 / (111_195.0 * Math.cos(Math.toRadians(50.0)))
    assertEquals(emptyList<GuideEvent>(), guide.fix(1_000, north(200.0), west))
    assertEquals(emptyList<GuideEvent>(), guide.fix(9_000, north(200.0), west))
    val off = guide.fix(11_000, north(200.0), west).single() as GuideEvent.OffRoute
    assertEquals(60, off.metres)
    // The route lies east.
    assertTrue("${off.bearing}", off.bearing in 85..95)
    assertTrue(guide.off)
    // Told again a minute on, while still off.
    assertEquals(emptyList<GuideEvent>(), guide.fix(40_000, north(200.0), west))
    assertTrue(guide.fix(71_000, north(200.0), west).single() is GuideEvent.OffRoute)
    assertEquals(listOf(GuideEvent.Rejoined), guide.fix(72_000, north(210.0), 10.0))
  }

  @Test
  fun `a short stray, or a fix too imprecise, says nothing`() {
    val guide = guide()
    guide.fix(0, north(100.0), 10.0)
    val west = 10.0 - 60 / (111_195.0 * Math.cos(Math.toRadians(50.0)))
    guide.fix(1_000, north(150.0), west)
    assertEquals(emptyList<GuideEvent>(), guide.fix(5_000, north(200.0), 10.0))
    assertEquals(emptyList<GuideEvent>(), guide.fix(20_000, north(200.0), west, accuracyCm = 5_000))
    assertEquals(emptyList<GuideEvent>(), guide.fix(40_000, north(200.0), west, accuracyCm = 5_000))
  }

  @Test
  fun `no turn is told while off the route, and a turn passed unseen is skipped`() {
    val guide = guide()
    guide.fix(0, north(0.0), 10.0)
    // Straight on to the second leg's middle: the first turn passed unseen.
    assertEquals(listOf(GuideEvent.Next(1)), guide.fix(1_000, 50.005, 10.005))
  }

  @Test
  fun `the end is told once, within 30 m of it`() {
    val guide = guide()
    guide.fix(0, 50.005, 10.0)
    guide.fix(1_000, 50.005, 10.009)
    val events = guide.fix(2_000, 50.005, 10.0097)
    assertTrue(events.toString(), GuideEvent.Arrived in events)
    assertEquals(emptyList<GuideEvent>(), guide.fix(3_000, 50.005, 10.01))
  }

  @Test
  fun `the way back points to the nearest point of the route`() {
    // North of the turn by 100 m: the route lies south.
    assertEquals(180, RouteGuide.bearing(50.0059, 10.0, 50.005, 10.0))
    assertEquals(0, RouteGuide.bearing(50.0, 10.0, 50.001, 10.0))
    assertEquals(270, RouteGuide.bearing(50.0, 10.0, 50.0, 9.999))
  }
}
