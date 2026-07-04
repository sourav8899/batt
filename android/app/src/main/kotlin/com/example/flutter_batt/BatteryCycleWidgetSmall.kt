package com.example.flutter_batt

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Handler
import android.os.Looper
import android.widget.RemoteViews

class BatteryCycleWidgetSmall : AppWidgetProvider() {

    companion object {
        const val ACTION_REFRESH = "com.example.flutter_batt.ACTION_REFRESH_WIDGET_SMALL"

        fun updateAllWidgets(context: Context) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val widgetComponent = ComponentName(context, BatteryCycleWidgetSmall::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(widgetComponent)
            for (appWidgetId in appWidgetIds) {
                updateAppWidget(context, appWidgetManager, appWidgetId)
            }
        }

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            var cycles = -1
            try {
                val intent = context.registerReceiver(
                    null,
                    IntentFilter(Intent.ACTION_BATTERY_CHANGED)
                )
                cycles = intent?.getIntExtra("android.os.extra.CYCLE_COUNT", -1) ?: -1
            } catch (_: Exception) {
                val prefs = context.getSharedPreferences(
                    "HomeWidgetPreferences", Context.MODE_PRIVATE
                )
                cycles = prefs.getInt("cycle_count", -1)
            }

            val cycleText = if (cycles >= 0) cycles.toString() else "—"

            val views = RemoteViews(context.packageName, R.layout.widget_battery_cycle_small)
            views.setTextViewText(R.id.widget_small_cycle_count, cycleText)
            views.setTextViewText(R.id.widget_small_label, "cycles")

            // Refresh button tap
            val refreshIntent = Intent(context, BatteryCycleWidgetSmall::class.java).apply {
                action = ACTION_REFRESH
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                1,
                refreshIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_small_refresh_btn, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) {
            val ctx = context.applicationContext
            // Show "updating..." immediately
            val appWidgetManager = AppWidgetManager.getInstance(ctx)
            val widgetIds = appWidgetManager.getAppWidgetIds(ComponentName(ctx, BatteryCycleWidgetSmall::class.java))
            for (id in widgetIds) {
                val v = RemoteViews(ctx.packageName, R.layout.widget_battery_cycle_small)
                v.setTextViewText(R.id.widget_small_label, "updating...")
                appWidgetManager.partiallyUpdateAppWidget(id, v)
            }
            // After 300ms fetch real data, then reset label after 1.5s
            Handler(Looper.getMainLooper()).postDelayed({
                updateAllWidgets(ctx)
                Handler(Looper.getMainLooper()).postDelayed({
                    val mgr = AppWidgetManager.getInstance(ctx)
                    val ids = mgr.getAppWidgetIds(ComponentName(ctx, BatteryCycleWidgetSmall::class.java))
                    for (id in ids) {
                        val v = RemoteViews(ctx.packageName, R.layout.widget_battery_cycle_small)
                        v.setTextViewText(R.id.widget_small_label, "cycles")
                        mgr.partiallyUpdateAppWidget(id, v)
                    }
                }, 1500)
            }, 300)
        }
    }
}
