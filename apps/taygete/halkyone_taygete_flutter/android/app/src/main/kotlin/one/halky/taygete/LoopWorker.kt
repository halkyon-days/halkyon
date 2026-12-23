package one.halky.taygete

import android.content.Context
import android.util.Log
import androidx.work.Constraints
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.polar.androidcommunications.api.ble.model.DisInfo
import com.polar.androidcommunications.api.ble.model.gatt.client.ChargeState
import com.polar.androidcommunications.api.ble.model.gatt.client.PowerSourcesState
import com.polar.sdk.api.PolarBleApi
import com.polar.sdk.api.PolarBleApiCallbackProvider
import com.polar.sdk.api.PolarBleApiDefaultImpl
import com.polar.sdk.api.model.PolarDeviceInfo
import com.polar.sdk.api.model.PolarHealthThermometerData
import com.polar.sdk.api.model.PolarHrData
import java.io.File
import java.io.FileOutputStream
import java.time.LocalDate
import java.util.UUID
import java.util.concurrent.TimeUnit
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.withTimeout
import org.json.JSONObject

/**
 * Reads the person's Loop every few hours while Taygete is closed (ADR 0030,
 * D37, D38): connects, reads the days since those the app kept into the
 * person's `loop_days.txt` (a line of JSON each, as [LoopDays] makes them),
 * deletes on the band what the app said it kept, and lets go. The app seals
 * the lines as it opens; this never seals, as only the app holds the key.
 * It leaves the band alone while the open app or a recording holds it.
 */
class LoopWorker(context: Context, parameters: WorkerParameters) : CoroutineWorker(context, parameters) {
  override suspend fun doWork(): Result {
    if (PolarSdk.held) return Result.success()
    val config = configOf(applicationContext) ?: return Result.success()
    val ready = CompletableDeferred<Unit>()
    val api =
      PolarBleApiDefaultImpl.defaultImplementation(
        applicationContext,
        setOf(
          PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_FILE_TRANSFER,
          PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_DEVICE_CONTROL,
          PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_ACTIVITY_DATA,
          PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_SLEEP_DATA,
          PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_TEMPERATURE_DATA,
          PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_TRAINING_DATA,
        ),
      )
    api.setApiCallback(ReadyCallback(config.id, ready))
    return try {
      api.connectToDevice(config.id)
      withTimeout(TimeUnit.SECONDS.toMillis(90)) { ready.await() }
      val lines =
        LoopDays.read(PolarLoopSource(api, config.id), config.from, LocalDate.now(), config.keptUntil)
      FileOutputStream(File(config.folder, FILE), true).use { out ->
        for (line in lines) out.write((JsonText.of(line) + "\n").toByteArray())
        out.fd.sync()
      }
      Result.success()
    } catch (error: Exception) {
      // Out of reach, or the band busy: the next run tries again.
      Log.i("Loop", "The Loop not read in the background: ${error.javaClass.simpleName}")
      Result.success()
    } finally {
      runCatching { api.disconnectFromDevice(config.id) }
      api.shutDown()
    }
  }

  /** What is read and where: the band, the person's folder, from when, and what the app kept. */
  private class Config(val folder: File, val id: String, val from: LocalDate, val keptUntil: LocalDate?)

  /** Ready once the band's activity can be read. */
  private class ReadyCallback(private val id: String, private val ready: CompletableDeferred<Unit>) :
    PolarBleApiCallbackProvider {
    override fun bleSdkFeatureReady(identifier: String, feature: PolarBleApi.PolarBleSdkFeature) {
      if (identifier == id && feature == PolarBleApi.PolarBleSdkFeature.FEATURE_POLAR_ACTIVITY_DATA) {
        ready.complete(Unit)
      }
    }

    override fun blePowerStateChanged(powered: Boolean) {}

    override fun deviceConnected(polarDeviceInfo: PolarDeviceInfo) {}

    override fun deviceConnecting(polarDeviceInfo: PolarDeviceInfo) {}

    override fun deviceDisconnected(polarDeviceInfo: PolarDeviceInfo) {}

    override fun bleSdkFeaturesReadiness(
      identifier: String,
      ready: List<PolarBleApi.PolarBleSdkFeature>,
      unavailable: List<PolarBleApi.PolarBleSdkFeature>,
    ) {}

    override fun disInformationReceived(identifier: String, uuid: UUID, value: String) {}

    override fun disInformationReceived(identifier: String, disInfo: DisInfo) {}

    override fun batteryLevelReceived(identifier: String, level: Int) {}

    override fun batteryChargingStatusReceived(identifier: String, chargingStatus: ChargeState) {}

    override fun powerSourcesStateReceived(identifier: String, powerSourcesState: PowerSourcesState) {}

    override fun hrNotificationReceived(identifier: String, data: PolarHrData.PolarHrSample) {}

    override fun htsNotificationReceived(identifier: String, data: PolarHealthThermometerData) {}
  }

  companion object {
    /** The lines read in the background, in the person's folder. */
    const val FILE = "loop_days.txt"

    private const val CONFIG = "loop_background.json"
    private const val WORK = "loop-reads"
    // WorkManager keeps each work's worker by its class's name: the work
    // enqueued under the former names, before the packages' rename (ADR 0045,
    // step 3), names a class gone and fails as it next runs. Cancelled on
    // every schedule; the names it is enqueued under now are new.
    private const val FORMER = "loop-days"

    /**
     * Reads the band every four hours with [config] (`folder`, `id`, `from`,
     * `keptUntil`), or no longer where it is null.
     */
    fun schedule(context: Context, config: Map<String, Any?>?) {
      val file = File(context.filesDir, CONFIG)
      val work = WorkManager.getInstance(context)
      work.cancelUniqueWork(FORMER)
      if (config == null) {
        file.delete()
        work.cancelUniqueWork(WORK)
        return
      }
      file.writeText(JsonText.of(config))
      work.enqueueUniquePeriodicWork(
        WORK,
        // A new config is read by the next run; the schedule stays.
        ExistingPeriodicWorkPolicy.KEEP,
        PeriodicWorkRequestBuilder<LoopWorker>(4, TimeUnit.HOURS)
          .setConstraints(Constraints.Builder().setRequiresBatteryNotLow(true).build())
          .build(),
      )
    }

    private fun configOf(context: Context): Config? {
      val file = File(context.filesDir, CONFIG)
      if (!file.exists()) return null
      return runCatching {
        val json = JSONObject(file.readText())
        Config(
          folder = File(json.getString("folder")),
          id = json.getString("id"),
          from = LocalDate.parse(json.getString("from")),
          keptUntil = json.optString("keptUntil").takeIf { it.isNotEmpty() && it != "null" }?.let(LocalDate::parse),
        )
      }.getOrNull()
    }
  }
}
