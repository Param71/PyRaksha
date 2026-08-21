package com.pyraksha.pyraksha_app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class LostPhoneWidgetReceiver : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.lost_phone_widget).apply {
                val ownerName = widgetData.getString("owner_name", "Registered User")
                val emergencyContact = widgetData.getString("emergency_contact", "Not Set")

                setTextViewText(R.id.widget_owner_name, "Owner: $ownerName")
                setTextViewText(R.id.widget_emergency_contact, "Contact: $emergencyContact")
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
