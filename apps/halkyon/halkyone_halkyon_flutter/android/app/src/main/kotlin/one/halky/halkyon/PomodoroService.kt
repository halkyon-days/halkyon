package one.halky.halkyon

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject

// The Pomodoro timer's side of the system (decided 2026-10-07): an ongoing
// notification counting the phase down, with Pause or Resume, Skip and Stop;
// on Android 16 a Live Update whose progress bar is the profile's cycle, the
// phases as segments; an exact alarm that alerts with sound and vibration when
// the phase ends, also with the app closed; and Do Not Disturb while focusing.
//
// The app (Dart) keeps the timer and tells this service what to show (a
// notice, as JSON, already in the app's language). A foreground service keeps
// the process, and with it the app's timer, alive while a phase runs; the
// buttons go to the service, which hands them to the app.

/** Shows the timer as the app's notices say, in the foreground. */
class PomodoroService : Service() {
  companion object {
    private const val ACTION_SHOW = "one.halky.halkyon.pomodoro.SHOW"
    private const val ACTION_BUTTON = "one.halky.halkyon.pomodoro.BUTTON"
    private const val EXTRA_NOTICE = "notice"
    private const val EXTRA_BUTTON = "button"
    const val TIMER_CHANNEL = "pomodoro_timer"
    /**
     * The alerts' channel, through Do Not Disturb (the developer's, 18 Dec 2026); a channel's own
     * since that is fixed once the channel is made, replacing [OLD_ALERT_CHANNEL].
     */
    const val ALERT_CHANNEL = "pomodoro_alerts_through_quiet"
    const val OLD_ALERT_CHANNEL = "pomodoro_alerts"
    private const val TIMER_ID = 4701
    const val ALERT_ID = 4702

    /** Hands a button pressed (pause, resume, skip, stop) to the app; null while no app listens. */
    @Volatile var buttons: ((String) -> Unit)? = null

    /** The service while it runs. */
    @Volatile private var running: PomodoroService? = null

    /** Whether the app is gone (swiped away): its buttons then open it. */
    @Volatile private var appGone = false

    private const val PREFERENCES = "pomodoro"
    private const val STOPPED_OUTSIDE = "stoppedOutside"

    /** The app went away: its buttons open it from now on. */
    fun appGone() {
      appGone = true
      running?.repost()
    }

    /** The app is back, and shows its timer anew. */
    fun appBack() {
      appGone = false
    }

    /** Shows the timer again, as once notifications are allowed: posted before, it showed nowhere. */
    fun showAgain() {
      running?.repost()
    }

    /** Whether the timer was stopped here while the app was gone; forgets it. */
    fun takeStoppedOutside(context: Context): Boolean {
      val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
      val stopped = preferences.getBoolean(STOPPED_OUTSIDE, false)
      preferences.edit().remove(STOPPED_OUTSIDE).apply()
      return stopped
    }

    /** Shows [notice] (JSON), starting the service if it doesn't run yet. */
    fun show(context: Context, notice: String) {
      val service = running
      if (service != null) {
        service.present(notice)
      } else {
        ContextCompat.startForegroundService(
          context,
          Intent(context, PomodoroService::class.java)
            .setAction(ACTION_SHOW)
            .putExtra(EXTRA_NOTICE, notice),
        )
      }
    }

    /** Takes the timer away: the notification, the alarm, the quiet. */
    fun clear(context: Context) {
      PomodoroAlarm.cancel(context)
      Quiet.restore(context, Quiet.FOCUSING)
      running?.let {
        ServiceCompat.stopForeground(it, ServiceCompat.STOP_FOREGROUND_REMOVE)
        it.stopSelf()
      }
      NotificationManagerCompat.from(context).cancel(TIMER_ID)
    }
  }

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onCreate() {
    super.onCreate()
    running = this
  }

  override fun onDestroy() {
    running = null
    super.onDestroy()
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    when (intent?.action) {
      ACTION_SHOW -> intent.getStringExtra(EXTRA_NOTICE)?.let(::present)
      ACTION_BUTTON -> {
        val button = intent.getStringExtra(EXTRA_BUTTON) ?: return START_NOT_STICKY
        val app = buttons
        when {
          app != null -> app(button)
          // The app is gone (swiped away): Stop needs it not, and the app
          // forgets its timer when it opens next; the others open it
          // (their buttons do so by themselves once the app is gone).
          button == "stop" -> {
            getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
              .edit()
              .putBoolean(STOPPED_OUTSIDE, true)
              .apply()
            clear(this)
          }
          else -> packageManager.getLaunchIntentForPackage(packageName)?.let {
            it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(it)
          }
        }
      }
    }
    return START_NOT_STICKY
  }

  /** The last notice shown, to show again as the app comes and goes. */
  private var last: JSONObject? = null

  /** Shows the last notice again. */
  fun repost() {
    last?.let { notice ->
      NotificationManagerCompat.from(this).let {
        if (it.areNotificationsEnabled()) {
          try {
            it.notify(TIMER_ID, notification(notice))
          } catch (_: SecurityException) {
            // Notifications not allowed: nothing to show.
          }
        }
      }
    }
  }

  /** Shows [json], schedules its phase's end and keeps the device quiet as it says. */
  fun present(json: String) {
    val notice = JSONObject(json)
    last = notice
    channels(this, notice)
    ServiceCompat.startForeground(
      this,
      TIMER_ID,
      notification(notice),
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
        ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
      } else {
        0
      },
    )
    PomodoroAlarm.schedule(this, notice)
    if (notice.optBoolean("quiet")) Quiet.on(this, Quiet.FOCUSING) else Quiet.restore(this, Quiet.FOCUSING)
  }

  private fun notification(notice: JSONObject): android.app.Notification {
    val endsAt = if (notice.isNull("endsAt")) null else notice.getLong("endsAt")
    val actions = notice.getJSONObject("actions")
    val builder =
      NotificationCompat.Builder(this, TIMER_CHANNEL)
        .setSmallIcon(R.drawable.ic_stat_pomodoro)
        .setContentTitle(notice.getString("title"))
        .setContentText(notice.getString("text"))
        .setOngoing(true)
        .setSilent(true)
        .setOnlyAlertOnce(true)
        .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
        .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
        .setRequestPromotedOngoing(true)
        .setContentIntent(openApp(this))
        .setStyle(progress(notice))
    if (endsAt != null) {
      builder.setUsesChronometer(true).setChronometerCountDown(true).setWhen(endsAt).setShowWhen(true)
      builder.addAction(0, actions.getString("pause"), button("pause"))
    } else {
      builder.setShowWhen(false).setShortCriticalText(countdown(notice.getLong("leftMs")))
      builder.addAction(0, actions.getString("resume"), button("resume"))
    }
    builder.addAction(0, actions.getString("skip"), button("skip"))
    builder.addAction(0, actions.getString("stop"), button("stop"))
    return builder.build()
  }

  /** The cycle as a progress bar: each phase a segment, focus in cobalt, breaks in copper. */
  private fun progress(notice: JSONObject): NotificationCompat.ProgressStyle {
    val cycle = notice.getJSONArray("cycle")
    val segments =
      (0 until cycle.length()).map { i ->
        val phase = cycle.getJSONObject(i)
        NotificationCompat.ProgressStyle.Segment((phase.getLong("lengthMs") / 1000).toInt())
          .setColor(if (phase.getString("phase") == "focus") 0xFF273EB2.toInt() else 0xFFC44800.toInt())
      }
    return NotificationCompat.ProgressStyle()
      .setProgressSegments(segments)
      .setProgress((notice.getLong("elapsedMs") / 1000).toInt())
      .setStyledByProgress(true)
  }

  private fun button(name: String): PendingIntent =
    // Without the app, Pause, Resume and Skip open it: a service may not
    // start an activity from a notification's button (Android 12 on).
    if (appGone && name != "stop") {
      openApp(this)!!
    } else PendingIntent.getService(
      this,
      name.hashCode(),
      Intent(this, PomodoroService::class.java).setAction(ACTION_BUTTON).putExtra(EXTRA_BUTTON, name),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
}

/** What is left as a countdown, as the status bar chip shows it while paused. */
private fun countdown(leftMs: Long): String {
  val seconds = (leftMs + 999) / 1000
  return "%d:%02d".format(seconds / 60, seconds % 60)
}

/** Opens the app where it was. */
internal fun openApp(context: Context): PendingIntent? =
  context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
    PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
  }

/** The timer's channels, named in the app's language: the countdown, silent; the alerts, with sound and vibration. */
internal fun channels(context: Context, notice: JSONObject) {
  context
    .getSystemService(NotificationManager::class.java)
    .createNotificationChannel(
      NotificationChannel(
        PomodoroService.TIMER_CHANNEL,
        notice.optString("timerName", "Pomodoro"),
        NotificationManager.IMPORTANCE_LOW,
      ).apply { setShowBadge(false) },
    )
  alertChannel(context, notice.optString("alertsName", "Pomodoro"))
}

/**
 * The alerts' channel, with sound and vibration, coming through Do Not Disturb, so that the end of
 * a phase is heard while a study session keeps the device quiet (the developer's, 18 Dec 2026).
 * Android honours that only for an app allowed to change Do Not Disturb, which keeping quiet asks
 * for anyway, and takes it for a channel made before once the app is allowed: so it is asked for
 * every time. The channel before it, which had no such leave, goes.
 */
internal fun alertChannel(context: Context, name: String) {
  val manager = context.getSystemService(NotificationManager::class.java)
  manager.deleteNotificationChannel(PomodoroService.OLD_ALERT_CHANNEL)
  manager.createNotificationChannel(
    NotificationChannel(PomodoroService.ALERT_CHANNEL, name, NotificationManager.IMPORTANCE_HIGH)
      .apply {
        enableVibration(true)
        setBypassDnd(true)
      },
  )
}

/** The alarm at the end of a phase, which alerts even with the app closed. */
internal object PomodoroAlarm {
  private fun intent(context: Context, notice: JSONObject? = null): PendingIntent {
    val intent = Intent(context, PomodoroAlarmReceiver::class.java)
    if (notice != null) {
      intent
        .putExtra("title", notice.getString("alertTitle"))
        .putExtra("text", notice.getString("alertText"))
        .putExtra("alertsName", notice.optString("alertsName", "Pomodoro"))
    }
    return PendingIntent.getBroadcast(
      context,
      0,
      intent,
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
  }

  /** Alerts at the end of [notice]'s phase, if it runs; else alerts never. */
  fun schedule(context: Context, notice: JSONObject) {
    if (notice.isNull("endsAt")) {
      cancel(context)
      return
    }
    val alarms = context.getSystemService(AlarmManager::class.java)
    val at = notice.getLong("endsAt")
    val pending = intent(context, notice)
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
      alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
    } else {
      // Without exact alarms, Android picks a moment close to it.
      alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
    }
  }

  fun cancel(context: Context) {
    context.getSystemService(AlarmManager::class.java).cancel(intent(context))
  }
}

/** Alerts that a phase ended: sound and vibration, the device's quiet over first. */
class PomodoroAlarmReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    Quiet.restore(context, Quiet.FOCUSING)
    // The app's own timers may have slept with the device: it looks now.
    PomodoroService.buttons?.invoke("phaseEnded")
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
      ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
        PackageManager.PERMISSION_GRANTED
    ) {
      return
    }
    alertChannel(context, intent.getStringExtra("alertsName") ?: "Pomodoro")
    NotificationManagerCompat.from(context)
      .notify(
        PomodoroService.ALERT_ID,
        NotificationCompat.Builder(context, PomodoroService.ALERT_CHANNEL)
          .setSmallIcon(R.drawable.ic_stat_pomodoro)
          .setContentTitle(intent.getStringExtra("title"))
          .setContentText(intent.getStringExtra("text"))
          .setCategory(NotificationCompat.CATEGORY_ALARM)
          .setPriority(NotificationCompat.PRIORITY_HIGH)
          .setDefaults(NotificationCompat.DEFAULT_ALL)
          .setAutoCancel(true)
          .setContentIntent(openApp(context))
          .build(),
      )
  }
}

/**
 * Do Not Disturb while focusing and while studying (the developer's list of
 * 17 Dec 2026), where the person allowed it: the device's filter before is
 * kept, and given back once neither keeps it quiet, also after a crash (the
 * next notice or clear restores the focus's, the app's next start the
 * session's).
 */
internal object Quiet {
  private const val PREFERENCES = "pomodoro"
  private const val FILTER_BEFORE = "filterBefore"
  private const val KEEPING = "keepingQuiet"

  /** Who keeps the device quiet: the timer's focus, a study session. */
  const val FOCUSING = "focusing"
  const val STUDYING = "studying"

  fun allowed(context: Context): Boolean =
    context.getSystemService(NotificationManager::class.java).isNotificationPolicyAccessGranted

  fun on(context: Context, who: String) {
    if (!allowed(context)) return
    val manager = context.getSystemService(NotificationManager::class.java)
    val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
    val editor = preferences.edit()
    if (!preferences.contains(FILTER_BEFORE)) {
      editor.putInt(FILTER_BEFORE, manager.currentInterruptionFilter)
    }
    editor.putStringSet(KEEPING, keeping(context) + who).apply()
    manager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
  }

  /** Ends [who]'s quiet: the filter before comes back once nobody keeps it. */
  fun restore(context: Context, who: String) {
    val preferences = context.getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
    val left = keeping(context) - who
    if (left.isNotEmpty()) {
      preferences.edit().putStringSet(KEEPING, left).apply()
      return
    }
    preferences.edit().remove(KEEPING).apply()
    if (!preferences.contains(FILTER_BEFORE)) return
    if (allowed(context)) {
      context
        .getSystemService(NotificationManager::class.java)
        .setInterruptionFilter(preferences.getInt(FILTER_BEFORE, NotificationManager.INTERRUPTION_FILTER_ALL))
    }
    preferences.edit().remove(FILTER_BEFORE).apply()
  }

  /** Those keeping the device quiet now; a copy, never the stored set. */
  private fun keeping(context: Context): Set<String> =
    context
      .getSharedPreferences(PREFERENCES, Context.MODE_PRIVATE)
      .getStringSet(KEEPING, null)
      ?.toSet() ?: emptySet()
}
