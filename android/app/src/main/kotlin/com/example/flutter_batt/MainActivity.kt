package com.example.flutter_batt

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val METHOD_CHANNEL = "com.example.flutter_batt/battery"
    private val EVENT_CHANNEL = "com.example.flutter_batt/battery_stream"

    private var batteryReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Auto-start service if it was previously enabled
        if (BatteryMonitorService.isEnabled(this)) {
            BatteryMonitorService.start(this)
        }

        // Method channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCycleCount" -> {
                        val data = readBatteryData()
                        result.success(data["cycleCount"])
                    }
                    "getBatteryLevel" -> {
                        val data = readBatteryData()
                        result.success(data["batteryLevel"])
                    }
                    "getChargingStatus" -> {
                        val data = readBatteryData()
                        result.success(data["isCharging"])
                    }
                    "syncWidgetData" -> {
                        val data = readBatteryData()
                        val prefs = getSharedPreferences("HomeWidgetPreferences", MODE_PRIVATE)
                        prefs.edit().putInt("cycle_count", data["cycleCount"] as Int).apply()
                        BatteryCycleWidget.updateAllWidgets(applicationContext)
                        result.success(true)
                    }
                    "isBackgroundMonitorEnabled" -> {
                        result.success(BatteryMonitorService.isEnabled(this))
                    }
                    "setBackgroundMonitorEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        BatteryMonitorService.setEnabled(this, enabled)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        // Streaming event channel for real-time battery updates
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    batteryReceiver = object : BroadcastReceiver() {
                        override fun onReceive(context: Context?, intent: Intent?) {
                            if (intent == null) return
                            val data = readBatteryDataFromIntent(intent)
                            events?.success(data)

                            // Sync to widget
                            val prefs = getSharedPreferences("HomeWidgetPreferences", MODE_PRIVATE)
                            prefs.edit().putInt("cycle_count", data["cycleCount"] as Int).apply()
                            BatteryCycleWidget.updateAllWidgets(applicationContext)
                        }
                    }
                    registerReceiver(
                        batteryReceiver,
                        IntentFilter(Intent.ACTION_BATTERY_CHANGED)
                    )
                }

                override fun onCancel(arguments: Any?) {
                    batteryReceiver?.let {
                        try { unregisterReceiver(it) } catch (_: Exception) {}
                    }
                    batteryReceiver = null
                }
            })
    }

    override fun onDestroy() {
        batteryReceiver?.let {
            try { unregisterReceiver(it) } catch (_: Exception) {}
        }
        batteryReceiver = null
        super.onDestroy()
    }

    private fun readBatteryData(): Map<String, Any> {
        val intent = applicationContext.registerReceiver(
            null,
            IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        )
        return if (intent != null) {
            readBatteryDataFromIntent(intent)
        } else {
            mapOf(
                "cycleCount" to -1,
                "batteryLevel" to -1,
                "isCharging" to false,
                "voltage" to 0.0,
                "currentMa" to 0.0,
                "wattage" to 0.0
            )
        }
    }

    private fun readBatteryDataFromIntent(intent: Intent): Map<String, Any> {
        val cycleCount = intent.getIntExtra("android.os.extra.CYCLE_COUNT", -1)
        val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, 100)
        val batteryLevel = if (level >= 0 && scale > 0) (level * 100 / scale) else -1
        val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                status == BatteryManager.BATTERY_STATUS_FULL

        // Voltage in millivolts from intent
        val voltageMv = intent.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0)
        val voltageV = voltageMv / 1000.0

        // Current in microamperes from BatteryManager property
        val bm = getSystemService(BATTERY_SERVICE) as BatteryManager
        val currentUa = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW)
        // Current can be negative (charging) or positive (discharging) depending on device
        val currentMa = Math.abs(currentUa) / 1000.0

        // Wattage = Voltage (V) × Current (A)
        val wattage = voltageV * (currentMa / 1000.0)

        return mapOf(
            "cycleCount" to cycleCount,
            "batteryLevel" to batteryLevel,
            "isCharging" to isCharging,
            "voltage" to voltageV,
            "currentMa" to currentMa,
            "wattage" to wattage
        )
    }
}
