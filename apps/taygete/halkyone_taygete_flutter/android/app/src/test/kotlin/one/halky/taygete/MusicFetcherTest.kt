package one.halky.taygete

import java.io.File
import java.net.InetAddress
import java.net.ServerSocket
import java.net.Socket
import java.nio.file.Files
import kotlin.concurrent.thread
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

// The music job's downloads (ADR 0030, D52), from a Jellyfin of the test's
// own: each track the app listed into the folder, a line each, its tempo
// where asked; refused, unreachable and stopped as WorkManager needs them.
class MusicFetcherTest {
  private val folder: File = Files.createTempDirectory("music").toFile()
  private val asked = mutableListOf<String>()
  private val authorizations = mutableListOf<String>()
  private val broken = mutableSetOf<String>()
  private var valid = "token-1"
  // Android's stubs have no HTTP server: one request a connection, enough for HttpURLConnection.
  private val server = ServerSocket(0, 0, InetAddress.getByName("127.0.0.1"))
  private val serving =
    thread(isDaemon = true) {
      while (!server.isClosed) {
        val socket = runCatching { server.accept() }.getOrNull() ?: break
        socket.use { answer(it) }
      }
    }

  private fun answer(socket: Socket) {
    val reader = socket.getInputStream().bufferedReader()
    val target = reader.readLine()?.split(' ')?.getOrNull(1) ?: return
    var authorization = ""
    while (true) {
      val header = reader.readLine() ?: break
      if (header.isEmpty()) break
      if (header.startsWith("Authorization:", ignoreCase = true)) authorization = header.substringAfter(':').trim()
    }
    authorizations += authorization
    asked += target
    val id = target.substringBefore('?').split('/')[3]
    val (status, body) =
      when {
        !authorization.endsWith("Token=\"$valid\"") -> 401 to ""
        id in broken -> 500 to ""
        else -> 200 to "audio of $id"
      }
    val bytes = body.toByteArray()
    val out = socket.getOutputStream()
    out.write("HTTP/1.1 $status X\r\nContent-Length: ${bytes.size}\r\nConnection: close\r\n\r\n".toByteArray())
    out.write(bytes)
    out.flush()
  }

  private val address = "http://127.0.0.1:${server.localPort}/jellyfin"
  private val fetchedCount = intArrayOf(0)

  @After
  fun tearDown() {
    server.close()
    folder.deleteRecursively()
  }

  private fun fetcher(token: String? = "token-1", stopAfter: Int = Int.MAX_VALUE) =
    MusicFetcher(
      token = { if (it == "ada") token else null },
      tempo = { file -> if (file.name == "t1") 128.0 else null },
      stopped = { fetchedCount[0] >= stopAfter },
      fetched = { fetchedCount[0]++ },
    )

  private fun job(vararg ids: String, analyse: Boolean = true) =
    MusicFetcher.Job(
      person = "ada",
      folder = folder,
      address = address,
      client = "MediaBrowser Client=\"Taygete\", DeviceId=\"d1\"",
      tracks = ids.map { MusicFetcher.Track(it, "/Audio/$it/stream?static=true", analyse) },
    )

  private fun lines() = File(folder, MusicFetcher.FILE).readLines()

  @Test
  fun `each track listed is fetched into the folder, a line each with its tempo`() {
    assertEquals(MusicFetcher.Outcome.DONE, fetcher().fetch(job("t1", "t2")))

    assertEquals("audio of t1", File(folder, "t1").readText())
    assertEquals(
      listOf(
        """{"id":"t1","copy":"original","bytes":11,"tempo":128.0,"analysed":true}""",
        """{"id":"t2","copy":"original","bytes":11,"tempo":null,"analysed":true}""",
      ),
      lines(),
    )
    assertEquals(listOf("/jellyfin/Audio/t1/stream?static=true", "/jellyfin/Audio/t2/stream?static=true"), asked)
    assertEquals("MediaBrowser Client=\"Taygete\", DeviceId=\"d1\", Token=\"token-1\"", authorizations[0])
    assertEquals(2, fetchedCount[0])
  }

  @Test
  fun `what a line names already is not fetched again`() {
    fetcher().fetch(job("t1"))
    fetcher().fetch(job("t1", "t2"))

    assertEquals(2, asked.size)
    assertEquals(2, lines().size)
  }

  @Test
  fun `a track whose tempo is known is fetched without working it out`() {
    fetcher().fetch(job("t1", analyse = false))

    assertEquals(listOf("""{"id":"t1","copy":"original","bytes":11}"""), lines())
  }

  @Test
  fun `a smaller copy replaces the file kept once whole, though a line names the original`() {
    fetcher().fetch(job("t1"))
    val smaller =
      MusicFetcher.Job(
        person = "ada",
        folder = folder,
        address = address,
        client = "MediaBrowser",
        tracks = listOf(MusicFetcher.Track("t1", "/Audio/t1/stream.webm?audioCodec=opus", false, "smaller")),
      )
    fetcher().fetch(smaller)
    fetcher().fetch(smaller)

    assertEquals("/jellyfin/Audio/t1/stream.webm?audioCodec=opus", asked.last())
    assertEquals(2, asked.size)
    assertEquals("""{"id":"t1","copy":"smaller","bytes":11}""", lines().last())
    assertTrue(File(folder, "t1").exists())
  }

  @Test
  fun `a track the server fails is skipped, the others fetched, no part file left`() {
    broken += "t1"
    assertEquals(MusicFetcher.Outcome.DONE, fetcher().fetch(job("t1", "t2")))

    assertFalse(File(folder, "t1").exists())
    assertTrue(File(folder, "t2").exists())
    assertTrue(folder.list()!!.none { it.endsWith(".part") })
  }

  @Test
  fun `a token refused, or none, stops everything`() {
    valid = "another"
    assertEquals(MusicFetcher.Outcome.REFUSED, fetcher().fetch(job("t1", "t2")))
    assertEquals(1, asked.size)
    assertEquals(MusicFetcher.Outcome.REFUSED, fetcher(token = null).fetch(job("t1")))
    assertEquals(1, asked.size)
  }

  @Test
  fun `a server out of reach is tried again later`() {
    server.close()
    serving.join()
    assertEquals(MusicFetcher.Outcome.UNREACHABLE, fetcher().fetch(job("t1")))
    assertFalse(File(folder, "t1").exists())
  }

  @Test
  fun `stopped, it leaves the rest for the next run`() {
    assertEquals(MusicFetcher.Outcome.STOPPED, fetcher(stopAfter = 1).fetch(job("t1", "t2")))
    assertEquals(1, lines().size)
  }

  @Test
  fun `an ID or a path that could reach elsewhere is never fetched`() {
    val job =
      MusicFetcher.Job(
        person = "ada",
        folder = folder,
        address = address,
        client = "MediaBrowser",
        tracks = listOf(MusicFetcher.Track("../escape", "/Audio/x/stream"), MusicFetcher.Track("t1", "/Users/x")),
      )
    fetcher().fetch(job)

    assertTrue(asked.isEmpty())
  }
}
