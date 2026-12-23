package one.halky.myrmex

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class LocationDwellTest {
  @Test
  fun `arriving wants entering, leaving wants exiting`() {
    assertTrue(LocationDwell.wanted(arrive = true, entering = true))
    assertFalse(LocationDwell.wanted(arrive = true, entering = false))
    assertTrue(LocationDwell.wanted(arrive = false, entering = false))
    assertFalse(LocationDwell.wanted(arrive = false, entering = true))
  }

  @Test
  fun `driving past doesn't remind`() {
    val inside = LocationDwell.inside(event = false, distance = null, age = null)
    assertFalse(LocationDwell.notify(arrive = true, inside = inside))
  }

  @Test
  fun `still inside two minutes later reminds of arriving`() {
    val inside = LocationDwell.inside(event = true, distance = 80f, age = 10_000L)
    assertTrue(LocationDwell.notify(arrive = true, inside = inside))
  }

  @Test
  fun `back inside doesn't remind of leaving`() {
    val inside = LocationDwell.inside(event = true, distance = null, age = null)
    assertFalse(LocationDwell.notify(arrive = false, inside = inside))
  }

  @Test
  fun `still outside reminds of leaving`() {
    val inside = LocationDwell.inside(event = false, distance = 400f, age = 5_000L)
    assertTrue(LocationDwell.notify(arrive = false, inside = inside))
  }

  @Test
  fun `a fresh fix outweighs the last event`() {
    assertFalse(LocationDwell.inside(event = true, distance = 500f, age = 5_000L))
    assertTrue(LocationDwell.inside(event = false, distance = 100f, age = 5_000L))
  }

  @Test
  fun `a stale fix doesn't`() {
    assertTrue(LocationDwell.inside(event = true, distance = 500f, age = 200_000L))
  }

  @Test
  fun `an inaccurate fix just beyond the circle doesn't undo an arrival`() {
    assertTrue(LocationDwell.inside(event = true, distance = 180f, age = 5_000L))
  }

  @Test
  fun `a fix enters inside the circle and leaves only beyond the margin`() {
    assertTrue(LocationDwell.insideAfter(before = null, distance = 150f))
    assertFalse(LocationDwell.insideAfter(before = null, distance = 151f))
    assertFalse(LocationDwell.insideAfter(before = false, distance = 180f))
    assertTrue(LocationDwell.insideAfter(before = true, distance = 200f))
    assertFalse(LocationDwell.insideAfter(before = true, distance = 201f))
  }

  @Test
  fun `the first fix of a place just planned crosses only by being inside`() {
    assertTrue(LocationDwell.crossed(before = null, inside = true, fresh = true))
    assertFalse(LocationDwell.crossed(before = null, inside = false, fresh = true))
    assertTrue(LocationDwell.crossed(before = false, inside = true, fresh = true))
    assertTrue(LocationDwell.crossed(before = true, inside = false, fresh = true))
    assertFalse(LocationDwell.crossed(before = true, inside = true, fresh = true))
  }

  @Test
  fun `a place waiting again on a new day reminds only after crossing`() {
    // At home over midnight, where a task for the new day reminds on arriving.
    assertFalse(LocationDwell.crossed(before = null, inside = true, fresh = false))
    assertTrue(LocationDwell.crossed(before = false, inside = true, fresh = false))
    assertTrue(LocationDwell.crossed(before = true, inside = false, fresh = false))
  }

  @Test
  fun `a fix too rough says nothing of a circle`() {
    assertTrue(LocationDwell.usable(accuracy = 100f))
    assertFalse(LocationDwell.usable(accuracy = 101f))
    assertFalse(LocationDwell.usable(accuracy = null))
  }

  @Test
  fun `the nearer the circle the sooner the next fix`() {
    assertEquals(30_000L, LocationDwell.interval(metres = 100f, stillFixes = 0))
    assertEquals(30_000L, LocationDwell.interval(metres = 600f, stillFixes = 0))
    assertEquals(95_000L, LocationDwell.interval(metres = 3_000f, stillFixes = 0))
    assertEquals(300_000L, LocationDwell.interval(metres = 50_000f, stillFixes = 0))
    assertEquals(30_000L, LocationDwell.interval(metres = null, stillFixes = 0))
  }

  @Test
  fun `a phone lying still is asked less, up to the most`() {
    assertEquals(60_000L, LocationDwell.interval(metres = 100f, stillFixes = 1))
    assertEquals(120_000L, LocationDwell.interval(metres = 100f, stillFixes = 2))
    assertEquals(300_000L, LocationDwell.interval(metres = 100f, stillFixes = 4))
    assertEquals(300_000L, LocationDwell.interval(metres = 100f, stillFixes = 40))
  }

  @Test
  fun `only a move counts as moving`() {
    assertTrue(LocationDwell.still(moved = 49f))
    assertFalse(LocationDwell.still(moved = 50f))
  }

  @Test
  fun `silence for twice the wait asked for turns to GPS`() {
    assertEquals(60_000L, LocationDwell.silentAfter(asked = 30_000L))
    assertEquals(600_000L, LocationDwell.silentAfter(asked = 300_000L))
  }

  @Test
  fun `a still fix after the wait asked for counts`() {
    assertEquals(3, LocationDwell.stillFixes(before = 2, moved = 10f, waited = 60_000L, asked = 60_000L))
    assertEquals(3, LocationDwell.stillFixes(before = 2, moved = 10f, waited = 45_000L, asked = 60_000L))
  }

  @Test
  fun `a fix sooner than asked for says nothing of lying still`() {
    assertEquals(2, LocationDwell.stillFixes(before = 2, moved = 10f, waited = 5_000L, asked = 60_000L))
    assertEquals(2, LocationDwell.stillFixes(before = 2, moved = 10f, waited = 44_000L, asked = 60_000L))
  }

  @Test
  fun `a move starts over, however soon it came`() {
    assertEquals(0, LocationDwell.stillFixes(before = 3, moved = 50f, waited = 5_000L, asked = 240_000L))
    assertEquals(0, LocationDwell.stillFixes(before = 3, moved = 900f, waited = 240_000L, asked = 240_000L))
  }

  @Test
  fun `a phone lying still takes minutes to reach the longest wait`() {
    // Each wait is asked anew, which brings a fix at once: the fix in the
    // emulator's walk that doubled it within seconds, 5 Nov 2026.
    var fixes = 0
    var elapsed = 0L
    while (LocationDwell.interval(metres = 1_000f, stillFixes = fixes) < LocationDwell.LATEST_MILLIS) {
      val asked = LocationDwell.interval(metres = 1_000f, stillFixes = fixes)
      fixes = LocationDwell.stillFixes(fixes, moved = 0f, waited = 5_000L, asked = asked)
      fixes = LocationDwell.stillFixes(fixes, moved = 0f, waited = asked, asked = asked)
      elapsed += 5_000L + asked
    }
    assertTrue(elapsed >= 7 * 60_000L)
  }
}
