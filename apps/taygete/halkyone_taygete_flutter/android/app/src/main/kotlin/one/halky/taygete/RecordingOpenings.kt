package one.halky.taygete

import android.content.Intent
import io.flutter.plugin.common.EventChannel

/**
 * The recording's notification tapped (ADR 0030, D21): the app opens on the
 * recording's screen, not wherever it was. The tap is handed to the app as it
 * listens (now, or once it does, after a cold start).
 */
class RecordingOpenings {
  companion object {
    /** The extra of the notification's intent that asks for the recording. */
    const val EXTRA_OPEN_RECORDING = "one.halky.taygete.OPEN_RECORDING"
  }

  private var sink: EventChannel.EventSink? = null
  private var waiting = false

  val opened =
    object : EventChannel.StreamHandler {
      override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        if (waiting) {
          waiting = false
          events.success(null)
        }
      }

      override fun onCancel(arguments: Any?) {
        sink = null
      }
    }

  /** Takes in [intent]'s ask for the recording, if it asks. */
  fun onIntent(intent: Intent?) {
    if (intent?.getBooleanExtra(EXTRA_OPEN_RECORDING, false) != true) {
      return
    }
    // Asked once: the activity made anew with the same intent asks no more.
    intent.removeExtra(EXTRA_OPEN_RECORDING)
    sink?.success(null) ?: run { waiting = true }
  }
}
