package one.halky.taygete

/**
 * The tempo a track's file names itself (ADR 0030, D47), taken before Taygete's own analysis: an
 * ID3v2 `TBPM` frame (MP3s, versions 2.3 and 2.4) or a `BPM` Vorbis comment (FLAC). Other
 * containers (MP4's `tmpo`, Ogg) are analysed. A tag outside 40 to 250 beats per minute is
 * taken for a wrong one.
 */
object BpmTag {
  /** The tempo in [head], the file's first bytes; null where it names none. */
  fun of(head: ByteArray): Double? =
    when {
      head.startsWith("ID3") -> id3(head)
      head.startsWith("fLaC") -> flac(head)
      else -> null
    }?.takeIf { it in 40.0..250.0 }

  private fun ByteArray.startsWith(magic: String) =
    size >= magic.length && magic.indices.all { this[it] == magic[it].code.toByte() }

  private fun ByteArray.u8(at: Int) = this[at].toInt() and 0xff

  private fun synchsafe(bytes: ByteArray, at: Int) =
    (bytes.u8(at) shl 21) or (bytes.u8(at + 1) shl 14) or (bytes.u8(at + 2) shl 7) or bytes.u8(at + 3)

  private fun bigEndian(bytes: ByteArray, at: Int) =
    (bytes.u8(at) shl 24) or (bytes.u8(at + 1) shl 16) or (bytes.u8(at + 2) shl 8) or bytes.u8(at + 3)

  private fun littleEndian(bytes: ByteArray, at: Int) =
    bytes.u8(at) or (bytes.u8(at + 1) shl 8) or (bytes.u8(at + 2) shl 16) or (bytes.u8(at + 3) shl 24)

  private fun number(text: String) = text.trim().replace(',', '.').toDoubleOrNull()

  private fun id3(head: ByteArray): Double? {
    if (head.size < 10) return null
    val version = head.u8(3)
    if (version != 3 && version != 4) return null
    // An extended header or unsynchronisation: rare, and not read.
    if (head.u8(5) and 0xc0 != 0) return null
    val end = minOf(head.size, 10 + synchsafe(head, 6))
    var at = 10
    while (at + 10 <= end) {
      val id = String(head, at, 4, Charsets.ISO_8859_1)
      if (id[0] == '\u0000') return null
      val size = if (version == 4) synchsafe(head, at + 4) else bigEndian(head, at + 4)
      if (size <= 0 || at + 10 + size > end) return null
      if (id == "TBPM") {
        val text = head.copyOfRange(at + 11, at + 10 + size)
        val charset =
          when (head.u8(at + 10)) {
            1 -> Charsets.UTF_16
            2 -> Charsets.UTF_16BE
            3 -> Charsets.UTF_8
            else -> Charsets.ISO_8859_1
          }
        return number(String(text, charset).trimEnd('\u0000'))
      }
      at += 10 + size
    }
    return null
  }

  private fun flac(head: ByteArray): Double? {
    var at = 4
    while (at + 4 <= head.size) {
      val last = head.u8(at) and 0x80 != 0
      val type = head.u8(at) and 0x7f
      val length = (head.u8(at + 1) shl 16) or (head.u8(at + 2) shl 8) or head.u8(at + 3)
      val start = at + 4
      if (start + length > head.size) return null
      if (type == 4) return vorbisComment(head, start, start + length)
      if (last) return null
      at = start + length
    }
    return null
  }

  private fun vorbisComment(head: ByteArray, from: Int, to: Int): Double? {
    var at = from
    if (at + 4 > to) return null
    at += 4 + littleEndian(head, at)
    if (at + 4 > to) return null
    val count = littleEndian(head, at)
    at += 4
    repeat(count) {
      if (at + 4 > to) return null
      val length = littleEndian(head, at)
      at += 4
      if (length < 0 || at + length > to) return null
      val comment = String(head, at, length, Charsets.UTF_8)
      at += length
      val equals = comment.indexOf('=')
      if (equals > 0 && comment.substring(0, equals).equals("BPM", ignoreCase = true)) {
        return number(comment.substring(equals + 1))
      }
    }
    return null
  }
}
