package one.halky.halkyon

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Build
import android.os.PersistableBundle
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Copies an authenticator's key for halkyone_app's PlatformSecretClipboard,
 * marked sensitive (ClipDescription.EXTRA_IS_SENSITIVE, read by the system
 * from Android 13 on and by Gboard before it), so it shows no preview and
 * stays out of clipboard histories; and empties the clipboard again if it
 * still holds the key, which Android lets an app read only while in front.
 */
object SensitiveClipboard {
  private const val IS_SENSITIVE = "android.content.extra.IS_SENSITIVE"

  fun attach(context: Context, messenger: BinaryMessenger) {
    val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    MethodChannel(messenger, "one.halky/clipboard").setMethodCallHandler { call, result ->
      when (call.method) {
        "copySensitive" -> {
          val clip = ClipData.newPlainText("", call.arguments as String)
          clip.description.extras = PersistableBundle().apply { putBoolean(IS_SENSITIVE, true) }
          clipboard.setPrimaryClip(clip)
          result.success(null)
        }
        "clearIf" -> {
          val held = clipboard.primaryClip?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.text
          if (held?.toString() == call.arguments as String) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
              clipboard.clearPrimaryClip()
            } else {
              clipboard.setPrimaryClip(ClipData.newPlainText("", ""))
            }
          }
          result.success(null)
        }
        else -> result.notImplemented()
      }
    }
  }
}
