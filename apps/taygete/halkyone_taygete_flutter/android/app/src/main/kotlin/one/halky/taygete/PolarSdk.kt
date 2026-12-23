package one.halky.taygete

import android.content.Context
import com.polar.androidcommunications.api.ble.model.DisInfo
import com.polar.androidcommunications.api.ble.model.gatt.client.ChargeState
import com.polar.androidcommunications.api.ble.model.gatt.client.PowerSourcesState
import com.polar.sdk.api.PolarBleApi
import com.polar.sdk.api.PolarBleApiCallbackProvider
import com.polar.sdk.api.PolarBleApiDefaultImpl
import com.polar.sdk.api.model.PolarDeviceInfo
import com.polar.sdk.api.model.PolarHealthThermometerData
import com.polar.sdk.api.model.PolarHrData
import java.util.UUID

/**
 * Polar's SDK, one for the process (ADR 0030, D41): held by the open app's
 * [LoopBridge] and by a recording reading the Loop's heart rate, made on the
 * first hold and shut down as the last lets go, so that the band stays
 * connected while a recording runs with the app gone. What the band tells
 * goes to [listener], the open app's bridge.
 */
object PolarSdk {
  private var api: PolarBleApi? = null
  private val holders = mutableSetOf<Any>()

  // What the SDK told of each band, for a bridge holding it after a
  // recording did: its name while connected, and whether it is ready.
  private val connected = mutableMapOf<String, String>()
  private val ready = mutableSetOf<String>()
  private val reading = mutableSetOf<String>()

  /** Hears what the band tells; null while no app listens. */
  @Volatile var listener: PolarBleApiCallbackProvider? = null

  /** Whether anyone holds the SDK, so that the background job leaves the band alone. */
  val held: Boolean
    @Synchronized get() = holders.isNotEmpty()

  /** The SDK, held by [holder] until it lets go. */
  @Synchronized
  fun hold(context: Context, holder: Any): PolarBleApi {
    holders += holder
    return api ?: made(context).also { api = it }
  }

  /** The band's name while it is connected; null while it isn't. */
  @Synchronized fun connectedName(id: String): String? = connected[id]

  @Synchronized fun isReady(id: String): Boolean = id in ready

  /** Whether a recording reads the band [id], which the app then leaves connected. */
  @Synchronized fun isRead(id: String): Boolean = id in reading

  @Synchronized
  fun reads(id: String, now: Boolean) {
    if (now) reading += id else reading -= id
  }

  /** [holder] lets go; the last one shuts the SDK down. */
  @Synchronized
  fun release(holder: Any) {
    if (holders.remove(holder) && holders.isEmpty()) {
      api?.shutDown()
      api = null
      connected.clear()
      ready.clear()
    }
  }

  /** The feature a band is ready with: the clock and the first-time use go through its files. */
  val READY_WITH = PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_DEVICE_TIME_SETUP

  // Its telemetry stays off: FEATURE_TELEMETRY is never asked for.
  private fun made(context: Context): PolarBleApi =
    PolarBleApiDefaultImpl.defaultImplementation(
      context.applicationContext,
      setOf(
        PolarBleApi.PolarBleSdkFeature.FEATURE_HR,
        PolarBleApi.PolarBleSdkFeature.FEATURE_DEVICE_INFO,
        PolarBleApi.PolarBleSdkFeature.FEATURE_BATTERY_INFO,
        PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_DEVICE_TIME_SETUP,
        PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_FILE_TRANSFER,
        PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_DEVICE_CONTROL,
        PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_ACTIVITY_DATA,
        PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_SLEEP_DATA,
        PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_TEMPERATURE_DATA,
        PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_TRAINING_DATA,
        PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_FIRMWARE_UPDATE,
      ),
    ).apply {
      setAutomaticReconnection(true)
      setApiCallback(forwarded)
    }

  private val forwarded =
    object : PolarBleApiCallbackProvider {
      override fun blePowerStateChanged(powered: Boolean) {
        listener?.blePowerStateChanged(powered)
      }

      override fun deviceConnected(polarDeviceInfo: PolarDeviceInfo) {
        synchronized(this@PolarSdk) { connected[polarDeviceInfo.deviceId] = polarDeviceInfo.name }
        listener?.deviceConnected(polarDeviceInfo)
      }

      override fun deviceConnecting(polarDeviceInfo: PolarDeviceInfo) {
        listener?.deviceConnecting(polarDeviceInfo)
      }

      override fun deviceDisconnected(polarDeviceInfo: PolarDeviceInfo) {
        synchronized(this@PolarSdk) {
          connected -= polarDeviceInfo.deviceId
          ready -= polarDeviceInfo.deviceId
        }
        listener?.deviceDisconnected(polarDeviceInfo)
      }

      override fun bleSdkFeatureReady(identifier: String, feature: PolarBleApi.PolarBleSdkFeature) {
        if (feature == READY_WITH) synchronized(this@PolarSdk) { ready += identifier }
        listener?.bleSdkFeatureReady(identifier, feature)
      }

      override fun bleSdkFeaturesReadiness(
        identifier: String,
        ready: List<PolarBleApi.PolarBleSdkFeature>,
        unavailable: List<PolarBleApi.PolarBleSdkFeature>,
      ) {
        listener?.bleSdkFeaturesReadiness(identifier, ready, unavailable)
      }

      override fun disInformationReceived(identifier: String, uuid: UUID, value: String) {
        listener?.disInformationReceived(identifier, uuid, value)
      }

      override fun disInformationReceived(identifier: String, disInfo: DisInfo) {
        listener?.disInformationReceived(identifier, disInfo)
      }

      override fun batteryLevelReceived(identifier: String, level: Int) {
        listener?.batteryLevelReceived(identifier, level)
      }

      override fun batteryChargingStatusReceived(identifier: String, chargingStatus: ChargeState) {
        listener?.batteryChargingStatusReceived(identifier, chargingStatus)
      }

      override fun powerSourcesStateReceived(identifier: String, powerSourcesState: PowerSourcesState) {
        listener?.powerSourcesStateReceived(identifier, powerSourcesState)
      }

      override fun hrNotificationReceived(identifier: String, data: PolarHrData.PolarHrSample) {
        listener?.hrNotificationReceived(identifier, data)
      }

      override fun htsNotificationReceived(identifier: String, data: PolarHealthThermometerData) {
        listener?.htsNotificationReceived(identifier, data)
      }
    }
}
