package com.sayyaf.mosaic

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat

/**
 * Foreground service (mediaPlayback) that plays the prayer tone through
 * the ALARM audio stream, so it sounds even when the phone is on silent.
 * The channel intentionally has NO sound set: Android 8+ cannot change a
 * channel sound later, so the service plays the tone itself.
 */
class AlarmService : Service() {
    companion object {
        const val ACTION_RING = "com.sayyaf.mosaic.RING"
        const val ACTION_STOP = "com.sayyaf.mosaic.STOP"
        const val ACTION_SNOOZE = "com.sayyaf.mosaic.SNOOZE"
        const val ACTION_TEST = "com.sayyaf.mosaic.TEST"
        private const val CHANNEL_ID = "prayer_alarms"
        private const val NOTIF_ID = 9001
    }

    private var player: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopPlayback()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_SNOOZE -> {
                val id = intent.getIntExtra("id", 0)
                val snoozeMin = intent.getIntExtra("snoozeMinutes", 10)
                val at = System.currentTimeMillis() + snoozeMin * 60_000L
                AlarmScheduler.schedule(
                    this, id, at,
                    intent.getStringExtra("prayer") ?: "fajr",
                    intent.getStringExtra("toneUri") ?: "tone_gentle",
                    intent.getStringExtra("toneType") ?: "bundled",
                    intent.getBooleanExtra("vibrate", true),
                )
                stopPlayback()
                stopSelf()
                return START_NOT_STICKY
            }
            else -> {
                startRinging(intent)
                if (intent?.action == ACTION_TEST) {
                    handler.postDelayed({ stopPlayback(); stopSelf() }, 5_000)
                }
                return START_NOT_STICKY
            }
        }
    }

    private fun startRinging(intent: Intent?) {
        val prayer = intent?.getStringExtra("prayer") ?: "fajr"
        val toneUri = intent?.getStringExtra("toneUri") ?: "tone_gentle"
        val toneType = intent?.getStringExtra("toneType") ?: "bundled"
        val vibrate = intent?.getBooleanExtra("vibrate", true) ?: true
        val id = intent?.getIntExtra("id", 0) ?: 0
        val snoozeMin = intent?.getIntExtra("snoozeMinutes", 10) ?: 10

        acquireWakeLock()
        startForegroundWithNotification(prayer, id, toneUri, toneType, vibrate, snoozeMin)
        playTone(toneUri, toneType)
        if (vibrate) startVibration()
    }

    private fun startForegroundWithNotification(
        prayer: String, id: Int, toneUri: String, toneType: String,
        vibrate: Boolean, snoozeMin: Int,
    ) {
        val nm = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            CHANNEL_ID, "Prayer alarms", NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Prayer alarm sounds (played by Mosaic, not this channel)"
            setSound(null, null) // Sound is played by the service itself.
            enableVibration(false)
        }
        nm.createNotificationChannel(channel)

        val openApp = PendingIntent.getActivity(
            this, 7001,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        fun serviceAction(action: String, code: Int): PendingIntent {
            val i = Intent(this, AlarmService::class.java).apply {
                this.action = action
                putExtra("id", id)
                putExtra("prayer", prayer)
                putExtra("toneUri", toneUri)
                putExtra("toneType", toneType)
                putExtra("vibrate", vibrate)
                putExtra("snoozeMinutes", snoozeMin)
            }
            return PendingIntent.getService(
                this, code, i,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("Mosaic — ${prayer.replaceFirstChar { it.uppercase() }}")
            .setContentText("Prayer time")
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(openApp)
            .addAction(0, "Stop", serviceAction(ACTION_STOP, 7002))
            .addAction(0, "Snooze $snoozeMin min", serviceAction(ACTION_SNOOZE, 7003))

        // Optional full-screen intent (lock-screen alarm screen = the app).
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            if (nm.canUseFullScreenIntent()) {
                builder.setFullScreenIntent(openApp, true)
            }
        } else {
            builder.setFullScreenIntent(openApp, true)
        }

        val notification: Notification = builder.build()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIF_ID, notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(NOTIF_ID, notification)
        }
    }

    private fun playTone(toneUri: String, toneType: String) {
        stopPlayerOnly()
        val mp = MediaPlayer().apply {
            setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            isLooping = true
        }
        try {
            when (toneType) {
                "system" -> mp.setDataSource(applicationContext, Uri.parse(toneUri))
                "custom" -> mp.setDataSource(toneUri) // copied into app storage by SAF picker
                else -> setBundledSource(mp, toneUri)
            }
            mp.prepare()
            mp.start()
        } catch (_: Exception) {
            try {
                mp.reset()
                setBundledSource(mp, "tone_gentle")
                mp.prepare()
                mp.start()
            } catch (_: Exception) {
                // No tone available: vibration + notification still fire.
            }
        }
        player = mp
    }

    private fun setBundledSource(mp: MediaPlayer, name: String) {
        val resId = resources.getIdentifier(name, "raw", packageName)
        val id = if (resId != 0) resId else R.raw.tone_gentle
        val afd = resources.openRawResourceFd(id)
        afd.use { mp.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
    }

    private fun startVibration() {
        val v: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)
                ?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        vibrator = v
        try {
            v?.vibrate(
                VibrationEffect.createWaveform(longArrayOf(0, 500, 300, 500), 0)
            )
        } catch (_: Exception) {
        }
    }

    private fun acquireWakeLock() {
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK, "mosaic:alarm"
            ).apply { acquire(60_000L) }
        } catch (_: Exception) {
        }
    }

    private fun stopPlayerOnly() {
        try {
            player?.stop()
        } catch (_: Exception) {
        }
        player?.release()
        player = null
    }

    private fun stopPlayback() {
        stopPlayerOnly()
        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
        } catch (_: Exception) {
        }
        wakeLock = null
    }

    override fun onDestroy() {
        stopPlayback()
        super.onDestroy()
    }
}
