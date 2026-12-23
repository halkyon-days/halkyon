package one.halky.taygete

import java.text.NumberFormat
import java.util.Locale
import kotlin.math.roundToInt
import kotlin.math.roundToLong
import org.json.JSONObject

/** A distance passed (ADR 0030, D49): the [count]th, the moving time so far, the split's. */
data class Announcement(val count: Int, val movingMs: Long, val splitMs: Long, val splitMetres: Double)

/**
 * Tells when a recording has gone another [every] metres, on the distance the plan's measures
 * keep (paused fixes left out), and the moving time it took, a tick a second; a jump past several
 * says the last of them; from the recording's [start] on.
 */
class Announcer(private val every: Int, start: Long) {
  private var movingMs = 0L
  private var lastTick = start
  private var announced = 0
  private var lastMovingMs = 0L
  private var lastMetres = 0.0

  fun tick(now: Long, paused: Boolean, metres: Double): Announcement? {
    if (!paused) movingMs += now - lastTick
    lastTick = now
    val count = (metres / every).toInt()
    if (count <= announced) return null
    announced = count
    val passed = count * every.toDouble()
    val announcement =
      Announcement(count, movingMs, splitMs = movingMs - lastMovingMs, splitMetres = passed - lastMetres)
    lastMovingMs = movingMs
    lastMetres = passed
    return announcement
  }
}

/**
 * What is said of each [Announcement], in the app's language (D49, `recorderAnnouncementsOf`):
 * the distances spelled out, the counts of [hours], [minutes] and [seconds] a time and a pace are
 * put together from, and the sentences with their placeholders; [pace] on foot, [speed] by bike.
 */
data class AnnounceWords(
  val every: Int,
  val distances: List<String>,
  val hours: List<String>,
  val minutes: List<String>,
  val seconds: List<String>,
  val time: String,
  val pace: String?,
  val speed: String?,
  val heartRate: String,
  val locale: Locale?,
) {
  companion object {
    fun of(json: JSONObject): AnnounceWords {
      fun strings(name: String): List<String> =
        json.optJSONArray(name)?.let { array -> List(array.length()) { array.optString(it) } }.orEmpty()
      return AnnounceWords(
        every = json.optInt("every", 1000),
        distances = strings("distances"),
        hours = strings("hours"),
        minutes = strings("minutes"),
        seconds = strings("seconds"),
        time = json.optString("time"),
        pace = json.optString("pace").takeIf { it.isNotEmpty() },
        speed = json.optString("speed").takeIf { it.isNotEmpty() },
        heartRate = json.optString("heartRate"),
        locale = json.optString("locale").takeIf { it.isNotEmpty() }?.let(Locale::forLanguageTag),
      )
    }
  }

  /** The line said for [announcement], with the heart rate [bpm] where one came lately. */
  fun say(announcement: Announcement, bpm: Int?): String {
    // Past the spelled ones in km, fractions kept: every 500 m's first is 0.5 km.
    val km = announcement.count * every / 1000.0
    val distance =
      distances.getOrNull(announcement.count - 1)
        ?: "${NumberFormat.getNumberInstance(locale ?: Locale.getDefault()).format(km)} km"
    val parts = mutableListOf(distance, time.replace("{time}", spoken(announcement.movingMs)))
    if (announcement.splitMs > 0 && announcement.splitMetres > 0) {
      pace?.let {
        val perKm = (announcement.splitMs * 1000 / announcement.splitMetres).roundToLong()
        parts += it.replace("{pace}", spoken(perKm))
      }
      speed?.let {
        val kmh = announcement.splitMetres / 1000 / (announcement.splitMs / 3_600_000.0)
        val format =
          NumberFormat.getNumberInstance(locale ?: Locale.getDefault()).apply {
            minimumFractionDigits = 1
            maximumFractionDigits = 1
          }
        parts += it.replace("{speed}", format.format(kmh))
      }
    }
    bpm?.let { parts += heartRate.replace("{bpm}", it.toString()) }
    return parts.joinToString(". ", postfix = ".")
  }

  /** [ms] as hours and minutes, or as minutes and seconds within the first hour; nones left out. */
  private fun spoken(ms: Long): String {
    val total = (ms / 1000.0).roundToInt()
    val (h, m, s) = Triple(total / 3600, total / 60 % 60, total % 60)
    val parts =
      if (h > 0) {
        listOfNotNull(hours.getOrNull(h) ?: "$h h", minutes.getOrNull(m)?.takeIf { m > 0 })
      } else {
        listOfNotNull(minutes.getOrNull(m)?.takeIf { m > 0 }, seconds.getOrNull(s)?.takeIf { s > 0 || m == 0 })
      }
    return parts.joinToString(" ")
  }
}
