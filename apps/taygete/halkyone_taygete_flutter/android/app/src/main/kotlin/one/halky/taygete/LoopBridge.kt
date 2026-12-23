package one.halky.taygete

import android.content.Context
import android.util.Log
import com.polar.androidcommunications.api.ble.model.DisInfo
import com.polar.androidcommunications.api.ble.model.gatt.client.ChargeState
import com.polar.androidcommunications.api.ble.model.gatt.client.PowerSourcesState
import com.polar.sdk.api.PolarBleApi
import com.polar.sdk.api.PolarBleApiCallbackProvider
import com.polar.sdk.api.model.FirmwareUpdateStatus
import com.polar.sdk.api.model.PolarDeviceInfo
import com.polar.sdk.api.model.PolarDeviceUuid
import com.polar.sdk.api.model.PolarHealthThermometerData
import com.polar.sdk.api.model.PolarHrData
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZonedDateTime
import java.util.UUID
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

/**
 * The Polar Loop for the app (ADR 0030, D32, D34), through Polar's BLE SDK,
 * over `one.halky.taygete/loop`: Loops nearby (`…/loop/search`), connecting
 * to the one the person chose, its first-time use, its clock, letting it go,
 * and what it tells of itself as it connects (`…/loop/state`). The app
 * decides when; this only speaks to the band.
 */
class LoopBridge(private val context: Context) : MethodChannel.MethodCallHandler {
  private val scope: CoroutineScope = MainScope()
  private val calls = Mutex()
  private var events: EventChannel.EventSink? = null

  // The SDK held on first use, so that an app without a Loop never starts
  // it; shared with a recording (D41), which may hold it on.
  private val made = lazy {
    PolarSdk.listener = callback
    PolarSdk.hold(context, this)
  }
  private val api: PolarBleApi by made

  /** What the band tells, sent on as `{id, event, …}`. */
  val state =
    object : EventChannel.StreamHandler {
      override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        events = sink
      }

      override fun onCancel(arguments: Any?) {
        events = null
      }
    }

  /** Loops nearby while the setup sheet looks, each as `{id, name, rssi}`. */
  val search =
    object : EventChannel.StreamHandler {
      private var looking: Job? = null

      override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        looking?.cancel()
        looking =
          scope.launch {
            try {
              api.searchForDevice("Polar").collect { device ->
                if (LoopSetup.isLoop(device.name)) {
                  sink.success(mapOf("id" to device.deviceId, "name" to device.name, "rssi" to device.rssi))
                }
              }
            } catch (error: SecurityException) {
              sink.error("refused", error.message, null)
            } catch (error: Exception) {
              Log.w("Loop", "The search failed", error)
              sink.error("failed", error.message, null)
            }
          }
      }

      override fun onCancel(arguments: Any?) {
        looking?.cancel()
        looking = null
      }
    }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    if (call.method == "background") {
      // What the background job reads, and where (D37); none to stop it.
      LoopWorker.schedule(context, call.argument<Map<String, Any?>>("config"))
      result.success(null)
      return
    }
    scope.launch {
      try {
        val id = call.argument<String>("id")!!
        // One call to the band at a time, as Polar's sync guideline asks.
        calls.withLock {
          when (call.method) {
            "connect" -> {
              // Connected already where a recording held it on (D41).
              val sdk = api
              val name = PolarSdk.connectedName(id)
              if (name == null) {
                sdk.connectToDevice(id)
              } else {
                send(id, "connected", "name" to name)
                if (PolarSdk.isReady(id)) send(id, "ready")
              }
              result.success(null)
            }
            // A band a recording reads stays connected for it.
            "disconnect" ->
              result.success(if (PolarSdk.isRead(id)) null else api.disconnectFromDevice(id).let { null })
            "isSetUp" -> result.success(api.isFtuDone(id))
            "setUp" -> {
              val config = LoopSetup.configOf(call.argument<Map<String, Any?>>("figures")!!, ZonedDateTime.now())
              api.doFirstTimeUse(id, config)
              api.setLocalTime(id, LocalDateTime.now())
              result.success(null)
            }
            "setClock" -> result.success(api.setLocalTime(id, LocalDateTime.now()).let { null })
            "reset" -> result.success(api.doFactoryReset(id).let { null })
            // The band's own detection of training (ADR 0037, D2).
            "trainingDetection" -> {
              val settings = api.getUserDeviceSettings(id)
              result.success(
                mapOf(
                  "on" to settings.automaticTrainingDetectionMode,
                  "minimumSeconds" to settings.minimumTrainingDurationSeconds,
                  "sensitivity" to settings.automaticTrainingDetectionSensitivity,
                ),
              )
            }
            "setTrainingDetection" -> {
              // Its sensitivity as the band has it: the SDK documents no range.
              val sensitivity =
                api.getUserDeviceSettings(id).automaticTrainingDetectionSensitivity
                  ?: throw IllegalStateException("no sensitivity")
              api.setAutomaticTrainingDetectionSettings(
                id,
                call.argument<Boolean>("on")!!,
                sensitivity,
                call.argument<Int>("minimumSeconds")!!,
              )
              result.success(null)
            }
            "readDays" ->
              result.success(
                LoopDays.read(
                  PolarLoopSource(api, id),
                  from = LocalDate.parse(call.argument<String>("from")!!),
                  today = LocalDate.now(),
                  keptUntil = call.argument<String>("keptUntil")?.let(LocalDate::parse),
                ),
              )
            // The firmware (D10, D40): what the relay asks with, Polar
            // asked directly, and the update, its stages sent as they come.
            "firmwareInfo" ->
              result.success(
                LoopFirmware.infoOf(
                  api.readFile(id, LoopFirmware.DEVICE_FILE) ?: throw IllegalStateException("no device file"),
                  PolarDeviceUuid.fromDeviceId(id),
                ),
              )
            "checkFirmware" -> result.success(LoopFirmware.offeredOf(api.checkFirmwareUpdate(id).first()))
            "updateFirmware" -> {
              val file = call.argument<String>("file")
              val updates = if (file == null) api.updateFirmware(id) else api.updateFirmware(id, "file://$file")
              var last = "none"
              updates.collect { status ->
                last = LoopFirmware.stageOf(status)
                send(id, "firmware", "stage" to last)
                if (status is FirmwareUpdateStatus.FwUpdateFailed) throw IllegalStateException(status.details)
              }
              result.success(last)
            }
            else -> result.notImplemented()
          }
        }
      } catch (error: SecurityException) {
        result.error("refused", error.message, null)
      } catch (error: Exception) {
        // The app says only that the band didn't answer; what failed is here.
        Log.w("Loop", "${call.method} failed", error)
        result.error("failed", error.message, null)
      }
    }
  }

  /** Lets the band go from the SDK as the app closes. */
  fun dispose() {
    scope.cancel()
    events = null
    if (made.isInitialized()) {
      if (PolarSdk.listener === callback) PolarSdk.listener = null
      PolarSdk.release(this)
    }
  }

  private fun send(id: String, event: String, vararg values: Pair<String, Any?>) {
    events?.success(mapOf("id" to id, "event" to event, *values))
  }

  private val callback =
    object : PolarBleApiCallbackProvider {
      override fun blePowerStateChanged(powered: Boolean) {}

      override fun deviceConnecting(polarDeviceInfo: PolarDeviceInfo) =
        send(polarDeviceInfo.deviceId, "connecting")

      override fun deviceConnected(polarDeviceInfo: PolarDeviceInfo) =
        send(polarDeviceInfo.deviceId, "connected", "name" to polarDeviceInfo.name)

      override fun deviceDisconnected(polarDeviceInfo: PolarDeviceInfo) =
        send(polarDeviceInfo.deviceId, "disconnected")

      override fun bleSdkFeatureReady(identifier: String, feature: PolarBleApi.PolarBleSdkFeature) {
        if (feature == PolarSdk.READY_WITH) send(identifier, "ready")
      }

      override fun bleSdkFeaturesReadiness(
        identifier: String,
        ready: List<PolarBleApi.PolarBleSdkFeature>,
        unavailable: List<PolarBleApi.PolarBleSdkFeature>,
      ) {}

      override fun disInformationReceived(identifier: String, uuid: UUID, value: String) {
        if (uuid == FIRMWARE_REVISION) send(identifier, "firmware", "version" to value)
      }

      override fun disInformationReceived(identifier: String, disInfo: DisInfo) {}

      override fun batteryLevelReceived(identifier: String, level: Int) =
        send(identifier, "battery", "level" to level)

      override fun batteryChargingStatusReceived(identifier: String, chargingStatus: ChargeState) =
        send(identifier, "charging", "charging" to (chargingStatus == ChargeState.CHARGING))

      override fun powerSourcesStateReceived(identifier: String, powerSourcesState: PowerSourcesState) {}

      override fun hrNotificationReceived(identifier: String, data: PolarHrData.PolarHrSample) {}

      override fun htsNotificationReceived(identifier: String, data: PolarHealthThermometerData) {}
    }

  companion object {
    /** Device Information's Firmware Revision String (0x2A26). */
    private val FIRMWARE_REVISION: UUID = UUID.fromString("00002a26-0000-1000-8000-00805f9b34fb")
  }
}
