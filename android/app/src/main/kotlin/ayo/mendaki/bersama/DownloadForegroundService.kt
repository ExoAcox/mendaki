package ayo.mendaki.bersama

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel

class DownloadForegroundService : Service() {
    companion object {
        const val CHANNEL_ID = "mountain_download_channel"
        const val NOTIF_ID = 90001
        const val ACTION_CANCEL_DOWNLOAD = "ayo.mendaki.bersama.ACTION_CANCEL_DOWNLOAD"
        const val EXTRA_TITLE = "title"
        const val EXTRA_BODY = "body"
        const val EXTRA_PROGRESS = "progress"
        const val EXTRA_INDETERMINATE = "indeterminate"
        const val EXTRA_ACTION_ID = "actionId"
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_CANCEL_DOWNLOAD) {
            val actionId = intent.getStringExtra(EXTRA_ACTION_ID) ?: ""
            val engine = FlutterEngineCache.getInstance().get(MainActivity.ENGINE_ID)
            if (engine != null) {
                MethodChannel(
                    engine.dartExecutor.binaryMessenger,
                    MainActivity.DOWNLOAD_FG_CHANNEL
                ).invokeMethod("cancelDownload", mapOf("actionId" to actionId))
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
            stopSelf()
            return START_NOT_STICKY
        }

        val title = intent?.getStringExtra(EXTRA_TITLE) ?: "Mengunduh data gunung..."
        val body = intent?.getStringExtra(EXTRA_BODY) ?: "Unduhan berjalan di latar belakang..."
        val progress = intent?.getIntExtra(EXTRA_PROGRESS, 0) ?: 0
        val indeterminate = intent?.getBooleanExtra(EXTRA_INDETERMINATE, true) ?: true
        val actionId = intent?.getStringExtra(EXTRA_ACTION_ID) ?: ""

        ensureChannel()
        val notification = buildNotification(title, body, progress, indeterminate, actionId)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIF_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            )
        } else {
            startForeground(NOTIF_ID, notification)
        }
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Keep foreground service running when the user swipes the app from Recents.
        super.onTaskRemoved(rootIntent)
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Unduhan Peta & GPX",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Menampilkan progress unduhan data GPX dan map offline"
                    setSound(null, null)
                    enableVibration(false)
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun buildNotification(
        title: String,
        body: String,
        progress: Int,
        indeterminate: Boolean,
        actionId: String
    ): Notification {
        val cancelIntent = Intent(this, DownloadForegroundService::class.java).apply {
            action = ACTION_CANCEL_DOWNLOAD
            putExtra(EXTRA_ACTION_ID, actionId)
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        val cancelPendingIntent = PendingIntent.getService(
            this,
            0,
            cancelIntent,
            pendingFlags
        )

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(body)
            .setSmallIcon(R.drawable.ic_notification)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .addAction(0, "Batal", cancelPendingIntent)

        if (indeterminate) {
            builder.setProgress(100, 0, true)
        } else {
            builder.setProgress(100, progress.coerceIn(0, 100), false)
        }

        return builder.build()
    }
}
