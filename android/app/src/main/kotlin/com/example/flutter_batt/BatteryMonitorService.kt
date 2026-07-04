package com.example.flutter_batt

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.IBinder

class BatteryMonitorService : Service() {

    private var batteryReceiver: BroadcastReceiver? = null
    private var lastCycleCount: Int = -1

    companion object {
        const val CHANNEL_ID = "battery_monitor"
        const val NOTIFICATION_ID = 1001
        const val PREF_KEY = "background_monitor_enabled"

        fun start(context: Context) {
            val intent = Intent(context, BatteryMonitorService::class.java)
            context.startForegroundService(intent)
        }

        fun stop(context: Context) {
            val intent = Intent(context, BatteryMonitorService::class.java)
            context.stopService(intent)
        }

        fun isEnabled(context: Context): Boolean {
            val prefs = context.getSharedPreferences("BattSettings", Context.MODE_PRIVATE)
            return prefs.getBoolean(PREF_KEY, false)
        }

        fun setEnabled(context: Context, enabled: Boolean) {
            val prefs = context.getSharedPreferences("BattSettings", Context.MODE_PRIVATE)
            prefs.edit().putBoolean(PREF_KEY, enabled).apply()
            if (enabled) {
                start(context)
            } else {
                stop(context)
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, buildNotification("Monitoring battery cycles..."))
        registerBatteryReceiver()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        batteryReceiver?.let {
            try { unregisterReceiver(it) } catch (_: Exception) {}
        }
        batteryReceiver = null
        super.onDestroy()
    }

    private fun registerBatteryReceiver() {
        batteryReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent == null) return

                val cycleCount = intent.getIntExtra("android.os.extra.CYCLE_COUNT", -1)
                val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
                val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
                val batteryLevel = if (level >= 0 && scale > 0) (level * 100 / scale) else -1

                // Save to SharedPreferences for widget
                val prefs = getSharedPreferences("HomeWidgetPreferences", MODE_PRIVATE)
                prefs.edit().putInt("cycle_count", cycleCount).apply()

                // Update widgets only when cycle count changes (avoids unnecessary updates)
                if (cycleCount != lastCycleCount) {
                    lastCycleCount = cycleCount
                    BatteryCycleWidget.updateAllWidgets(applicationContext)
                    BatteryCycleWidgetSmall.updateAllWidgets(applicationContext)
                }

                // Update notification with current info
                val cycleText = if (cycleCount >= 0) "$cycleCount cycles" else "Waiting for data..."
                val nm = getSystemService(NotificationManager::class.java)
                nm.notify(NOTIFICATION_ID, buildNotification("$batteryLevel% · $cycleText"))
            }
        }
        registerReceiver(
            batteryReceiver,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        )
    }

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Battery Monitor",
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "Monitors battery to keep widget updated"
            setShowBadge(false)
        }
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(channel)
    }

    private fun buildNotification(text: String): Notification {
        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_charging)
            .setContentTitle("Batt")
            .setContentText(text)
            .setOngoing(true)
            .setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
            .build()
    }
}
