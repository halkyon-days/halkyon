package one.halky.myrmex

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * What the system tells of the places watched (ADR 0033, D32): the check
 * after the phone crossed a circle, midnight, and a restart or an update,
 * after which the watching starts anew.
 */
class LocationReminderReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    when (intent.action) {
      Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
        LocationReminders.log(context, "watching anew: ${intent.action}")
        // A restart forgets alarms.
        LocationReminders.awaitDay(context)
        LocationWatchService.sync(context)
      }
      DAY -> LocationReminders.newDay(context)
      CHECK -> {
        val id = intent.getIntExtra(ID, 0)
        val watch = LocationReminders.watches(context).find { it.id == id } ?: return
        LocationReminders.check(context, watch)
      }
    }
  }

  companion object {
    const val CHECK = "one.halky.myrmex.LOCATION_CHECK"
    const val DAY = "one.halky.myrmex.LOCATION_DAY"
    const val ID = "id"
  }
}
