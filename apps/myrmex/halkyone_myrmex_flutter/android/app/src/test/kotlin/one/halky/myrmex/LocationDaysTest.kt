package one.halky.myrmex

import java.time.LocalDate
import java.time.ZoneId
import java.time.ZonedDateTime
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class LocationDaysTest {
  private val today = LocalDate.of(2026, 11, 7)

  @Test
  fun `a task for tomorrow stays quiet today`() {
    assertFalse(LocationDays.due(from = "2026-11-08", today = today))
  }

  @Test
  fun `a task for today, an overdue one and one without a day remind`() {
    assertTrue(LocationDays.due(from = "2026-11-07", today = today))
    assertTrue(LocationDays.due(from = "2026-11-01", today = today))
    assertTrue(LocationDays.due(from = null, today = today))
  }

  @Test
  fun `a day it can't read doesn't silence a task`() {
    assertTrue(LocationDays.due(from = "someday", today = today))
  }

  @Test
  fun `reminding marks the day, so the next day reminds again`() {
    val mark = LocationDays.done(taskId = "a", stamp = 7, day = today)
    assertEquals(mark, LocationDays.done(taskId = "a", stamp = 7, day = today))
    assertNotEquals(mark, LocationDays.done(taskId = "a", stamp = 7, day = today.plusDays(1)))
    assertNotEquals(mark, LocationDays.done(taskId = "a", stamp = 8, day = today))
  }

  @Test
  fun `the next day starts at midnight, a change of the clocks too`() {
    val berlin = ZoneId.of("Europe/Berlin")
    val evening = ZonedDateTime.of(2026, 10, 24, 22, 30, 0, 0, berlin)
    assertEquals(
      ZonedDateTime.of(2026, 10, 25, 0, 0, 0, 0, berlin).toInstant(),
      LocationDays.nextDay(evening),
    )
  }
}
