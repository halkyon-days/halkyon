package one.halky.taygete

import java.io.File
import java.nio.file.Files
import javax.crypto.KeyGenerator
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

// The person's Jellyfin token in one store of Taygete's (ADR 0030, D52): a
// file per person, sealed with AES-GCM under a key the Keystore holds (a
// software key here), unreadable without it, bound to its person.
class JellyfinTokensTest {
  private val folder: File = Files.createTempDirectory("tokens").toFile()
  private val key = KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()
  private val tokens = JellyfinTokens(folder, { key }, warn = {})

  @After fun tearDown() = folder.deleteRecursively().let {}

  @Test
  fun `a token kept is read back, and its file never holds it in the clear`() {
    tokens.keep("person-1", "secret-token")

    assertEquals("secret-token", tokens.read("person-1"))
    val bytes = File(folder, "person-1").readBytes()
    assertFalse(String(bytes, Charsets.ISO_8859_1).contains("secret-token"))
  }

  @Test
  fun `none kept is null, and null forgets it`() {
    assertNull(tokens.read("person-1"))
    tokens.keep("person-1", "secret-token")
    tokens.keep("person-1", null)

    assertNull(tokens.read("person-1"))
    assertFalse(File(folder, "person-1").exists())
  }

  @Test
  fun `another key reads nothing, and the file it can't open is deleted`() {
    tokens.keep("person-1", "secret-token")
    val other = KeyGenerator.getInstance("AES").apply { init(256) }.generateKey()

    assertNull(JellyfinTokens(folder, { other }, warn = {}).read("person-1"))
    assertFalse(File(folder, "person-1").exists())
  }

  @Test
  fun `one person's file moved to another's name is not theirs`() {
    tokens.keep("person-1", "secret-token")
    File(folder, "person-1").renameTo(File(folder, "person-2"))

    assertNull(tokens.read("person-2"))
  }

  @Test
  fun `the others' tokens are forgotten, the person's kept`() {
    tokens.keep("person-1", "one")
    tokens.keep("person-2", "two")
    tokens.forgetOthers("person-1")

    assertEquals("one", tokens.read("person-1"))
    assertNull(tokens.read("person-2"))
    assertEquals(listOf("person-1"), folder.list()!!.toList())
  }

  @Test
  fun `an ID that could name another file is refused`() {
    assertTrue(runCatching { tokens.keep("../escape", "x") }.isFailure)
    assertTrue(runCatching { tokens.read("a/b") }.isFailure)
  }
}
