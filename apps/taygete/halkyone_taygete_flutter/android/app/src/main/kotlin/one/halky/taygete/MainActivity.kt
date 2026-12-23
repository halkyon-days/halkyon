package one.halky.taygete

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
  /** The app's question for permissions, answered once Android has asked. */
  private var asking: Pair<List<String>, MethodChannel.Result>? = null

  /** Health Connect's side (ADR 0030, D30, D31). */
  private val health by lazy { HealthConnectBridge(this) }

  /** The Polar Loop's side (ADR 0030, D34). */
  private val loop by lazy { LoopBridge(this) }

  /** Routes' GPX files, in and out (ADR 0030, D45). */
  private val files by lazy { RouteFiles(this) }

  /** Music from Jellyfin: the network, and the tempo of what is downloaded (ADR 0030, D47). */
  private val music by lazy { MusicBridge(this) }

  /** The recording's notification tapped: the recording's screen (ADR 0030, D21). */
  private val recordingOpenings = RecordingOpenings()

  /** A suggested workout's notification tapped: the Record sheet for it (ADR 0037, D2). */
  private val movementOpenings = MovementOpenings()

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    health.onIntent(intent)
    // Not again where Android makes the activity anew with the same intent.
    if (savedInstanceState == null) files.onIntent(intent)
    recordingOpenings.onIntent(intent)
    movementOpenings.onIntent(intent)
  }

  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)
    health.onIntent(intent)
    files.onIntent(intent)
    recordingOpenings.onIntent(intent)
    movementOpenings.onIntent(intent)
  }

  @Deprecated("FlutterActivity has no result registry")
  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    if (!health.onActivityResult(requestCode, resultCode, data)) {
      @Suppress("DEPRECATION")
      super.onActivityResult(requestCode, resultCode, data)
    }
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val messenger = flutterEngine.dartExecutor.binaryMessenger
    // Secrets halkyone_app shows kept out of screenshots and recents.
    ScreenGuard.attach(this, messenger)
    SensitiveClipboard.attach(this, messenger)
    // The recording's side of the system (RecorderService).
    MethodChannel(messenger, "one.halky.taygete/recorder").setMethodCallHandler { call, result ->
      when (call.method) {
        "ask" -> ask(call.arguments<List<String>>() ?: emptyList(), result)
        "start" -> {
          RecorderService.start(
            this,
            path = call.argument<String>("path")!!,
            activity = call.argument<String>("activity")!!,
            autoPause = call.argument<String>("autoPause"),
            notice = call.argument<String>("notice")!!,
            strap = call.argument<String>("strap"),
            rower = call.argument<String>("rower"),
            loop = call.argument<String>("loop"),
            plan = call.argument<String>("plan"),
            // In a file: a route's thousands of points are more than an
            // intent carries (D45).
            route =
              call.argument<String>("route")?.let { route ->
                File(noBackupFilesDir, "route.json").apply { writeText(route) }.path
              },
            // In a file too: a library's tracks are many (D47).
            music =
              call.argument<String>("music")?.let { music ->
                File(noBackupFilesDir, "music.json").apply { writeText(music) }.path
              },
            announce = call.argument<String>("announce"),
            speedSensor = call.argument<String>("speedSensor"),
            powerMeter = call.argument<String>("powerMeter"),
            wheelMm = call.argument<Int>("wheelMm"),
          )
          result.success(null)
        }
        "lap" -> result.success(RecorderService.lap().let { null })
        "pause" -> result.success(RecorderService.pause().let { null })
        "resume" -> result.success(RecorderService.resume().let { null })
        "stop" -> result.success(RecorderService.stop().let { null })
        "show" -> result.success(RecorderService.show(call.arguments as String).let { null })
        "isRecording" -> result.success(RecorderService.isRecording())
        "position" -> position(result)
        "lastPosition" -> result.success(lastPosition())
        else -> result.notImplemented()
      }
    }
    // Heart-rate straps and rowers nearby, while their sheets look (D27, D28).
    EventChannel(messenger, "one.halky.taygete/recorder/straps")
      .setStreamHandler(DeviceScanner(this, HeartRateMeasurement.SERVICE))
    EventChannel(messenger, "one.halky.taygete/recorder/rowers")
      .setStreamHandler(DeviceScanner(this, RowerData.SERVICE, ::mayBeRower))
    EventChannel(messenger, "one.halky.taygete/recorder/speedSensors")
      .setStreamHandler(DeviceScanner(this, CscMeasurement.SERVICE))
    EventChannel(messenger, "one.halky.taygete/recorder/powerMeters")
      .setStreamHandler(DeviceScanner(this, PowerMeasurement.SERVICE))
    MethodChannel(messenger, "one.halky.taygete/health").setMethodCallHandler(health)
    EventChannel(messenger, "one.halky.taygete/health/rationale").setStreamHandler(health.rationaleRequests)
    MethodChannel(messenger, "one.halky.taygete/loop").setMethodCallHandler(loop)
    EventChannel(messenger, "one.halky.taygete/loop/state").setStreamHandler(loop.state)
    EventChannel(messenger, "one.halky.taygete/loop/search").setStreamHandler(loop.search)
    MethodChannel(messenger, "one.halky.taygete/files").setMethodCallHandler(files)
    EventChannel(messenger, "one.halky.taygete/files/opened").setStreamHandler(files.opened)
    EventChannel(messenger, "one.halky.taygete/recorder/opened")
      .setStreamHandler(recordingOpenings.opened)
    // Reminders to move and suggested workouts (ADR 0037).
    MethodChannel(messenger, "one.halky.taygete/movement").setMethodCallHandler { call, result ->
      when (call.method) {
        "available" -> result.success(MovementWorker.available(this))
        "configure" -> result.success(MovementWorker.schedule(this, call.arguments<Map<String, Any?>>()).let { null })
        else -> result.notImplemented()
      }
    }
    EventChannel(messenger, "one.halky.taygete/movement/opened").setStreamHandler(movementOpenings.opened)
    MethodChannel(messenger, "one.halky.taygete/music").setMethodCallHandler(music)
    EventChannel(messenger, "one.halky.taygete/music/fetched").setStreamHandler(music.fetched)
    EventChannel(messenger, "one.halky.taygete/recorder/lines").setStreamHandler(
      object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
          // The service writes on this thread too, so no line comes between
          // the file read back and the ones after.
          RecorderService.replay(events::success)
          RecorderService.lines = { line -> runOnUiThread { events.success(line) } }
        }

        override fun onCancel(arguments: Any?) {
          RecorderService.lines = null
        }
      },
    )
  }

  override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
    RecorderService.lines = null
    health.dispose()
    loop.dispose()
    music.close()
    super.cleanUpFlutterEngine(flutterEngine)
  }

  /**
   * Asks for the permissions [wanted] names (location, notifications,
   * activity, bluetooth) that aren't granted yet (ADR 0030, D19), and answers which are
   * granted afterwards.
   */
  private fun ask(wanted: List<String>, result: MethodChannel.Result) {
    val permissions = wanted.flatMap(::permissionsOf)
    val missing = permissions.filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
    if (missing.isEmpty() || asking != null) {
      result.success(grantedOf(wanted))
      return
    }
    asking = wanted to result
    requestPermissions(missing.toTypedArray(), RECORDER_REQUEST)
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<String>,
    grantResults: IntArray,
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    if (health.onRequestPermissionsResult(requestCode)) return
    if (requestCode != RECORDER_REQUEST) return
    asking?.let { (wanted, result) ->
      asking = null
      result.success(grantedOf(wanted))
    }
  }

  private fun grantedOf(wanted: List<String>): Map<String, Boolean> =
    wanted.associateWith { name ->
      permissionsOf(name).all { checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
    }

  /** Android's permissions behind each of the app's names; none where the system grants it by itself. */
  private fun permissionsOf(name: String): List<String> =
    when (name) {
      // Android 12 on asks for coarse with fine, and lets the person pick.
      "location" -> listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
      "notifications" ->
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
          listOf(Manifest.permission.POST_NOTIFICATIONS)
        } else {
          emptyList()
        }
      "activity" ->
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
          listOf(Manifest.permission.ACTIVITY_RECOGNITION)
        } else {
          emptyList()
        }
      // Finding and connecting to a strap (D27): nearby devices from Android
      // 12 on, declared as never for location; before, scanning needs
      // location.
      "bluetooth" ->
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
          listOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
        } else {
          listOf(Manifest.permission.ACCESS_FINE_LOCATION)
        }
      else -> emptyList()
    }

  /**
   * Where the phone is, for a route's first waypoint (ADR 0030, D44): GPS's
   * last fix where it is at most two minutes old, else a new one, waited
   * for 15 s at most; null without the location permission or a fix.
   */
  @Suppress("MissingPermission") // Checked first.
  private fun position(result: MethodChannel.Result) {
    if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
      result.success(null)
      return
    }
    val manager = getSystemService(LocationManager::class.java)
    var answered = false
    fun answer(location: Location?) {
      if (answered) return
      answered = true
      result.success(location?.let { mapOf("lat" to it.latitude, "lon" to it.longitude) })
    }
    val last = manager.getLastKnownLocation(LocationManager.GPS_PROVIDER)
    if (last != null && System.currentTimeMillis() - last.time <= FRESH_MS) {
      answer(last)
      return
    }
    if (!manager.isProviderEnabled(LocationManager.GPS_PROVIDER)) {
      answer(last)
      return
    }
    val handler = Handler(Looper.getMainLooper())
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
      val cancel = CancellationSignal()
      handler.postDelayed({
        cancel.cancel()
        answer(last)
      }, WAIT_MS)
      manager.getCurrentLocation(LocationManager.GPS_PROVIDER, cancel, mainExecutor) { answer(it ?: last) }
    } else {
      val listener = object : LocationListener {
        override fun onLocationChanged(location: Location) {
          manager.removeUpdates(this)
          answer(location)
        }
      }
      handler.postDelayed({
        manager.removeUpdates(listener)
        answer(last)
      }, WAIT_MS)
      manager.requestLocationUpdates(LocationManager.GPS_PROVIDER, 0L, 0f, listener, Looper.getMainLooper())
    }
  }

  /** Where the phone was last known to be by any provider, the newest; none without the
   * location permission, which this never asks for (ADR 0030, D63: a new route's map opens
   * there at once). */
  private fun lastPosition(): Map<String, Double>? {
    if (checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED &&
      checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) != PackageManager.PERMISSION_GRANTED
    ) {
      return null
    }
    val manager = getSystemService(LocationManager::class.java)
    val newest = manager.getProviders(true)
      .mapNotNull { manager.getLastKnownLocation(it) }
      .maxByOrNull { it.time }
    return newest?.let { mapOf("lat" to it.latitude, "lon" to it.longitude) }
  }

  private companion object {
    const val RECORDER_REQUEST = 1
    const val FRESH_MS = 120_000L
    const val WAIT_MS = 15_000L
  }
}
