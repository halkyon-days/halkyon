package one.halky.taygete

import java.util.Locale
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** The announcements every km on foot, every 5 km by bike (ADR 0030, D49). */
class AnnouncerTest {
  private fun counts(word: String, plural: String, size: Int) =
    List(size) { if (it == 1) "1 $word" else "$it $plural" }

  private val run =
    AnnounceWords(
      every = 1000,
      distances = List(100) { if (it == 0) "1 kilometre" else "${it + 1} kilometres" },
      hours = counts("hour", "hours", 24),
      minutes = counts("minute", "minutes", 60),
      seconds = counts("second", "seconds", 60),
      time = "Time {time}",
      pace = "Pace {pace} a kilometre",
      speed = null,
      heartRate = "Heart rate {bpm}",
      locale = Locale.UK,
    )

  @Test
  fun `each km passed is announced once, with the moving time and the split`() {
    val announcer = Announcer(1000, start = 0)
    var now = 0L
    var metres = 0.0
    val heard = mutableListOf<Announcement>()
    // 4 m/s for 600 s: 2400 m, a tick a second.
    repeat(600) {
      now += 1000
      metres += 4
      announcer.tick(now, paused = false, metres = metres)?.let(heard::add)
    }
    assertEquals(listOf(1, 2), heard.map { it.count })
    assertEquals(250_000L, heard[0].movingMs)
    assertEquals(250_000L, heard[0].splitMs)
    assertEquals(500_000L, heard[1].movingMs)
    assertEquals(250_000L, heard[1].splitMs)
    assertEquals(1000.0, heard[1].splitMetres, 1e-9)
  }

  @Test
  fun `a pause's time counts neither in the moving time nor the split`() {
    val announcer = Announcer(1000, start = 0)
    var now = 0L
    var metres = 0.0
    repeat(200) {
      now += 1000
      metres += 2.5
      assertNull(announcer.tick(now, paused = false, metres = metres))
    }
    repeat(60) {
      now += 1000
      assertNull(announcer.tick(now, paused = true, metres = metres))
    }
    var heard: Announcement? = null
    while (heard == null) {
      now += 1000
      metres += 2.5
      heard = announcer.tick(now, paused = false, metres = metres)
    }
    assertEquals(400_000L, heard.movingMs)
  }

  @Test
  fun `a jump of several km says the last of them`() {
    val announcer = Announcer(1000, start = 0)
    assertNull(announcer.tick(1000, paused = false, metres = 10.0))
    assertEquals(3, announcer.tick(2000, paused = false, metres = 3100.0)?.count)
    assertNull(announcer.tick(3000, paused = false, metres = 3200.0))
  }

  @Test
  fun `a run's line says the distance, the time, the split's pace and the heart rate`() {
    val line = run.say(Announcement(count = 2, movingMs = 625_000, splitMs = 312_000, splitMetres = 1000.0), bpm = 152)
    assertEquals(
      "2 kilometres. Time 10 minutes 25 seconds. Pace 5 minutes 12 seconds a kilometre. Heart rate 152.",
      line,
    )
  }

  @Test
  fun `parts that are none are left out, seconds too after the first hour, the heart rate where none came`() {
    val line = run.say(Announcement(count = 1, movingMs = 3_725_000, splitMs = 300_000, splitMetres = 1000.0), bpm = null)
    assertEquals("1 kilometre. Time 1 hour 2 minutes. Pace 5 minutes a kilometre.", line)
  }

  @Test
  fun `a ride says its speed in the app's language, and a distance past the spelled ones as digits`() {
    val ride =
      run.copy(
        every = 5000,
        distances = listOf("5 Kilometer"),
        pace = null,
        speed = "Tempo {speed} Kilometer pro Stunde",
        locale = Locale.GERMANY,
      )
    val line = ride.say(Announcement(count = 1, movingMs = 600_000, splitMs = 600_000, splitMetres = 5000.0), bpm = null)
    assertEquals("5 Kilometer. Time 10 minutes. Tempo 30,0 Kilometer pro Stunde.", line)
    val far = ride.say(Announcement(count = 2, movingMs = 1_200_000, splitMs = 600_000, splitMetres = 5000.0), bpm = null)
    assertEquals("10 km. Time 20 minutes. Tempo 30,0 Kilometer pro Stunde.", far)
  }

  @Test
  fun `a distance past the spelled ones under a whole km says its fraction`() {
    val half = run.copy(every = 500, distances = emptyList(), pace = null, locale = Locale.GERMANY)
    val line = half.say(Announcement(count = 1, movingMs = 120_000, splitMs = 120_000, splitMetres = 500.0), bpm = null)
    assertEquals("0,5 km. Time 2 minutes.", line)
    val three = half.say(Announcement(count = 6, movingMs = 720_000, splitMs = 120_000, splitMetres = 500.0), bpm = null)
    assertEquals("3 km. Time 12 minutes.", three)
  }
}
