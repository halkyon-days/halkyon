package one.halky.taygete

import android.annotation.SuppressLint
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.content.Context
import android.os.Build
import android.os.Handler
import java.util.UUID

/**
 * A device during a recording (ADR 0030, D26 to D28), the heart-rate strap
 * or the rower: connected by its address without bonding, [characteristic]
 * of [service] notified, and asked for again by itself whenever it goes,
 * until [close]. Each state and each value reaches [onState] and [onValue]
 * on [handler]'s thread, the one the recorder writes its file on.
 */
@SuppressLint("MissingPermission") // The recorder opens it only where connecting is allowed.
class NotifyLink(
  private val context: Context,
  private val address: String,
  private val service: UUID,
  private val characteristic: UUID,
  private val handler: Handler,
  private val onState: (String) -> Unit,
  private val onValue: (ByteArray) -> Unit,
) : BluetoothGattCallback() {
  private var gatt: BluetoothGatt? = null
  private var closed = false
  private var connected = false

  /** Asks for the device: at once first, then in the background after each loss. */
  fun open() {
    val device = adapterDevice() ?: return onState("lost")
    onState("connecting")
    // A direct attempt finds a device in reach within seconds; one that
    // fails (out of reach, off, or held by another app) falls back on the
    // background one.
    gatt = device.connectGatt(context, false, this, BluetoothDevice.TRANSPORT_LE)
  }

  /** Lets the device go. */
  fun close() {
    handler.post {
      closed = true
      gatt?.disconnect()
      gatt?.close()
      gatt = null
    }
  }

  private fun adapterDevice(): BluetoothDevice? =
    try {
      context.getSystemService(BluetoothManager::class.java)?.adapter?.getRemoteDevice(address)
    } catch (_: IllegalArgumentException) {
      null
    }

  override fun onConnectionStateChange(gatt: BluetoothGatt, status: Int, newState: Int) {
    handler.post {
      if (closed) return@post
      when (newState) {
        BluetoothProfile.STATE_CONNECTED -> gatt.discoverServices()
        BluetoothProfile.STATE_DISCONNECTED -> {
          if (connected) onState("lost")
          connected = false
          gatt.close()
          // In the background, for as long as the recording runs: Android
          // connects once the device is in reach again.
          this.gatt = adapterDevice()?.connectGatt(context, true, this, BluetoothDevice.TRANSPORT_LE)
        }
      }
    }
  }

  override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
    handler.post {
      if (closed) return@post
      val measurement =
        gatt.getService(service)?.getCharacteristic(characteristic) ?: return@post gatt.disconnect()
      gatt.setCharacteristicNotification(measurement, true)
      val config = measurement.getDescriptor(HeartRateMeasurement.CONFIG) ?: return@post gatt.disconnect()
      val enable = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        gatt.writeDescriptor(config, enable)
      } else {
        @Suppress("DEPRECATION")
        config.value = enable
        @Suppress("DEPRECATION")
        gatt.writeDescriptor(config)
      }
    }
  }

  override fun onDescriptorWrite(gatt: BluetoothGatt, descriptor: BluetoothGattDescriptor, status: Int) {
    handler.post {
      if (closed || status != BluetoothGatt.GATT_SUCCESS) return@post
      connected = true
      onState("connected")
    }
  }

  // Android 13 on.
  override fun onCharacteristicChanged(
    gatt: BluetoothGatt,
    characteristic: BluetoothGattCharacteristic,
    value: ByteArray,
  ) {
    measured(characteristic, value)
  }

  // Before Android 13.
  @Deprecated("Android 13 hands the value itself")
  override fun onCharacteristicChanged(gatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) return
    @Suppress("DEPRECATION")
    measured(characteristic, characteristic.value ?: return)
  }

  private fun measured(characteristic: BluetoothGattCharacteristic, value: ByteArray) {
    if (characteristic.uuid != this.characteristic) return
    val copy = value.copyOf()
    handler.post { if (!closed) onValue(copy) }
  }
}
