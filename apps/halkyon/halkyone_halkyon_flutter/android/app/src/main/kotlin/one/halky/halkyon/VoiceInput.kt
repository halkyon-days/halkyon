package one.halky.halkyon

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.speech.RecognizerIntent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The device's voice input app for halkyone_app's ChannelVoiceInputApp
 * (Halkyon Meditate's ADR 0038, D18): whichever app handles
 * ACTION_RECOGNIZE_SPEECH (FUTO Voice Input, Google's) opens over the app,
 * records and returns text alone, so this app asks for no microphone.
 * `installed` says whether one is (the manifest's <queries> lets Android 11
 * on show it); `listen` opens it and answers once it is closed: its first
 * result, empty where cancelled, an error where it couldn't be opened. The
 * activity hands its results to [onActivityResult].
 */
class VoiceInput(private val activity: Activity) {
  private var pending: MethodChannel.Result? = null

  fun attach(messenger: BinaryMessenger) {
    MethodChannel(messenger, "one.halky/voice_input").setMethodCallHandler { call, result ->
      when (call.method) {
        "installed" -> result.success(installed())
        "listen" -> {
          if (pending != null) {
            result.error("busy", "The voice input app is open already", null)
            return@setMethodCallHandler
          }
          val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
          call.argument<String>("language")?.let { intent.putExtra(RecognizerIntent.EXTRA_LANGUAGE, it) }
          call.argument<String>("prompt")?.let { intent.putExtra(RecognizerIntent.EXTRA_PROMPT, it) }
          try {
            pending = result
            activity.startActivityForResult(intent, REQUEST)
          } catch (error: ActivityNotFoundException) {
            pending = null
            result.error("noApp", error.message, null)
          } catch (error: SecurityException) {
            pending = null
            result.error("refused", error.message, null)
          }
        }
        else -> result.notImplemented()
      }
    }
  }

  private fun installed(): Boolean {
    val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
    val packages = activity.packageManager
    val found = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      packages.queryIntentActivities(intent, PackageManager.ResolveInfoFlags.of(0))
    } else {
      @Suppress("DEPRECATION")
      packages.queryIntentActivities(intent, 0)
    }
    return found.isNotEmpty()
  }

  /** Whether [requestCode] was the voice input app's, its text handed on. */
  fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
    if (requestCode != REQUEST) return false
    val result = pending ?: return true
    pending = null
    val text = if (resultCode == Activity.RESULT_OK) {
      data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
    } else {
      null
    }
    result.success(text ?: "")
    return true
  }

  private companion object {
    /** Any number the app's other activity results don't use. */
    const val REQUEST = 0x766f
  }
}
