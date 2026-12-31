package com.sayyaf.mosaic

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray

/**
 * Shared exact-alarm scheduling used by MainActivity, AlarmReceiver and
 * BootReceiver. PendingIntent request codes are the Dart stable ids, so
 * re-scheduling the same prayer/day overwrites instead of duplicating.
 */
object AlarmScheduler {
    const val ACTION_ALARM = "com.sayyaf.mosaic.ALARM"
    const val PREFS = "mosaic_alarms"
    const val KEY_SCHEDULE_JSON = "schedule_json"

    fun pendingIntent(
        context: Context,
        id: Int,
        prayer: String,
        toneUri: String,
        toneType: String,
        vibrate: Boolean,
    ): PendingIntent {
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            action = ACTION_ALARM
            putExtra("id", id)
            putExtra("prayer", prayer)
            putExtra("toneUri", toneUri)
            putExtra("toneType", toneType)
            putExtra("vibrate", vibrate)
        }
        return PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun canScheduleExact(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return am.canScheduleExactAlarms()
    }

    fun schedule(
        context: Context,
        id: Int,
        triggerAtMillis: Long,
        prayer: String,
        toneUri: String,
        toneType: String,
        vibrate: Boolean,
    ) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = pendingIntent(context, id, prayer, toneUri, toneType, vibrate)
        try {
            if (canScheduleExact(context)) {
                am.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP, triggerAtMillis, pi
                )
            } else {
                // Fallback only: exact permission denied (shown in UI card).
                am.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP, triggerAtMillis, pi
                )
            }
        } catch (_: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
        }
    }

    fun cancel(context: Context, id: Int) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        // Any extras are ignored when matching a PendingIntent by request code.
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            action = ACTION_ALARM
        }
        val pi = PendingIntent.getBroadcast(
            context, id, intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        ) ?: return
        am.cancel(pi)
        pi.cancel()
    }

    /** Re-schedules every future alarm from the Dart-written mirror. */
    fun rescheduleFromMirror(context: Context) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val json = prefs.getString(KEY_SCHEDULE_JSON, null) ?: return
        val now = System.currentTimeMillis()
        try {
            val arr = JSONArray(json)
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                val at = o.optLong("triggerAtMillis", 0L)
                if (at <= now) continue
                schedule(
                    context,
                    o.getInt("id"),
                    at,
                    o.optString("prayer", "fajr"),
                    o.optString("toneUri", "tone_gentle"),
                    o.optString("toneType", "bundled"),
                    o.optBoolean("vibrate", true),
                )
            }
        } catch (_: Exception) {
            // Corrupt mirror: alarms simply need an app-open refresh.
        }
    }
}
