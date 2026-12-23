package one.halky.taygete

import java.util.UUID

/**
 * The Heart Rate Service's measurement (Bluetooth SIG's Heart Rate Service
 * 1.0, characteristic 0x2A37), as a strap notifies it (ADR 0030, D26).
 */
object HeartRateMeasurement {
  val SERVICE: UUID = UUID.fromString("0000180d-0000-1000-8000-00805f9b34fb")
  val CHARACTERISTIC: UUID = UUID.fromString("00002a37-0000-1000-8000-00805f9b34fb")

  /** The Client Characteristic Configuration descriptor, written to have it notify. */
  val CONFIG: UUID = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")

  private const val UINT16 = 0x01
  private const val CONTACT_DETECTED = 0x02
  private const val CONTACT_SUPPORTED = 0x04

  /**
   * The rate in beats a minute [value] holds; null where the strap says it
   * isn't on the skin, the rate is 0, or the frame is cut short. The energy
   * expended and the R-R intervals after it are left aside (D27).
   */
  fun bpmOf(value: ByteArray): Int? {
    if (value.isEmpty()) return null
    val flags = value[0].toInt() and 0xFF
    if (flags and CONTACT_SUPPORTED != 0 && flags and CONTACT_DETECTED == 0) return null
    val bpm =
      if (flags and UINT16 != 0) {
        if (value.size < 3) return null
        (value[1].toInt() and 0xFF) or ((value[2].toInt() and 0xFF) shl 8)
      } else {
        if (value.size < 2) return null
        value[1].toInt() and 0xFF
      }
    return bpm.takeIf { it > 0 }
  }
}
