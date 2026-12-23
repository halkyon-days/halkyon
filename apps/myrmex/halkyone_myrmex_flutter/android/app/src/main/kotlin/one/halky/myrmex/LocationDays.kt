package one.halky.myrmex

import java.time.Instant
import java.time.LocalDate
import java.time.ZonedDateTime
import java.time.format.DateTimeParseException

/**
 * When a place reminds (ADR 0033, D32's amendment of 7 Nov 2026): once a day,
 * from the task's day on. A task for tomorrow stays quiet today; an overdue
 * one, or one without a day, reminds on each day the phone arrives; a daily
 * one once a day, not again after it was ticked off in the morning.
 */
object LocationDays {
  /** Whether a task for [from] (`YYYY-MM-DD`, null without a day) reminds [today]. */
  fun due(from: String?, today: LocalDate): Boolean {
    val day = from?.let {
      try {
        LocalDate.parse(it)
      } catch (_: DateTimeParseException) {
        null
      }
    } ?: return true
    return !day.isAfter(today)
  }

  /** What marks the task [taskId], as [stamp] says it is, as having reminded on [day]. */
  fun done(taskId: String, stamp: Int, day: LocalDate): String = "$taskId:$stamp:$day"

  /** When the day after [now]'s starts, where [now] is. */
  fun nextDay(now: ZonedDateTime): Instant =
    now.toLocalDate().plusDays(1).atStartOfDay(now.zone).toInstant()
}
