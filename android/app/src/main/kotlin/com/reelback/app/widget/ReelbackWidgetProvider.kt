package com.reelback.app.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import com.reelback.app.MainActivity
import com.reelback.app.R
import org.json.JSONObject

private data class WidgetSuggestion(
    val eyebrow: String,
    val title: String,
    val subtitle: String,
)

private data class WidgetDisplay(
    val eyebrow: String,
    val title: String,
    val subtitle: String,
)

class ReelbackWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: android.os.Bundle,
    ) {
        updateWidget(context, appWidgetManager, appWidgetId)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val editor = context
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
        for (widgetId in appWidgetIds) editor.remove(modeKey(widgetId))
        editor.apply()
    }

    companion object {
        const val PREFS_NAME = "reelback_home_widget"
        const val KEY_SNAPSHOT = "snapshot_json"
        const val MODE_SMART = "smart"
        const val MODE_NEXT = "next_episode"
        const val MODE_TONIGHT = "tonight_pick"
        const val MODE_RANDOM = "random_watchlist"
        const val ACTION_OPEN_FROM_WIDGET = "com.reelback.app.OPEN_FROM_WIDGET"

        fun modeKey(widgetId: Int): String = "mode_$widgetId"

        fun writeSnapshot(context: Context, payload: String) {
            context
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_SNAPSHOT, payload)
                .apply()
        }

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, ReelbackWidgetProvider::class.java)
            val widgetIds = manager.getAppWidgetIds(component)
            for (widgetId in widgetIds) {
                updateWidget(context, manager, widgetId)
            }
        }

        fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_SNAPSHOT, null)
            val root = try {
                if (raw.isNullOrBlank()) null else JSONObject(raw)
            } catch (_: Exception) {
                null
            }

            val next = suggestion(root, "nextEpisode")
            val tonight = suggestion(root, "tonightPick")
            val random = suggestion(root, "randomWatchlist")
            val mode = prefs.getString(modeKey(widgetId), MODE_SMART) ?: MODE_SMART
            val display = resolveDisplay(context, mode, next, tonight, random)

            val views = RemoteViews(context.packageName, R.layout.reelback_widget)
            views.setTextViewText(R.id.widget_eyebrow, display.eyebrow)
            views.setTextViewText(R.id.widget_title, display.title)
            views.setTextViewText(R.id.widget_subtitle, display.subtitle)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                action = ACTION_OPEN_FROM_WIDGET
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            manager.updateAppWidget(widgetId, views)
        }

        private fun suggestion(root: JSONObject?, key: String): WidgetSuggestion? {
            val obj = root?.optJSONObject(key) ?: return null
            val title = if (obj.isNull("title")) "" else obj.optString("title").trim()
            if (title.isEmpty()) return null
            val eyebrow = if (obj.isNull("eyebrow")) {
                "Reelback"
            } else {
                obj.optString("eyebrow").trim().ifEmpty { "Reelback" }
            }
            val subtitle = if (obj.isNull("subtitle")) {
                ""
            } else {
                obj.optString("subtitle").trim()
            }
            return WidgetSuggestion(eyebrow, title, subtitle)
        }

        private fun resolveDisplay(
            context: Context,
            mode: String,
            next: WidgetSuggestion?,
            tonight: WidgetSuggestion?,
            random: WidgetSuggestion?,
        ): WidgetDisplay {
            val chosen = when (mode) {
                MODE_NEXT -> next
                MODE_TONIGHT -> tonight
                MODE_RANDOM -> random
                else -> next ?: tonight ?: random
            }
            if (chosen != null) {
                return WidgetDisplay(chosen.eyebrow, chosen.title, chosen.subtitle)
            }
            return when (mode) {
                MODE_NEXT -> WidgetDisplay(
                    context.getString(R.string.widget_mode_next),
                    context.getString(R.string.widget_empty_next_title),
                    context.getString(R.string.widget_empty_next_subtitle),
                )
                MODE_TONIGHT -> WidgetDisplay(
                    context.getString(R.string.widget_mode_tonight),
                    context.getString(R.string.widget_empty_tonight_title),
                    context.getString(R.string.widget_empty_tonight_subtitle),
                )
                MODE_RANDOM -> WidgetDisplay(
                    context.getString(R.string.widget_empty_random_eyebrow),
                    context.getString(R.string.widget_empty_random_title),
                    context.getString(R.string.widget_empty_random_subtitle),
                )
                else -> WidgetDisplay(
                    context.getString(R.string.widget_empty_generic_eyebrow),
                    context.getString(R.string.widget_empty_generic_title),
                    context.getString(R.string.widget_empty_generic_subtitle),
                )
            }
        }
    }
}
