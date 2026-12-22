package org.klaku.connect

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
import android.provider.Settings
import android.util.Log

/** Runs Klaku Connect's service for as long as the phone is on: the
 *  device's identity and its connections to the devices paired with it,
 *  which every Klaku app reaches through the socket the service opens.
 *  A foreground service of the connected-device type, which has no daily
 *  limit. */
class ConnectService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION, notification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
        } else {
            startForeground(NOTIFICATION, notification())
        }
        Native.use(this)
        val failed = Native.start(applicationContext, "${filesDir.path}/connect", deviceName())
        if (failed != null) Log.e("klaku-connect", "the service did not start: $failed")
        return START_STICKY
    }

    override fun onDestroy() {
        Native.stop()
        super.onDestroy()
    }

    /** What the phone is called in its settings, or its model. */
    private fun deviceName(): String =
        Settings.Global.getString(contentResolver, Settings.Global.DEVICE_NAME) ?: Build.MODEL

    private fun notification(): Notification {
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, "Connected to your devices", NotificationManager.IMPORTANCE_MIN),
        )
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, CHANNEL)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Klaku Connect")
            .setContentText("Reachable by your paired devices")
            .setContentIntent(open)
            .setOngoing(true)
            .build()
    }

    companion object {
        private const val CHANNEL = "connect"
        private const val NOTIFICATION = 1

        fun start(context: Context) {
            context.startForegroundService(Intent(context, ConnectService::class.java))
        }
    }
}
