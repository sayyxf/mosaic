package com.sayyaf.mosaic

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "mosaic/alarms"

    // Pending picker results (single-file SAF / system tone picker).
    private var pendingToneResult: MethodChannel.Result? = null
    private var pendingFileResult: MethodChannel.Result? = null

    companion object {
        private const val REQ_NOTIFICATIONS = 1001
        private const val REQ_SYSTEM_TONE = 1002
        private const val REQ_AUDIO_FILE = 1003
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "localTimezoneId" ->
                        result.success(java.util.TimeZone.getDefault().id)
                    "canScheduleExact" ->
                        result.success(AlarmScheduler.canScheduleExact(this))
                    "notificationsEnabled" ->
                        result.success(
                            NotificationManagerCompat.from(this).areNotificationsEnabled()
                        )
                    "openExactAlarmSettings" -> {
                        val i = Intent(
                            Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                            Uri.parse("package:$packageName"),
                        )
                        startActivity(i)
                        result.success(null)
                    }
                    "openNotificationSettings" -> {
                        val i = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                            putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        }
                        startActivity(i)
                        result.success(null)
                    }
                    "openAppSettings" -> {
                        val i = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName"),
                        )
                        startActivity(i)
                        result.success(null)
                    }
                    "requestNotifications" -> {
                        if (Build.VERSION.SDK_INT >= 33 &&
                            ContextCompat.checkSelfPermission(
                                this, Manifest.permission.POST_NOTIFICATIONS
                            ) != PackageManager.PERMISSION_GRANTED
                        ) {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_NOTIFICATIONS,
                            )
                        }
                        result.success(null)
                    }
                    "pickSystemTone" -> {
                        pendingToneResult?.error("busy", "Picker already open", null)
                        pendingToneResult = result
                        val picker = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                            putExtra(
                                RingtoneManager.EXTRA_RINGTONE_TYPE,
                                RingtoneManager.TYPE_ALARM,
                            )
                            putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Alarm tone")
                            putExtra(
                                RingtoneManager.EXTRA_RINGTONE_EXISTING_URI,
                                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM),
                            )
                        }
                        startActivityForResult(picker, REQ_SYSTEM_TONE)
                    }
                    "pickCustomToneFile" -> {
                        pendingFileResult?.error("busy", "Picker already open", null)
                        pendingFileResult = result
                        val picker = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/*"
                        }
                        startActivityForResult(picker, REQ_AUDIO_FILE)
                    }
                    "scheduleAlarm" -> {
                        AlarmScheduler.schedule(
                            this,
                            call.argument<Int>("id") ?: 0,
                            call.argument<Number>("triggerAtMillis")?.toLong() ?: 0L,
                            call.argument<String>("prayer") ?: "fajr",
                            call.argument<String>("toneUri") ?: "tone_gentle",
                            call.argument<String>("toneType") ?: "bundled",
                            call.argument<Boolean>("vibrate") ?: true,
                        )
                        result.success(null)
                    }
                    "cancelAlarm" -> {
                        AlarmScheduler.cancel(this, call.argument<Int>("id") ?: 0)
                        result.success(null)
                    }
                    "saveScheduleMirror" -> {
                        getSharedPreferences(AlarmScheduler.PREFS, MODE_PRIVATE)
                            .edit()
                            .putString(
                                AlarmScheduler.KEY_SCHEDULE_JSON,
                                call.argument<String>("json"),
                            )
                            .apply()
                        result.success(null)
                    }
                    "testTone" -> {
                        val i = Intent(this, AlarmService::class.java).apply {
                            action = AlarmService.ACTION_TEST
                            putExtra("toneUri", call.argument<String>("toneUri") ?: "tone_gentle")
                            putExtra("toneType", call.argument<String>("toneType") ?: "bundled")
                            putExtra("vibrate", call.argument<Boolean>("vibrate") ?: true)
                            putExtra("prayer", "test")
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(i)
                        } else {
                            startService(i)
                        }
                        result.success(null)
                    }
                    "stopTone" -> {
                        val i = Intent(this, AlarmService::class.java).apply {
                            action = AlarmService.ACTION_STOP
                        }
                        startService(i)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQ_SYSTEM_TONE -> {
                val r = pendingToneResult ?: return
                pendingToneResult = null
                if (resultCode == Activity.RESULT_OK) {
                    val uri: Uri? = data?.getParcelableExtra(
                        RingtoneManager.EXTRA_RINGTONE_PICKED_URI
                    )
                    r.success(uri?.toString())
                } else {
                    r.success(null)
                }
            }
            REQ_AUDIO_FILE -> {
                val r = pendingFileResult ?: return
                pendingFileResult = null
                if (resultCode == Activity.RESULT_OK) {
                    val uri: Uri? = data?.data
                    r.success(uri?.let { copyIntoAppStorage(it) })
                } else {
                    r.success(null)
                }
            }
        }
    }

    /** Copies a SAF-picked audio file into app storage, so the alarm keeps
     *  working even if the original file is later deleted/moved. */
    private fun copyIntoAppStorage(uri: Uri): String? {
        return try {
            val dir = File(filesDir, "tones").apply { mkdirs() }
            val mime = contentResolver.getType(uri) ?: "audio/*"
            val ext = mime.substringAfter("/", "mp3")
                .substringBefore(";").ifBlank { "mp3" }
            val dest = File(dir, "custom_${System.currentTimeMillis()}.$ext")
            contentResolver.openInputStream(uri)?.use { input ->
                dest.outputStream().use { output -> input.copyTo(output) }
            } ?: return null
            dest.absolutePath
        } catch (_: Exception) {
            null
        }
    }
}
