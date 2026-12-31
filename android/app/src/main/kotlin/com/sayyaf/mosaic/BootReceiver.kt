package com.sayyaf.mosaic

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Reschedules all pending prayer alarms after reboot, app update,
 *  timezone change and date change, from the Dart-written mirror in
 *  SharedPreferences (no Dart engine needed at boot). */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_DATE_CHANGED,
            -> AlarmScheduler.rescheduleFromMirror(context)
        }
    }
}
