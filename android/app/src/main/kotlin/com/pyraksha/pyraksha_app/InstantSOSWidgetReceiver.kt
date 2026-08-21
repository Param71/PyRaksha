package com.pyraksha.pyraksha_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import es.antonborri.home_widget.HomeWidgetBackgroundIntent

class InstantSOSWidgetReceiver : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.instant_sos_widget).apply {
                val backgroundIntent = HomeWidgetBackgroundIntent.getBroadcast(
                    context, 
                    android.net.Uri.parse("myAppWidget://trigger_sos")
                )
                setOnClickPendingIntent(R.id.widget_sos_button, backgroundIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
