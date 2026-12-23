package one.halky.myrmex

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.location.LocationRequest
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.ServiceCompat
import kotlin.math.abs

/**
 * Watches the places waiting (ADR 0033, D32), while there are any. Android
 * gives a proximity alert of an app in the background a fix every 30 minutes,
 * which misses a short stop altogether, and its other way of asking in the
 * background is held to the same; a foreground service isn't. Its notification
 * is the quietest there is, and the fixes come as seldom as a phone far from
 * every place, or lying still, can afford ([LocationDwell.interval]). Where
 * the fused provider stays silent (on stock Android without Google's services,
 * an emulator's asked at balanced accuracy never turned GPS on), this asks GPS
 * itself until the fused provider speaks again, as a phone showing it watches
 * should watch.
 */
class LocationWatchService : Service(), LocationListener {
  private var requested: Long? = null
  private var last: Location? = null
  private var stillFixes = 0
  private var askingFused = false
  private var askingGps = false
  private val handler = Handler(Looper.getMainLooper())
  private val silent = Runnable { askGps() }
  private val gps = object : LocationListener {
    override fun onLocationChanged(fix: Location) {
      take(fix)
    }

    override fun onProviderDisabled(provider: String) = Unit

    override fun onProviderEnabled(provider: String) = Unit
  }

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onCreate() {
    super.onCreate()
    running = this
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    // Within seconds of being started, whatever follows.
    try {
      ServiceCompat.startForeground(
        this,
        NOTIFICATION_ID,
        notification(),
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
          ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
        } else {
          0
        },
      )
    } catch (error: RuntimeException) {
      // Restarted where Android doesn't allow it, or the permission's gone:
      // the app, opened, starts it again.
      LocationReminders.log(this, "not in the foreground: $error")
      stopSelf()
      return START_NOT_STICKY
    }
    refresh()
    return START_STICKY
  }

  /** Stops where nothing waits, else asks for fixes as the places now are. */
  fun refresh() {
    if (LocationReminders.waiting(this).isEmpty() || !LocationReminders.mayWatch(this)) {
      LocationReminders.log(this, "nothing to watch")
      ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
      stopSelf()
      return
    }
    ask(next(last))
  }

  private fun next(at: Location?): Long =
    LocationDwell.interval(at?.let { LocationReminders.nearest(this, it.latitude, it.longitude) }, stillFixes)

  /** Asks again only for a real change, as asking starts the wait anew. */
  @SuppressLint("MissingPermission") // Started only with the permission; a refusal is caught.
  private fun ask(interval: Long) {
    val before = requested
    if (before != null && abs(before - interval) * 4 < before) return
    val manager = getSystemService(LocationManager::class.java)
    try {
      manager.removeUpdates(this)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && manager.hasProvider(LocationManager.FUSED_PROVIDER)) {
        manager.requestLocationUpdates(
          LocationManager.FUSED_PROVIDER,
          LocationRequest.Builder(interval)
            .setQuality(LocationRequest.QUALITY_BALANCED_POWER_ACCURACY)
            // By default fixes may come six times as often as asked, and so
            // sooner than a wait that counts towards lying still.
            .setMinUpdateIntervalMillis(interval)
            .build(),
          mainExecutor,
          this,
        )
        askingFused = true
      } else {
        manager.requestLocationUpdates(LocationManager.GPS_PROVIDER, interval, 0f, this, Looper.getMainLooper())
        askingFused = false
      }
      requested = interval
      LocationReminders.log(this, "a fix every ${interval / 1000} s")
      if (askingGps) requestGps(interval)
      expectFix()
    } catch (error: SecurityException) {
      LocationReminders.log(this, "no fixes: $error")
    }
  }

  /** Waits for the next usable fix, and turns to GPS if none comes. */
  private fun expectFix() {
    handler.removeCallbacks(silent)
    val interval = requested ?: return
    if (askingFused) handler.postDelayed(silent, LocationDwell.silentAfter(interval))
  }

  private fun askGps() {
    val interval = requested ?: return
    if (askingGps || !askingFused) return
    LocationReminders.log(this, "silence: asking GPS")
    askingGps = requestGps(interval)
  }

  @SuppressLint("MissingPermission") // As in [ask].
  private fun requestGps(interval: Long): Boolean {
    val manager = getSystemService(LocationManager::class.java)
    return try {
      manager.removeUpdates(gps)
      manager.requestLocationUpdates(LocationManager.GPS_PROVIDER, interval, 0f, gps, Looper.getMainLooper())
      true
    } catch (error: SecurityException) {
      LocationReminders.log(this, "no GPS: $error")
      false
    } catch (error: IllegalArgumentException) {
      // No GPS on this device.
      LocationReminders.log(this, "no GPS: $error")
      false
    }
  }

  private fun stopGps() {
    if (!askingGps) return
    LocationReminders.log(this, "the fused provider speaks: leaving GPS")
    getSystemService(LocationManager::class.java).removeUpdates(gps)
    askingGps = false
  }

  override fun onLocationChanged(fix: Location) {
    // A rough one doesn't count: it can't tell the circle, so GPS still can.
    if (take(fix) && askingFused) stopGps()
  }

  /** Whether [fix] was new and usable, and so taken. */
  private fun take(fix: Location): Boolean {
    val before = last
    // What Android hands over again as it's asked anew says nothing new.
    if (before != null && fix.elapsedRealtimeNanos <= before.elapsedRealtimeNanos) return false
    val accuracy = if (fix.hasAccuracy()) fix.accuracy else null
    LocationReminders.log(this, "fix, ${accuracy ?: "?"} m, ${fix.provider}")
    if (!LocationDwell.usable(accuracy)) return false
    stillFixes = if (before == null) {
      0
    } else {
      LocationDwell.stillFixes(
        before = stillFixes,
        moved = before.distanceTo(fix),
        waited = (fix.elapsedRealtimeNanos - before.elapsedRealtimeNanos) / 1_000_000,
        asked = requested ?: 0,
      )
    }
    last = fix
    LocationReminders.seen(this, fix.latitude, fix.longitude)
    ask(next(fix))
    expectFix()
    return true
  }

  // Only the phone's location being switched off or on: fixes stop and go on.
  override fun onProviderDisabled(provider: String) = Unit

  override fun onProviderEnabled(provider: String) = Unit

  override fun onDestroy() {
    handler.removeCallbacks(silent)
    val manager = getSystemService(LocationManager::class.java)
    manager.removeUpdates(gps)
    manager.removeUpdates(this)
    running = null
    super.onDestroy()
  }

  private fun notification(): Notification {
    val notifications = getSystemService(NotificationManager::class.java)
    notifications.createNotificationChannel(
      NotificationChannel(
        NOTIFICATION_CHANNEL,
        LocationReminders.watchingChannel(this),
        NotificationManager.IMPORTANCE_MIN,
      ).apply { setShowBadge(false) },
    )
    val open = PendingIntent.getActivity(
      this,
      NOTIFICATION_ID,
      Intent(this, MainActivity::class.java).setFlags(
        Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP,
      ),
      PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
    return Notification.Builder(this, NOTIFICATION_CHANNEL)
      .setSmallIcon(R.mipmap.ic_launcher)
      .setContentTitle(LocationReminders.watchingTitle(this))
      .setOngoing(true)
      .setContentIntent(open)
      .build()
  }

  companion object {
    private const val NOTIFICATION_ID = 4712
    private const val NOTIFICATION_CHANNEL = "places_watched"

    /** The service of this process, while it runs. */
    private var running: LocationWatchService? = null

    /**
     * Brings the service in line with the plan: told of a change where it
     * runs, else started where there is something to watch. Android may
     * refuse a start with the app out of sight (a sync in the background):
     * the next time the app opens, it starts.
     */
    fun sync(context: Context) {
      running?.let {
        it.refresh()
        return
      }
      if (LocationReminders.waiting(context).isEmpty() || !LocationReminders.mayWatch(context)) return
      try {
        context.startForegroundService(Intent(context, LocationWatchService::class.java))
      } catch (error: IllegalStateException) {
        LocationReminders.log(context, "not started: $error")
      }
    }
  }
}
