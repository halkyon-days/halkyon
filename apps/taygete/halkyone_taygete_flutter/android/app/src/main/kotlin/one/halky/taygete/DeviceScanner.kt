package one.halky.taygete

import android.annotation.SuppressLint
import android.bluetooth.BluetoothManager
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.os.ParcelUuid
import io.flutter.plugin.common.EventChannel
import java.util.UUID

/**
 * Looks for devices nearby while the app listens (ADR 0030, D27, D28): those
 * advertising [service] that [accepts] lets through, as `{address, name,
 * rssi}`; the error `off` where Bluetooth is, `refused` where scanning isn't
 * allowed (the app asks first).
 */
class DeviceScanner(
  private val context: Context,
  private val service: UUID,
  private val accepts: (ScanResult) -> Boolean = { true },
) : EventChannel.StreamHandler {
  private var callback: ScanCallback? = null

  @SuppressLint("MissingPermission") // Refused scans end in the SecurityException below.
  override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
    val adapter = context.getSystemService(BluetoothManager::class.java)?.adapter
    val scanner = adapter?.takeIf { it.isEnabled }?.bluetoothLeScanner
    if (scanner == null) {
      events.error("off", "Bluetooth is off", null)
      return
    }
    val found =
      object : ScanCallback() {
        override fun onScanResult(callbackType: Int, result: ScanResult) {
          if (!accepts(result)) return
          val name =
            result.scanRecord?.deviceName
              ?: try {
                result.device.name
              } catch (_: SecurityException) {
                null
              }
          events.success(mapOf("address" to result.device.address, "name" to name, "rssi" to result.rssi))
        }

        override fun onScanFailed(errorCode: Int) {
          events.error("failed", "Scan failed: $errorCode", null)
        }
      }
    try {
      scanner.startScan(
        listOf(ScanFilter.Builder().setServiceUuid(ParcelUuid(service)).build()),
        ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(),
        found,
      )
      callback = found
    } catch (_: SecurityException) {
      events.error("refused", "Scanning not allowed", null)
    }
  }

  @SuppressLint("MissingPermission")
  override fun onCancel(arguments: Any?) {
    val found = callback ?: return
    callback = null
    try {
      context.getSystemService(BluetoothManager::class.java)?.adapter?.bluetoothLeScanner?.stopScan(found)
    } catch (_: SecurityException) {
      // Taken away while it looked: it stopped with it.
    }
  }
}

/**
 * Whether [result] may be a rower (D28): its Fitness Machine service data
 * says "rower" (FTMS 3.1.1: flags, then the type's 16 bits); one without the
 * data can't tell, and is listed too.
 */
fun mayBeRower(result: ScanResult): Boolean {
  val data = result.scanRecord?.getServiceData(ParcelUuid(RowerData.SERVICE)) ?: return true
  if (data.size < 3) return true
  val type = (data[1].toInt() and 0xFF) or ((data[2].toInt() and 0xFF) shl 8)
  return type and RowerData.ROWER_TYPE != 0
}
