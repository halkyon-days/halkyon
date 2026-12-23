package one.halky.halkyon

import android.app.Activity
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Keeps the window's content out of screenshots, screen recordings and the
 * recents view (FLAG_SECURE) while halkyone_app shows something secret: the
 * recovery phrase, recovery codes, an authenticator's key. Its SecretScreen
 * holds as each shows and releases as it goes; counted, as several may show
 * at once.
 */
object ScreenGuard {
  fun attach(activity: Activity, messenger: BinaryMessenger) {
    var holds = 0
    MethodChannel(messenger, "one.halky/screen_guard").setMethodCallHandler { call, result ->
      when (call.method) {
        "hold" -> {
          holds++
          activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
          result.success(null)
        }
        "release" -> {
          holds = maxOf(0, holds - 1)
          if (holds == 0) {
            activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
          }
          result.success(null)
        }
        else -> result.notImplemented()
      }
    }
  }
}
