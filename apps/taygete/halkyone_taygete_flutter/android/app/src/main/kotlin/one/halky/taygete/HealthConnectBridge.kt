package one.halky.taygete

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.PermissionController
import androidx.health.connect.client.changes.UpsertionChange
import androidx.health.connect.client.contracts.ExerciseRouteRequestContract
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.CyclingPedalingCadenceRecord
import androidx.health.connect.client.records.DistanceRecord
import androidx.health.connect.client.records.ElevationGainedRecord
import androidx.health.connect.client.records.ExerciseRouteResult
import androidx.health.connect.client.records.ExerciseSessionRecord
import androidx.health.connect.client.records.HeartRateRecord
import androidx.health.connect.client.records.PowerRecord
import androidx.health.connect.client.records.Record
import androidx.health.connect.client.records.SpeedRecord
import androidx.health.connect.client.records.StepsCadenceRecord
import androidx.health.connect.client.records.WeightRecord
import androidx.health.connect.client.records.metadata.DataOrigin
import androidx.health.connect.client.request.ChangesTokenRequest
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.time.Instant
import kotlin.reflect.KClass
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Health Connect for the app (ADR 0030, D30, D31), over
 * `one.halky.taygete/health`: whether it is there, its permissions by the
 * app's names, writing and deleting Taygete's own records, and reading the
 * sessions other apps wrote, their samples and, with consent, their routes.
 * The app decides what to write and what to take; this only speaks to
 * Health Connect.
 */
class HealthConnectBridge(private val activity: Activity) : MethodChannel.MethodCallHandler {
  private val scope: CoroutineScope = MainScope()
  private val client by lazy { HealthConnectClient.getOrCreate(activity) }

  /** The app's question for permissions, answered once Health Connect has asked. */
  private var asking: MethodChannel.Result? = null

  /** The app's question for a route, answered once the person has said. */
  private var routing: MethodChannel.Result? = null

  /** Where Health Connect's rationale is asked for, while the app listens. */
  private var rationale: EventChannel.EventSink? = null
  private var rationaleWanted = false

  /** Listens for Health Connect asking for Taygete's rationale (D31). */
  val rationaleRequests =
    object : EventChannel.StreamHandler {
      override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        rationale = events
        if (rationaleWanted) {
          rationaleWanted = false
          events.success(null)
        }
      }

      override fun onCancel(arguments: Any?) {
        rationale = null
      }
    }

  /** Shows the rationale where [intent] asks for it, now or once the app listens. */
  fun onIntent(intent: Intent?) {
    if (intent?.action !in RATIONALE_ACTIONS) return
    rationale?.success(null) ?: run { rationaleWanted = true }
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    if (call.method == "status") {
      result.success(status())
      return
    }
    if (status() != "available") {
      result.error("unavailable", "Health Connect isn't available", null)
      return
    }
    scope.launch {
      try {
        when (call.method) {
          "granted" -> result.success(granted())
          "ask" -> ask(call.arguments<List<String>>().orEmpty(), result)
          "write" -> {
            val granted = grantedPermissions()
            val withRoute = HealthPermission.PERMISSION_WRITE_EXERCISE_ROUTE in granted
            val records =
              HealthRecords.recordsOf(call.arguments<List<Map<String, Any?>>>().orEmpty(), withRoute) {
                HealthPermission.getWritePermission(it::class) in granted
              }
            if (records.isNotEmpty()) client.insertRecords(records)
            result.success(null)
          }
          "delete" -> {
            for ((kind, ids) in call.arguments<Map<String, List<String>>>().orEmpty()) {
              val type = HealthRecords.kinds[kind] ?: continue
              if (ids.isNotEmpty()) client.deleteRecords(type, emptyList(), ids)
            }
            result.success(null)
          }
          "changesToken" ->
            result.success(client.getChangesToken(ChangesTokenRequest(setOf(ExerciseSessionRecord::class))))
          "changes" -> result.success(changes(call.arguments as String))
          "sessions" -> result.success(sessions(call.argument<Number>("from")!!.toLong(), call.argument("apps")))
          "samples" ->
            result.success(
              samples(
                call.argument("app")!!,
                call.argument<Number>("start")!!.toLong(),
                call.argument<Number>("end")!!.toLong(),
              ),
            )
          "weights" -> result.success(weights((call.arguments as Number).toLong()))
          "route" -> route(call.arguments as String, result)
          "openSettings" -> {
            activity.startActivity(Intent(HealthConnectClient.ACTION_HEALTH_CONNECT_SETTINGS))
            result.success(null)
          }
          else -> result.notImplemented()
        }
      } catch (error: SecurityException) {
        result.error("refused", error.message, null)
      } catch (error: Exception) {
        result.error("failed", error.message, null)
      }
    }
  }

  /** Answers a question Health Connect's screens took over; false for any other. */
  fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
    when (requestCode) {
      PERMISSIONS_REQUEST -> {
        val result = asking ?: return true
        asking = null
        scope.launch { result.success(granted()) }
      }
      ROUTE_REQUEST -> {
        val result = routing ?: return true
        routing = null
        result.success(ExerciseRouteRequestContract().parseResult(resultCode, data)?.let(HealthRecords::routeToChannel))
      }
      else -> return false
    }
    return true
  }

  /** Answers the question for permissions the system asked (Android 14 on); false for any other. */
  fun onRequestPermissionsResult(requestCode: Int): Boolean {
    if (requestCode != PERMISSIONS_REQUEST) return false
    val result = asking ?: return true
    asking = null
    scope.launch { result.success(granted()) }
    return true
  }

  /** Stops what is still running. */
  fun dispose() {
    scope.cancel()
  }

  private fun status(): String =
    when (HealthConnectClient.getSdkStatus(activity)) {
      HealthConnectClient.SDK_AVAILABLE -> "available"
      HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED -> "update"
      else -> "unavailable"
    }

  private suspend fun grantedPermissions(): Set<String> = client.permissionController.getGrantedPermissions()

  /** The app's names whose permissions are all granted. */
  private suspend fun granted(): List<String> {
    val permissions = grantedPermissions()
    return PERMISSIONS.filter { (_, wanted) -> permissions.containsAll(wanted) }.keys.toList()
  }

  private suspend fun ask(names: List<String>, result: MethodChannel.Result) {
    val wanted =
      names.flatMap { PERMISSIONS[it].orEmpty() + ASKED_WITH[it].orEmpty() }.toSet() - grantedPermissions()
    if (wanted.isEmpty() || asking != null) {
      result.success(granted())
      return
    }
    asking = result
    try {
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
        // From Android 14 on, Health Connect's permissions are the system's:
        // the contract's intent there is AndroidX's REQUEST_PERMISSIONS, which
        // only a ComponentActivity's result registry handles and no activity
        // answers (v0.1.0 failed so on every request).
        activity.requestPermissions(wanted.toTypedArray(), PERMISSIONS_REQUEST)
      } else {
        val contract = PermissionController.createRequestPermissionResultContract()
        @Suppress("DEPRECATION") // FlutterActivity is no ComponentActivity, so no result registry.
        activity.startActivityForResult(contract.createIntent(activity, wanted), PERMISSIONS_REQUEST)
      }
    } catch (error: Exception) {
      // Not asked: the caller answers with the error, and nothing else may.
      asking = null
      throw error
    }
  }

  /**
   * The sessions other apps wrote since [token], and the token to ask with
   * next; `expired` where the token is too old (30 days), the app then
   * reading the sessions again.
   */
  private suspend fun changes(token: String): Map<String, Any?> {
    val sessions = mutableListOf<Map<String, Any?>>()
    var next = token
    while (true) {
      val response = client.getChanges(next)
      if (response.changesTokenExpired) return mapOf("expired" to true)
      for (change in response.changes) {
        val record = (change as? UpsertionChange)?.record as? ExerciseSessionRecord ?: continue
        if (record.metadata.dataOrigin.packageName != activity.packageName) {
          sessions += HealthRecords.sessionOf(record, appNameOf(record.metadata.dataOrigin.packageName))
        }
      }
      next = response.nextChangesToken
      if (!response.hasMore) break
    }
    return mapOf("token" to next, "sessions" to sessions)
  }

  /** Other apps' sessions since [from] (as far back as Health Connect lets Taygete read), of [apps] where given. */
  private suspend fun sessions(from: Long, apps: List<String>?): List<Map<String, Any?>> =
    readAll(ExerciseSessionRecord::class, Instant.ofEpochMilli(from), Instant.now().plusSeconds(60), apps)
      .filter { it.metadata.dataOrigin.packageName != activity.packageName }
      .map { HealthRecords.sessionOf(it, appNameOf(it.metadata.dataOrigin.packageName)) }

  /** Other apps' weights since [from] (D64): Health Connect's ID, the time in UTC milliseconds, kilograms and the app. */
  private suspend fun weights(from: Long): List<Map<String, Any?>> =
    readAll(WeightRecord::class, Instant.ofEpochMilli(from), Instant.now().plusSeconds(60), null)
      .filter { it.metadata.dataOrigin.packageName != activity.packageName }
      .map {
        mapOf(
          "id" to it.metadata.id,
          "at" to it.time.toEpochMilli(),
          "kilograms" to it.weight.inKilograms,
          "app" to it.metadata.dataOrigin.packageName,
        )
      }

  /** What [app] recorded from [start] to [end]: its heart rate, distance and power. */
  private suspend fun samples(app: String, start: Long, end: Long): Map<String, Any?> {
    val (from, to) = Instant.ofEpochMilli(start) to Instant.ofEpochMilli(end)
    val apps = listOf(app)
    return mapOf(
      "heartRate" to
        readAll(HeartRateRecord::class, from, to, apps).flatMap { record ->
          record.samples.map { listOf(it.time.toEpochMilli(), it.beatsPerMinute) }
        },
      "metres" to
        readAll(DistanceRecord::class, from, to, apps)
          .takeIf { it.isNotEmpty() }
          ?.sumOf { it.distance.inMeters },
      "power" to
        readAll(PowerRecord::class, from, to, apps).flatMap { record ->
          record.samples.map { listOf(it.time.toEpochMilli(), it.power.inWatts) }
        },
    )
  }

  /** Another app's route of the session [id], asking the person where Health Connect wants it. */
  private suspend fun route(id: String, result: MethodChannel.Result) {
    val record = client.readRecord(ExerciseSessionRecord::class, id).record
    when (val route = record.exerciseRouteResult) {
      is ExerciseRouteResult.Data -> result.success(HealthRecords.routeToChannel(route.exerciseRoute))
      is ExerciseRouteResult.ConsentRequired -> {
        if (routing != null) {
          result.error("busy", "Another route is being asked for", null)
          return
        }
        routing = result
        try {
          @Suppress("DEPRECATION") // As in ask: no result registry.
          activity.startActivityForResult(ExerciseRouteRequestContract().createIntent(activity, id), ROUTE_REQUEST)
        } catch (error: Exception) {
          // As in ask: not asked, so answered only with the error.
          routing = null
          throw error
        }
      }
      else -> result.success(null)
    }
  }

  private suspend fun <T : Record> readAll(type: KClass<T>, from: Instant, to: Instant, apps: List<String>?): List<T> {
    val records = mutableListOf<T>()
    var page: String? = null
    do {
      val response =
        client.readRecords(
          ReadRecordsRequest(
            recordType = type,
            timeRangeFilter = TimeRangeFilter.between(from, to),
            dataOriginFilter = apps.orEmpty().map(::DataOrigin).toSet(),
            pageToken = page,
          ),
        )
      records += response.records
      page = response.pageToken
    } while (page != null)
    return records
  }

  /** What [packageName] is called, where Android lets Taygete see it (the apps the manifest names). */
  private fun appNameOf(packageName: String): String? =
    try {
      val info =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
          activity.packageManager.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))
        } else {
          activity.packageManager.getApplicationInfo(packageName, 0)
        }
      activity.packageManager.getApplicationLabel(info).toString()
    } catch (_: PackageManager.NameNotFoundException) {
      null
    }

  private companion object {
    const val PERMISSIONS_REQUEST = 2
    const val ROUTE_REQUEST = 3

    /** Where Health Connect asks for the rationale: Android 14 on, and before. */
    val RATIONALE_ACTIONS = setOf("android.intent.action.VIEW_PERMISSION_USAGE", "androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE")

    /** Health Connect's permissions behind each of the app's names. */
    val PERMISSIONS: Map<String, Set<String>> =
      mapOf(
        "write" to
          setOf(
            HealthPermission.getWritePermission(ExerciseSessionRecord::class),
            HealthPermission.PERMISSION_WRITE_EXERCISE_ROUTE,
            HealthPermission.getWritePermission(HeartRateRecord::class),
            HealthPermission.getWritePermission(SpeedRecord::class),
            HealthPermission.getWritePermission(PowerRecord::class),
            HealthPermission.getWritePermission(DistanceRecord::class),
            HealthPermission.getWritePermission(ElevationGainedRecord::class),
          ),
        "read" to
          setOf(
            HealthPermission.getReadPermission(ExerciseSessionRecord::class),
            HealthPermission.getReadPermission(HeartRateRecord::class),
            HealthPermission.getReadPermission(DistanceRecord::class),
            HealthPermission.getReadPermission(PowerRecord::class),
          ),
        "history" to setOf(HealthPermission.PERMISSION_READ_HEALTH_DATA_HISTORY),
        "weight" to setOf(HealthPermission.getReadPermission(WeightRecord::class)),
      )

    /**
     * Asked for with a name's, but not needed for it to count as granted
     * (D51): writing switched on before the cadences stays on without them.
     */
    val ASKED_WITH: Map<String, Set<String>> =
      mapOf(
        "write" to
          setOf(
            HealthPermission.getWritePermission(CyclingPedalingCadenceRecord::class),
            HealthPermission.getWritePermission(StepsCadenceRecord::class),
          ),
      )
  }
}
