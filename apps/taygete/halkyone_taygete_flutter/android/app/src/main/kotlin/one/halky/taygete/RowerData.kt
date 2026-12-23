package one.halky.taygete

import java.util.UUID

/**
 * A rower's Rower Data (Bluetooth SIG's Fitness Machine Service 1.0, 4.8,
 * characteristic 0x2AD1), as it notifies it (ADR 0030, D8, D28): what Taygete
 * keeps of a frame, each null where the frame doesn't carry it. A machine may
 * split one reading over several frames (More Data), each with its own
 * fields; the averages, the resistance, the metabolic equivalent and the
 * remaining time are left aside.
 */
data class RowerData(
  /** Strokes a minute, in halves. */
  val strokeRate: Double?,
  /** Strokes since the console started counting. */
  val strokes: Int?,
  /** Metres since the console started counting. */
  val metres: Int?,
  /** Seconds 500 m take at this moment. */
  val paceSeconds: Int?,
  val watts: Int?,
  /** Kilocalories since the console started counting. */
  val kcal: Int?,
  /** The console's own heart rate; null for its 0, no receiver or no belt. */
  val bpm: Int?,
  val elapsedSeconds: Int?,
) {
  companion object {
    val SERVICE: UUID = UUID.fromString("00001826-0000-1000-8000-00805f9b34fb")
    val CHARACTERISTIC: UUID = UUID.fromString("00002ad1-0000-1000-8000-00805f9b34fb")

    /** The Fitness Machine Type's rower bit in the service's advertised data (FTMS 3.1.1). */
    const val ROWER_TYPE = 0x10

    private const val MORE_DATA = 1 shl 0
    private const val AVERAGE_STROKE_RATE = 1 shl 1
    private const val TOTAL_DISTANCE = 1 shl 2
    private const val INSTANT_PACE = 1 shl 3
    private const val AVERAGE_PACE = 1 shl 4
    private const val INSTANT_POWER = 1 shl 5
    private const val AVERAGE_POWER = 1 shl 6
    private const val RESISTANCE = 1 shl 7
    private const val ENERGY = 1 shl 8
    private const val HEART_RATE = 1 shl 9
    private const val METABOLIC = 1 shl 10
    private const val ELAPSED = 1 shl 11

    /** [value] read; null where it is cut short. */
    fun of(value: ByteArray): RowerData? {
      val reader = Reader(value)
      val flags = reader.uint16() ?: return null
      fun has(flag: Int) = flags and flag != 0
      // Stroke rate and count are there where More Data is clear (4.8.1.2).
      val strokeRate = if (!has(MORE_DATA)) (reader.uint8() ?: return null) / 2.0 else null
      val strokes = if (!has(MORE_DATA)) reader.uint16() ?: return null else null
      if (has(AVERAGE_STROKE_RATE)) reader.skip(1) ?: return null
      val metres = if (has(TOTAL_DISTANCE)) reader.uint24() ?: return null else null
      val pace = if (has(INSTANT_PACE)) reader.uint16() ?: return null else null
      if (has(AVERAGE_PACE)) reader.skip(2) ?: return null
      val watts = if (has(INSTANT_POWER)) reader.sint16() ?: return null else null
      if (has(AVERAGE_POWER)) reader.skip(2) ?: return null
      if (has(RESISTANCE)) reader.skip(2) ?: return null
      // Total energy, then the energy per hour and per minute.
      val kcal = if (has(ENERGY)) (reader.uint16() ?: return null).also { reader.skip(3) ?: return null } else null
      val bpm = if (has(HEART_RATE)) reader.uint8() ?: return null else null
      if (has(METABOLIC)) reader.skip(1) ?: return null
      val elapsed = if (has(ELAPSED)) reader.uint16() ?: return null else null
      return RowerData(
        strokeRate = strokeRate,
        strokes = strokes,
        metres = metres,
        paceSeconds = pace,
        watts = watts,
        // 0xFFFF: not available.
        kcal = kcal?.takeIf { it != 0xFFFF },
        bpm = bpm?.takeIf { it > 0 },
        elapsedSeconds = elapsed,
      )
    }
  }

  /** Reads little-endian fields off [bytes], null once they run out. */
  private class Reader(private val bytes: ByteArray) {
    private var at = 0

    private fun byte(i: Int) = bytes[at + i].toInt() and 0xFF

    private inline fun <T> take(size: Int, read: () -> T): T? {
      if (at + size > bytes.size) return null
      return read().also { at += size }
    }

    fun skip(size: Int): Unit? = take(size) {}

    fun uint8(): Int? = take(1) { byte(0) }

    fun uint16(): Int? = take(2) { byte(0) or (byte(1) shl 8) }

    fun sint16(): Int? = take(2) { (byte(0) or (byte(1) shl 8)).toShort().toInt() }

    fun uint24(): Int? = take(3) { byte(0) or (byte(1) shl 8) or (byte(2) shl 16) }
  }
}
