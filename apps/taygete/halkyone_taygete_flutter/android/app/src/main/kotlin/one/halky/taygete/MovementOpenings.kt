package one.halky.taygete

import android.content.Intent
import io.flutter.plugin.common.EventChannel

/**
 * A suggested workout's notification tapped (ADR 0037, D2): the app opens the
 * Record sheet for its activity. The tap is handed to the app as it listens
 * (now, or once it does, after a cold start).
 */
class MovementOpenings {
  private var sink: EventChannel.EventSink? = null
  private var waiting: String? = null

  val opened =
    object : EventChannel.StreamHandler {
      override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        waiting?.let {
          waiting = null
          events.success(it)
        }
      }

      override fun onCancel(arguments: Any?) {
        sink = null
      }
    }

  /** Takes in [intent]'s suggested activity, if it has one. */
  fun onIntent(intent: Intent?) {
    val activity = intent?.getStringExtra(MovementWorker.EXTRA_SUGGESTED) ?: return
    // Asked once: the activity made anew with the same intent asks no more.
    intent.removeExtra(MovementWorker.EXTRA_SUGGESTED)
    sink?.success(activity) ?: run { waiting = activity }
  }
}
