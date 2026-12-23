package one.halky.halkyon

import android.Manifest
import android.app.SearchManager
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  /** The voice input app dictation opens (ADR 0038, D18). */
  private val voiceInput = VoiceInput(this)

  private var askedToNotify = false

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val messenger = flutterEngine.dartExecutor.binaryMessenger
    PomodoroService.appBack()
    // No study session runs as the app starts: one the app was killed in
    // gives the quiet it kept back.
    Quiet.restore(this, Quiet.STUDYING)
    ScreenGuard.attach(this, messenger)
    SensitiveClipboard.attach(this, messenger)
    voiceInput.attach(messenger)
    // A question searched with the device's own web search (its default
    // browser or search app answers ACTION_WEB_SEARCH); false where none does,
    // and the app opens a search engine's address instead.
    MethodChannel(messenger, "one.halky.halkyon/search").setMethodCallHandler { call, result ->
      when (call.method) {
        "webSearch" -> {
          val search = Intent(Intent.ACTION_WEB_SEARCH)
            .putExtra(SearchManager.QUERY, call.arguments as String)
          try {
            startActivity(search)
            result.success(true)
          } catch (_: ActivityNotFoundException) {
            result.success(false)
          }
        }
        else -> result.notImplemented()
      }
    }
    // The Pomodoro timer's side of the system (PomodoroService).
    MethodChannel(messenger, "one.halky.halkyon/pomodoro").setMethodCallHandler { call, result ->
      when (call.method) {
        "show" -> {
          askToNotify()
          PomodoroService.show(this, call.arguments as String)
          result.success(null)
        }
        "clear" -> {
          PomodoroService.clear(this)
          result.success(null)
        }
        "takeStoppedOutside" -> result.success(PomodoroService.takeStoppedOutside(this))
        "keepQuietWhileStudying" -> {
          if (call.arguments == true) Quiet.on(this, Quiet.STUDYING) else Quiet.restore(this, Quiet.STUDYING)
          result.success(null)
        }
        "mayKeepQuiet" -> {
          val allowed = Quiet.allowed(this)
          if (!allowed && call.arguments == true) {
            startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
          }
          result.success(allowed)
        }
        else -> result.notImplemented()
      }
    }
    EventChannel(messenger, "one.halky.halkyon/pomodoro/buttons").setStreamHandler(
      object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
          PomodoroService.buttons = { button -> runOnUiThread { events.success(button) } }
        }

        override fun onCancel(arguments: Any?) {
          PomodoroService.buttons = null
        }
      },
    )
  }

  override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
    PomodoroService.buttons = null
    PomodoroService.appGone()
    super.cleanUpFlutterEngine(flutterEngine)
  }

  /** Asks once per launch for leave to notify (Android 13 on), which the timer needs. */
  private fun askToNotify() {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
      !askedToNotify &&
      checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
    ) {
      askedToNotify = true
      requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFY_REQUEST)
    }
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<String>,
    grantResults: IntArray,
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    // The timer's notification was posted while Android asked, and showed
    // nowhere: now it may.
    if (requestCode == NOTIFY_REQUEST &&
      grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
    ) {
      PomodoroService.showAgain()
    }
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    if (!voiceInput.onActivityResult(requestCode, resultCode, data)) {
      super.onActivityResult(requestCode, resultCode, data)
    }
  }

  private companion object {
    const val NOTIFY_REQUEST = 1
  }
}
