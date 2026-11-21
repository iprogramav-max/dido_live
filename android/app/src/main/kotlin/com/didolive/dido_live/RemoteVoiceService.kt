package com.didolive.dido_live

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder

class RemoteVoiceService : Service() {
    companion object {
        const val ACTION_START = "com.didolive.dido_live.REMOTE_VOICE_START"
        const val ACTION_PTT_DOWN = "com.didolive.dido_live.REMOTE_PTT_DOWN"
        const val ACTION_PTT_UP = "com.didolive.dido_live.REMOTE_PTT_UP"
        const val ACTION_DISCONNECT = "com.didolive.dido_live.REMOTE_VOICE_DISCONNECT"
        const val EVENT_ACTION = "com.didolive.dido_live.REMOTE_VOICE_EVENT"
        const val EXTRA_EVENT = "event"

        private const val CHANNEL_ID = "remote_voice"
        private const val NOTIFICATION_ID = 42032

        fun start(context: Context) {
            val intent = Intent(context, RemoteVoiceService::class.java)
                .setAction(ACTION_START)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, RemoteVoiceService::class.java))
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_DISCONNECT) {
            emitEvent("remote_disconnect")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
            stopSelf(startId)
            return START_NOT_STICKY
        }
        if (intent?.action == ACTION_PTT_DOWN || intent?.action == ACTION_PTT_UP) {
            emitEvent(
                if (intent.action == ACTION_PTT_DOWN) {
                    "remote_ptt_down"
                } else {
                    "remote_ptt_up"
                },
            )
        }
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            var serviceTypes = ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                checkSelfPermission(android.Manifest.permission.BLUETOOTH_CONNECT) ==
                PackageManager.PERMISSION_GRANTED
            ) {
                serviceTypes = serviceTypes or ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
            }
            startForeground(NOTIFICATION_ID, notification, serviceTypes)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_NOT_STICKY
    }

    private fun emitEvent(event: String) {
        sendBroadcast(
            Intent(EVENT_ACTION)
                .setPackage(packageName)
                .putExtra(EXTRA_EVENT, event),
        )
    }

    private fun buildNotification(): Notification {
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "PTT remoto activo",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Mantiene Dido Live conectado en segundo plano"
                    setShowBadge(false)
                },
            )
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentTitle("Dido Live conectado")
            .setContentText("PTT disponible · usa Hablar/Soltar desde esta notificación")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .addAction(action("Hablar", ACTION_PTT_DOWN, 1))
            .addAction(action("Soltar", ACTION_PTT_UP, 2))
            .addAction(action("Desconectar", ACTION_DISCONNECT, 3))
            .build()
    }

    private fun action(title: String, action: String, requestCode: Int): Notification.Action {
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_IMMUTABLE
            } else {
                0
            }
        val intent = Intent(this, RemoteVoiceService::class.java).setAction(action)
        val pendingIntent = PendingIntent.getService(this, requestCode, intent, flags)
        return Notification.Action.Builder(
            android.R.drawable.ic_btn_speak_now,
            title,
            pendingIntent,
        ).build()
    }
}
