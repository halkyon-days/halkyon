package one.halky.myrmex

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
  /** The voice input app dictation opens (ADR 0038, D18). */
  private val voiceInput = VoiceInput(this)

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    // Secrets halkyone_app shows kept out of screenshots and recents.
    ScreenGuard.attach(this, flutterEngine.dartExecutor.binaryMessenger)
    SensitiveClipboard.attach(this, flutterEngine.dartExecutor.binaryMessenger)
    voiceInput.attach(flutterEngine.dartExecutor.binaryMessenger)
    LocationReminders.attach(this, flutterEngine.dartExecutor.binaryMessenger)
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<String>,
    grantResults: IntArray,
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    LocationReminders.onPermissionResult(this, requestCode)
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    if (!voiceInput.onActivityResult(requestCode, resultCode, data)) {
      super.onActivityResult(requestCode, resultCode, data)
    }
  }
}
