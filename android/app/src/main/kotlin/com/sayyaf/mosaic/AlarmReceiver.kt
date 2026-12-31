package com.sayyaf.mosaic

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

/** Exact-alarm receiver: starts the ringing foreground service and lays
 *  down a safety-net alarm for tomorrow (+24h, id+10; Dart overwrites it
 *  with the exact calculated time next time the app refreshes schedules).
 *  Minor DST drift on the safety net is corrected on next app open. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("id", 0)
        val prayer = intent.getStringExtra("prayer") ?: "fajr"
        val toneUri = intent.getStringExtra("toneUri") ?: "tone_gentle"
        val toneType = intent.getStringExtra("toneType") ?: "bundled"
        val vibrate = intent.getBooleanExtra("vibrate", true)

        val serviceIntent = Intent(context, AlarmService::class.java).apply {
            action = AlarmService.ACTION_RING
            putExtra("id", id)
            putExtra("prayer", prayer)
            putExtra("toneUri", toneUri)
            putExtra("toneType", toneType)
            putExtra("vibrate", vibrate)
        }
        // Exact alarms are exempt from background-start restrictions.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }

        // Safety net for tomorrow (same prayer, next stable id).
        val tomorrowAt = System.currentTimeMillis() + 24L * 60 * 60 * 1000
        AlarmScheduler.schedule(
            context, id + 10, tomorrowAt, prayer, toneUri, toneType, vibrate
        )
    }
}
