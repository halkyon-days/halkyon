package one.halky.taygete

import java.io.ByteArrayOutputStream
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** The tempo a file names itself (ADR 0030, D47). */
class BpmTagTest {
  private fun synchsafe(size: Int) =
    byteArrayOf((size shr 21 and 0x7f).toByte(), (size shr 14 and 0x7f).toByte(), (size shr 7 and 0x7f).toByte(), (size and 0x7f).toByte())

  private fun plain(size: Int) =
    byteArrayOf((size shr 24).toByte(), (size shr 16).toByte(), (size shr 8).toByte(), size.toByte())

  /** An ID3v2 tag of [version] with a title and then [frames]. */
  private fun id3(version: Int, vararg frames: Pair<String, ByteArray>): ByteArray {
    val body = ByteArrayOutputStream()
    for ((id, content) in listOf("TIT2" to byteArrayOf(0) + "Song".toByteArray()) + frames) {
      body.write(id.toByteArray())
      body.write(if (version == 4) synchsafe(content.size) else plain(content.size))
      body.write(byteArrayOf(0, 0))
      body.write(content)
    }
    val bytes = body.toByteArray()
    return "ID3".toByteArray() + byteArrayOf(version.toByte(), 0, 0) + synchsafe(bytes.size) + bytes + ByteArray(64)
  }

  private fun le(value: Int) =
    byteArrayOf(value.toByte(), (value shr 8).toByte(), (value shr 16).toByte(), (value shr 24).toByte())

  /** A FLAC file's head: its stream info, then a Vorbis comment holding [comments]. */
  private fun flac(vararg comments: String): ByteArray {
    val comment = ByteArrayOutputStream()
    val vendor = "reference libFLAC".toByteArray()
    comment.write(le(vendor.size))
    comment.write(vendor)
    comment.write(le(comments.size))
    for (text in comments) {
      val bytes = text.toByteArray()
      comment.write(le(bytes.size))
      comment.write(bytes)
    }
    val block = comment.toByteArray()
    return "fLaC".toByteArray() +
      byteArrayOf(0, 0, 0, 34) + ByteArray(34) +
      byteArrayOf(0x84.toByte(), (block.size shr 16).toByte(), (block.size shr 8).toByte(), block.size.toByte()) +
      block
  }

  @Test
  fun `an MP3's TBPM is read, in ID3 2·3 and 2·4, in Latin-1 and UTF-16`() {
    assertEquals(128.0, BpmTag.of(id3(3, "TBPM" to byteArrayOf(0) + "128".toByteArray()))!!, 0.0)
    assertEquals(
      172.5,
      BpmTag.of(id3(4, "TBPM" to byteArrayOf(1) + "172.5".toByteArray(Charsets.UTF_16)))!!,
      0.0,
    )
  }

  @Test
  fun `a FLAC's BPM comment is read, whatever its case`() {
    assertEquals(96.0, BpmTag.of(flac("TITLE=Song", "bpm=96"))!!, 0.0)
  }

  @Test
  fun `no tag, a nonsense one, an implausible one and other files are none`() {
    assertNull(BpmTag.of(id3(3)))
    assertNull(BpmTag.of(id3(3, "TBPM" to byteArrayOf(0) + "fast".toByteArray())))
    assertNull(BpmTag.of(id3(3, "TBPM" to byteArrayOf(0) + "0".toByteArray())))
    assertNull(BpmTag.of(flac("TITLE=Song")))
    assertNull(BpmTag.of("OggS and the rest".toByteArray()))
    assertNull(BpmTag.of(ByteArray(0)))
  }

  @Test
  fun `a tag cut short is none, not a crash`() {
    val whole = id3(4, "TBPM" to byteArrayOf(0) + "128".toByteArray())
    for (length in 0..whole.size) BpmTag.of(whole.copyOf(length))
    assertNull(BpmTag.of(whole.copyOf(20)))
    assertEquals(128.0, BpmTag.of(whole)!!, 0.0)
  }
}
