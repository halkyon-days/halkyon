package one.halky.myrmex

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import java.time.LocalDate
import java.time.ZonedDateTime
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/** A place watched, as the app's `LocationWatch` writes it. */
data class LocationWatch(
  val id: Int,
  val taskId: String,
  val stamp: Int,
  val title: String,
  val body: String,
  val lat: Double,
  val lon: Double,
  val arrive: Boolean,
  /** The task's day, `YYYY-MM-DD`: the first it reminds on. Null without one. */
  val from: String?,
) {
  fun json(): JSONObject = JSONObject()
    .put("id", id).put("taskId", taskId).put("stamp", stamp)
    .put("title", title).put("body", body)
    .put("lat", lat).put("lon", lon).put("arrive", arrive)
    .apply { if (from != null) put("from", from) }

  /** The task as it is: a change makes it a place just planned. */
  val version get() = "$taskId:$stamp"

  /** What marks this task as having reminded on [day], until it changes. */
  fun doneOn(day: LocalDate) = LocationDays.done(taskId, stamp, day)

  companion object {
    fun of(json: JSONObject) = LocationWatch(
      id = json.getInt("id"),
      taskId = json.getString("taskId"),
      stamp = json.getInt("stamp"),
      title = json.getString("title"),
      body = json.getString("body"),
      lat = json.getDouble("lat"),
      lon = json.getDouble("lon"),
      arrive = json.getBoolean("arrive"),
      from = if (json.isNull("from")) null else json.getString("from"),
    )
  }
}

/**
 * Reminders at a place (ADR 0033, D32): [LocationWatchService]'s fixes, which
 * need no Google services and stay on the device, as the instance reads no
 * task. What they need is kept in the app's private preferences, unsealed as
 * the reminders scheduled are (`allowBackup` is off): the places, which tasks
 * have reminded today, which places were just planned, and whether the phone
 * is inside each. A place reminds once a day, from its task's day on
 * ([LocationDays]); an alarm at midnight lets the new day's places wait.
 */
object LocationReminders {
  private const val CHANNEL = "one.halky.myrmex/location_reminders"
  private const val STORE = "halkyon_location"
  private const val PERMISSION_REQUEST = 4711
  private const val NOTIFICATION_CHANNEL = "reminders"
  private const val TAG = "HalkyonLocation"

  private var asking: ((Activity) -> Unit)? = null

  /** The debug build's log of enters, checks and fires: `adb logcat -s HalkyonLocation`. */
  fun log(context: Context, message: String) {
    if (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) {
      Log.i(TAG, message)
    }
  }

  private fun store(context: Context): SharedPreferences =
    context.getSharedPreferences(STORE, Context.MODE_PRIVATE)

  fun attach(activity: Activity, messenger: BinaryMessenger) {
    MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
      when (call.method) {
        "replace" -> {
          val watches = (call.argument<List<Map<String, Any>>>("watches") ?: emptyList())
            .map { LocationWatch.of(JSONObject(it)) }
          replace(
            activity,
            watches,
            call.argument<String>("channel").orEmpty(),
            call.argument<String>("watching").orEmpty(),
            call.argument<String>("watchingChannel").orEmpty(),
          )
          result.success(null)
        }
        "access" -> {
          LocationWatchService.sync(activity)
          result.success(access(activity))
        }
        "askWhileInUse" -> ask(
          activity,
          arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION),
          result,
        )
        "askAlways" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
          ask(activity, arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION), result)
        } else {
          result.success(access(activity))
        }
        "openSettings" -> {
          activity.startActivity(
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}")),
          )
          result.success(null)
        }
        "lastKnown" -> result.success(lastKnown(activity)?.let { listOf(it.latitude, it.longitude) })
        else -> result.notImplemented()
      }
    }
  }

  private fun ask(activity: Activity, permissions: Array<String>, result: MethodChannel.Result) {
    if (asking != null) {
      result.success(access(activity))
      return
    }
    asking = { asked ->
      LocationWatchService.sync(asked)
      result.success(access(asked))
    }
    activity.requestPermissions(permissions, PERMISSION_REQUEST)
  }

  /** Answers what [ask] started. */
  fun onPermissionResult(activity: Activity, requestCode: Int) {
    if (requestCode != PERMISSION_REQUEST) return
    asking?.invoke(activity)
    asking = null
  }

  private fun granted(context: Context, permission: String) =
    context.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

  private fun access(context: Context): String = when {
    !granted(context, Manifest.permission.ACCESS_FINE_LOCATION) -> "none"
    Build.VERSION.SDK_INT < Build.VERSION_CODES.Q -> "always"
    granted(context, Manifest.permission.ACCESS_BACKGROUND_LOCATION) -> "always"
    else -> "whileInUse"
  }

  fun watches(context: Context): List<LocationWatch> {
    val kept = JSONArray(store(context).getString("watches", "[]"))
    return List(kept.length()) { LocationWatch.of(kept.getJSONObject(it)) }
  }

  private fun fired(context: Context): Set<String> =
    store(context).getStringSet("fired", emptySet()).orEmpty()

  /** The IDs of places just planned, whose first fix inside counts as arriving. */
  private fun fresh(context: Context): Set<String> =
    store(context).getStringSet("fresh", emptySet()).orEmpty()

  private fun today(): LocalDate = LocalDate.now()

  /** Whether [watch] is still to remind of today. */
  private fun waits(context: Context, watch: LocationWatch, today: LocalDate = today()) =
    LocationDays.due(watch.from, today) && watch.doneOn(today) !in fired(context)

  /** The places still to remind of today: what the service watches. */
  fun waiting(context: Context): List<LocationWatch> {
    val today = today()
    return watches(context).filter { waits(context, it, today) }
  }

  /** Whether the service may watch: it runs with the app closed. */
  fun mayWatch(context: Context): Boolean = access(context) == "always"

  /** The words of the service's notification, as the app last gave them. */
  fun watchingTitle(context: Context): String =
    store(context).getString("watching", null).orEmpty().ifEmpty { "Watching your places" }

  fun watchingChannel(context: Context): String =
    store(context).getString("watchingChannel", null).orEmpty().ifEmpty { "Places watched" }

  /** The plan: what left it stops, and the service watches what is left. */
  private fun replace(
    context: Context,
    watches: List<LocationWatch>,
    channel: String,
    watching: String,
    watchingChannel: String,
  ) {
    val before = watches(context)
    val ids = watches.map { it.id }.toSet()
    for (watch in before) {
      if (watch.id !in ids) stop(context, watch)
    }
    val today = today()
    val dones = watches.map { it.doneOn(today) }.toSet()
    // A task made or changed while the phone is at its place reminds there.
    val versions = before.map { it.version }.toSet()
    val fresh = (fresh(context) intersect ids.map { "$it" }.toSet()) +
      watches.filter { it.version !in versions && LocationDays.due(it.from, today) }.map { "${it.id}" }
    store(context).edit()
      .putString("watches", JSONArray(watches.map { it.json() }).toString())
      .putString("channel", channel)
      .putString("watching", watching)
      .putString("watchingChannel", watchingChannel)
      .putStringSet("fired", fired(context).filter { it in dones }.toSet())
      .putStringSet("fresh", fresh)
      .apply()
    log(context, "plan: ${watches.size} places, ${before.size} before")
    // A task that has reminded and then changes reminds anew; one that hasn't
    // changed stays silent.
    val waiting = waiting(context)
    for (watch in watches - waiting.toSet()) stop(context, watch)
    awaitDay(context)
    LocationWatchService.sync(context)
  }

  private fun dayIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
    context,
    0,
    Intent(context, LocationReminderReceiver::class.java).setAction(LocationReminderReceiver.DAY),
    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
  )

  /**
   * An alarm at midnight while a place waits for a later day (a task for
   * tomorrow, one that reminded today); none otherwise. Inexact: a few
   * minutes late is no harm, and it needs no permission.
   */
  fun awaitDay(context: Context) {
    val alarms = context.getSystemService(AlarmManager::class.java)
    val waiting = waiting(context).toSet()
    if (watches(context).all { it in waiting }) {
      alarms.cancel(dayIntent(context))
      return
    }
    val at = LocationDays.nextDay(ZonedDateTime.now()).toEpochMilli()
    alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, dayIntent(context))
  }

  /** A new day: yesterday's reminders forgotten, its places waiting again. */
  fun newDay(context: Context) {
    val dones = watches(context).map { it.doneOn(today()) }.toSet()
    store(context).edit()
      .putStringSet("fired", fired(context).filter { it in dones }.toSet())
      // Only a crossing reminds now: at home over midnight is no arriving.
      .putStringSet("fresh", emptySet())
      .apply()
    log(context, "new day: ${waiting(context).size} places waiting")
    awaitDay(context)
    LocationWatchService.sync(context)
  }

  private fun stop(context: Context, watch: LocationWatch) {
    context.getSystemService(AlarmManager::class.java).cancel(checkIntent(context, watch.id))
    store(context).edit().remove("inside ${watch.id}").apply()
  }

  private fun checkIntent(context: Context, id: Int): PendingIntent = PendingIntent.getBroadcast(
    context,
    id,
    Intent(context, LocationReminderReceiver::class.java)
      .setAction(LocationReminderReceiver.CHECK)
      .putExtra(LocationReminderReceiver.ID, id),
    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
  )

  /** What a fix at [lat], [lon] means for each place waiting. */
  fun seen(context: Context, lat: Double, lon: Double) {
    val metres = FloatArray(1)
    for (watch in waiting(context)) {
      Location.distanceBetween(lat, lon, watch.lat, watch.lon, metres)
      val key = "inside ${watch.id}"
      val kept = store(context)
      val before = if (kept.contains(key)) kept.getBoolean(key, false) else null
      val inside = LocationDwell.insideAfter(before, metres[0])
      val fresh = "${watch.id}" in fresh(context)
      if (fresh) kept.edit().putStringSet("fresh", fresh(context) - "${watch.id}").apply()
      if (LocationDwell.crossed(before, inside, fresh)) {
        crossed(context, watch, inside)
      } else {
        kept.edit().putBoolean(key, inside).apply()
      }
    }
  }

  /** How far the nearest place waiting is from [lat], [lon]; null without one. */
  fun nearest(context: Context, lat: Double, lon: Double): Float? {
    val metres = FloatArray(1)
    return waiting(context).minOfOrNull {
      Location.distanceBetween(lat, lon, it.lat, it.lon, metres)
      metres[0]
    }
  }

  /** The phone crossed [watch]'s circle: a check later on if that's what it reminds of. */
  private fun crossed(context: Context, watch: LocationWatch, entering: Boolean) {
    store(context).edit().putBoolean("inside ${watch.id}", entering).apply()
    log(context, "${if (entering) "entered" else "left"} ${watch.id} ${watch.title}")
    val alarms = context.getSystemService(AlarmManager::class.java)
    val check = checkIntent(context, watch.id)
    if (!LocationDwell.wanted(watch.arrive, entering)) {
      alarms.cancel(check)
      log(context, "check of ${watch.id} cancelled")
      return
    }
    val at = SystemClock.elapsedRealtime() + LocationDwell.CHECK_AFTER_MILLIS
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarms.canScheduleExactAlarms()) {
      alarms.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, at, check)
    } else {
      alarms.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, at, check)
    }
    log(context, "check of ${watch.id} in ${LocationDwell.CHECK_AFTER_MILLIS / 1000} s")
  }

  /** The check: reminds if the phone is still on that side. */
  fun check(context: Context, watch: LocationWatch) {
    if (!waits(context, watch)) return
    val event = store(context).getBoolean("inside ${watch.id}", false)
    val fix = lastKnown(context)
    val distance = fix?.let {
      val metres = FloatArray(1)
      Location.distanceBetween(it.latitude, it.longitude, watch.lat, watch.lon, metres)
      metres[0]
    }
    val age = fix?.let { (SystemClock.elapsedRealtimeNanos() - it.elapsedRealtimeNanos) / 1_000_000 }
    val inside = LocationDwell.inside(event, distance, age)
    val notify = LocationDwell.notify(watch.arrive, inside)
    log(context, "check ${watch.id}: event $event, $distance m, $age ms old, inside $inside, notify $notify")
    if (notify) fire(context, watch)
  }

  /** Reminds once today: the task's other places stop until tomorrow or it changes. */
  private fun fire(context: Context, watch: LocationWatch) {
    for (other in watches(context)) {
      if (other.taskId == watch.taskId) stop(context, other)
    }
    store(context).edit().putStringSet("fired", fired(context) + watch.doneOn(today())).apply()
    // It waits for tomorrow; nothing left to watch, the service and its
    // notification go.
    awaitDay(context)
    LocationWatchService.sync(context)
    val notifications = context.getSystemService(NotificationManager::class.java)
    if (notifications.getNotificationChannel(NOTIFICATION_CHANNEL) == null) {
      notifications.createNotificationChannel(
        NotificationChannel(
          NOTIFICATION_CHANNEL,
          store(context).getString("channel", null) ?: "Task reminders",
          NotificationManager.IMPORTANCE_HIGH,
        ),
      )
    }
    val open = PendingIntent.getActivity(
      context,
      watch.id,
      Intent(context, MainActivity::class.java).setFlags(
        Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP,
      ),
      PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
    notifications.notify(
      watch.id,
      Notification.Builder(context, NOTIFICATION_CHANNEL)
        .setSmallIcon(R.mipmap.ic_launcher)
        .setContentTitle(watch.title)
        .setContentText(watch.body)
        .setVisibility(Notification.VISIBILITY_PRIVATE)
        .setContentIntent(open)
        .setAutoCancel(true)
        .build(),
    )
    log(context, "fired ${watch.id} ${watch.title}")
  }

  /** The newest position any provider knows; null without the permission. */
  private fun lastKnown(context: Context): Location? {
    if (!granted(context, Manifest.permission.ACCESS_FINE_LOCATION) &&
      !granted(context, Manifest.permission.ACCESS_COARSE_LOCATION)
    ) {
      return null
    }
    val manager = context.getSystemService(LocationManager::class.java)
    return manager.getProviders(true)
      .mapNotNull { provider ->
        try {
          manager.getLastKnownLocation(provider)
        } catch (_: SecurityException) {
          null
        }
      }
      .maxByOrNull { it.elapsedRealtimeNanos }
  }
}
