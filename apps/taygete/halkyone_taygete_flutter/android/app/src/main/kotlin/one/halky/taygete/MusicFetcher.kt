package one.halky.taygete

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/**
 * Downloads the tracks the app listed (ADR 0030, D52), for the music job: each from Jellyfin
 * into the person's music folder, through a part file renamed once whole, its tempo worked out
 * where asked, and a line of JSON each appended to the folder's [FILE] (`id`, `copy`, `bytes`,
 * `tempo`, `analysed`), which the app takes in. A track whose copy a line names already is
 * skipped, as the app may not have taken it in yet. A new copy replaces the file kept only once
 * it is whole. Never logs a track's name.
 */
class MusicFetcher(
  private val token: (String) -> String?,
  private val tempo: (File) -> Double?,
  private val stopped: () -> Boolean = { false },
  private val fetched: () -> Unit = {},
) {
  /** What the app wants: the person, their music folder, the server and what to fetch from it. */
  class Job(
    val person: String,
    val folder: File,
    val address: String,
    /** Jellyfin's `Authorization` header as the app makes it, without the token. */
    val client: String,
    val tracks: List<Track>,
  )

  /**
   * A track to fetch: its ID, the copy wanted (`original` or `smaller`, D52, handed back in its
   * line), the path and query under the server's address, and whether its tempo is wanted.
   */
  class Track(val id: String, val path: String, val analyse: Boolean = true, val copy: String = "original")

  enum class Outcome {
    /** Everything fetched, or skipped for its own error. */
    DONE,

    /** Jellyfin refused the token: nothing more until the app signs in again. */
    REFUSED,

    /** The server out of reach: tried again later. */
    UNREACHABLE,

    /** Stopped by WorkManager, its constraints gone. */
    STOPPED,
  }

  fun fetch(job: Job): Outcome {
    val token = token(job.person) ?: return Outcome.REFUSED
    val lines = File(job.folder, FILE)
    val done = fetchedIds(lines)
    for (track in job.tracks) {
      if (stopped()) return Outcome.STOPPED
      if ("${track.id}/${track.copy}" in done || !ID.matches(track.id) || !track.path.startsWith("/Audio/")) {
        continue
      }
      val file = File(job.folder, track.id)
      val part = File(job.folder, "${track.id}.part")
      val connection = URL(job.address.trimEnd('/') + track.path).openConnection() as HttpURLConnection
      try {
        connection.connectTimeout = TIMEOUT_MS
        connection.readTimeout = TIMEOUT_MS
        connection.setRequestProperty("Authorization", "${job.client}, Token=\"$token\"")
        val status = connection.responseCode
        if (status == 401 || status == 403) return Outcome.REFUSED
        if (status >= 300) continue
        job.folder.mkdirs()
        connection.inputStream.use { input -> FileOutputStream(part).use { input.copyTo(it) } }
        if (stopped()) {
          part.delete()
          return Outcome.STOPPED
        }
        if (!part.renameTo(file)) continue
      } catch (error: IOException) {
        part.delete()
        return Outcome.UNREACHABLE
      } finally {
        connection.disconnect()
      }
      val beats = if (track.analyse) tempo(file) else null
      val line =
        mutableMapOf<String, Any?>("id" to track.id, "copy" to track.copy, "bytes" to file.length())
          .apply { if (track.analyse) putAll(mapOf("tempo" to beats, "analysed" to true)) }
      FileOutputStream(lines, true).use { out ->
        out.write((JsonText.of(line) + "\n").toByteArray())
        out.fd.sync()
      }
      done += "${track.id}/${track.copy}"
      fetched()
    }
    return Outcome.DONE
  }

  companion object {
    /** The lines of what was fetched, in the person's music folder. */
    const val FILE = "fetched.txt"

    private const val TIMEOUT_MS = 30_000
    private val ID = Regex("[A-Za-z0-9-]+")
    private val LINE = Regex("^\\{\"id\":\"([A-Za-z0-9-]+)\",\"copy\":\"(\\w+)\"")

    /** What the lines name, as `<id>/<copy>`. */
    private fun fetchedIds(lines: File): MutableSet<String> =
      if (!lines.exists()) mutableSetOf()
      else
        lines
          .readLines()
          .mapNotNull { LINE.find(it)?.groupValues?.let { (_, id, copy) -> "$id/$copy" } }
          .toMutableSet()
  }
}
