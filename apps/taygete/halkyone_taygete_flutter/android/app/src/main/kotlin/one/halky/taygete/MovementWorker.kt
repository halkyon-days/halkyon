package one.halky.taygete

import android.Manifest
import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.UiModeManager
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothClass
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.content.Context
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import java.io.File
import java.time.ZoneId
import java.util.concurrent.TimeUnit
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import org.json.JSONArray
import org.json.JSONObject

/**
 * Every 15 minutes while reminders or suggestions are on (ADR 0037, D1,
 * D2): reads the step counter, keeps the last readings, and reminds the
 * person to move or suggests the workout they seem to be doing, as
 * [Movement] decides, in the words the app wrote into its configuration (D4).
 */
class MovementWorker(context: Context, parameters: WorkerParameters) : CoroutineWorker(context, parameters) {
  override suspend fun doWork(): Result {
    val context = applicationContext
    val config = configOf(context) ?: return Result.success()
    val steps = stepCount(context) ?: return Result.success()
    val stateFile = File(context.filesDir, STATE)
    val now = System.currentTimeMillis()
    var state = Movement.withReading(stateOf(stateFile), StepReading(now, steps))
    val nudge =
      Movement.decide(
        state,
        config.settings,
        ZoneId.systemDefault(),
        recording = RecorderService.isRecording(),
        inCar = inCar(context),
      )
    if (nudge != null && notify(context, config.texts, nudge)) {
      state = Movement.after(state, nudge, now)
    }
    stateFile.writeText(jsonOf(state).toString())
    return Result.success()
  }

  /** The person's choices and the app's words for the notifications. */
  private class Config(val settings: MovementSettings, val texts: JSONObject)

  companion object {
    private const val CONFIG = "movement.json"
    private const val STATE = "movement_state.json"
    private const val WORK = "movement-checks"
    // WorkManager keeps each work's worker by its class's name: the work
    // enqueued under the former names, before the packages' rename (ADR 0045,
    // step 3), names a class gone and fails as it next runs. Cancelled on
    // every schedule; the names it is enqueued under now are new.
    private const val FORMER = "movement"
    private const val CHANNEL = "movement"
    private const val REMINDER_ID = 4101
    private const val SUGGESTION_ID = 4102

    /** The extra of a suggestion's intent: the activity to open the Record sheet for. */
    const val EXTRA_SUGGESTED = "one.halky.taygete.SUGGESTED_ACTIVITY"

    /** Whether the phone counts steps at all. */
    fun available(context: Context): Boolean =
      context.getSystemService(SensorManager::class.java)?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null

    /**
     * Runs every 15 minutes with [config] (`settings`, `texts`), or no
     * longer where it is null or turns both off.
     */
    fun schedule(context: Context, config: Map<String, Any?>?) {
      val file = File(context.filesDir, CONFIG)
      val work = WorkManager.getInstance(context)
      work.cancelUniqueWork(FORMER)
      @Suppress("UNCHECKED_CAST")
      val settings = config?.get("settings") as Map<String, Any?>?
      if (settings == null || (settings["remind"] != true && settings["suggest"] != true)) {
        file.delete()
        File(context.filesDir, STATE).delete()
        work.cancelUniqueWork(WORK)
        return
      }
      file.writeText(JsonText.of(config))
      work.enqueueUniquePeriodicWork(
        WORK,
        // A new config is read by the next run; the schedule stays.
        ExistingPeriodicWorkPolicy.KEEP,
        PeriodicWorkRequestBuilder<MovementWorker>(15, TimeUnit.MINUTES).build(),
      )
    }

    private fun configOf(context: Context): Config? {
      val file = File(context.filesDir, CONFIG)
      if (!file.exists()) return null
      return runCatching {
        val json = JSONObject(file.readText())
        val settings = json.getJSONObject("settings")
        val days = settings.getJSONArray("days")
        Config(
          MovementSettings(
            remind = settings.getBoolean("remind"),
            idleMinutes = settings.getInt("idleMinutes"),
            from = settings.getInt("from"),
            until = settings.getInt("until"),
            breakFrom = settings.getInt("breakFrom"),
            breakUntil = settings.getInt("breakUntil"),
            days = (0 until days.length()).map(days::getInt).toSet(),
            suggest = settings.getBoolean("suggest"),
          ),
          json.getJSONObject("texts"),
        )
      }.getOrNull()
    }

    private fun stateOf(file: File): MovementState =
      runCatching {
        val json = JSONObject(file.readText())
        val readings = json.getJSONArray("readings")
        MovementState(
          readings =
            (0 until readings.length()).map {
              val reading = readings.getJSONArray(it)
              StepReading(reading.getLong(0), reading.getLong(1))
            },
          remindedMs = json.optLong("remindedMs").takeIf { json.has("remindedMs") },
          suggestedMs = json.optLong("suggestedMs").takeIf { json.has("suggestedMs") },
        )
      }.getOrDefault(MovementState())

    private fun jsonOf(state: MovementState): JSONObject =
      JSONObject().apply {
        put("readings", JSONArray(state.readings.map { JSONArray(listOf(it.atMs, it.steps)) }))
        state.remindedMs?.let { put("remindedMs", it) }
        state.suggestedMs?.let { put("suggestedMs", it) }
      }

    /** The step counter's count now; null without the sensor, the permission or an answer within 10 s. */
    private suspend fun stepCount(context: Context): Long? {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !granted(context, Manifest.permission.ACTIVITY_RECOGNITION)) {
        return null
      }
      val manager = context.getSystemService(SensorManager::class.java) ?: return null
      val sensor = manager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) ?: return null
      return withTimeoutOrNull(TimeUnit.SECONDS.toMillis(10)) {
        suspendCancellableCoroutine { continuation ->
          val listener =
            object : SensorEventListener {
              override fun onSensorChanged(event: SensorEvent) {
                manager.unregisterListener(this)
                if (continuation.isActive) continuation.resume(event.values[0].toLong())
              }

              override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {}
            }
          manager.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_NORMAL)
          continuation.invokeOnCancellation { manager.unregisterListener(listener) }
        }
      }
    }

    /**
     * Whether the phone is in a car (D1): Android's car mode, or a car's
     * audio or hands-free connected over Bluetooth.
     */
    private suspend fun inCar(context: Context): Boolean {
      val ui = context.getSystemService(UiModeManager::class.java)
      if (ui?.currentModeType == Configuration.UI_MODE_TYPE_CAR) return true
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !granted(context, Manifest.permission.BLUETOOTH_CONNECT)) {
        return false
      }
      val adapter = context.getSystemService(BluetoothManager::class.java)?.adapter ?: return false
      if (!adapter.isEnabled) return false
      for (profile in listOf(BluetoothProfile.A2DP, BluetoothProfile.HEADSET)) {
        val devices = withTimeoutOrNull(TimeUnit.SECONDS.toMillis(3)) { connected(context, adapter, profile) }
        if (devices.orEmpty().any(::isCar)) return true
      }
      return false
    }

    @SuppressLint("MissingPermission") // Checked by inCar.
    private fun isCar(device: BluetoothDevice): Boolean =
      when (device.bluetoothClass?.deviceClass) {
        BluetoothClass.Device.AUDIO_VIDEO_CAR_AUDIO,
        BluetoothClass.Device.AUDIO_VIDEO_HANDSFREE -> true
        else -> false
      }

    @SuppressLint("MissingPermission") // Checked by inCar.
    private suspend fun connected(context: Context, adapter: BluetoothAdapter, profile: Int): List<BluetoothDevice> =
      suspendCancellableCoroutine { continuation ->
        val asked =
          adapter.getProfileProxy(
            context,
            object : BluetoothProfile.ServiceListener {
              override fun onServiceConnected(profile: Int, proxy: BluetoothProfile) {
                val devices = runCatching { proxy.connectedDevices }.getOrDefault(emptyList())
                adapter.closeProfileProxy(profile, proxy)
                if (continuation.isActive) continuation.resume(devices)
              }

              override fun onServiceDisconnected(profile: Int) {}
            },
            profile,
          )
        if (!asked && continuation.isActive) continuation.resume(emptyList())
      }

    /** Shows [nudge]; whether it could (notifications allowed). */
    @SuppressLint("MissingPermission") // areNotificationsEnabled is checked.
    private fun notify(context: Context, texts: JSONObject, nudge: MovementNudge): Boolean {
      val notifications = NotificationManagerCompat.from(context)
      if (!notifications.areNotificationsEnabled()) return false
      context
        .getSystemService(NotificationManager::class.java)
        .createNotificationChannel(
          NotificationChannel(CHANNEL, texts.optString("channel", "Moving more"), NotificationManager.IMPORTANCE_DEFAULT),
        )
      val (id, title, text, activity) =
        when (nudge) {
          MovementNudge.Remind -> Quad(REMINDER_ID, texts.optString("remindTitle"), texts.optString("remindText"), null)
          is MovementNudge.Suggest ->
            Quad(
              SUGGESTION_ID,
              texts.optString("${nudge.activity}Title"),
              texts.optString("suggestText"),
              nudge.activity,
            )
        }
      val open =
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let { intent ->
          if (activity != null) intent.putExtra(EXTRA_SUGGESTED, activity)
          PendingIntent.getActivity(
            context,
            id,
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
          )
        }
      runCatching {
        notifications.notify(
          id,
          NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_recording)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(open)
            .setAutoCancel(true)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .build(),
        )
      }.onFailure { Log.i("Movement", "Not shown: ${it.javaClass.simpleName}") }
      return true
    }

    private fun granted(context: Context, permission: String): Boolean =
      ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED
  }

  private data class Quad(val id: Int, val title: String, val text: String, val activity: String?)
}
