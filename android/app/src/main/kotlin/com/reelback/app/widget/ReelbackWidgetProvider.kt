package com.reelback.app.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import com.reelback.app.MainActivity
import com.reelback.app.R
import org.json.JSONObject

private data class WidgetSuggestion(
    val eyebrow: String,
    val title: String,
    val subtitle: String,
    val mediaType: String?,
    val tmdbId: Int,
)

private data class WidgetDisplay(
    val eyebrow: String,
    val title: String,
    val subtitle: String,
    val route: String,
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
        newOptions: Bundle,
    ) {
        updateWidget(context, appWidgetManager, appWidgetId)
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val editor = context
            .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
        for (widgetId in appWidgetIds) {
            editor.remove(modeKey(widgetId))
            editor.remove(styleKey(widgetId))
            editor.remove(layoutKey(widgetId))
            editor.remove(logoKey(widgetId))
            editor.remove(subtitleKey(widgetId))
        }
        editor.apply()
    }

    companion object {
        const val PREFS_NAME = "reelback_home_widget"
        const val KEY_SNAPSHOT = "snapshot_json"
        const val MODE_SMART = "smart"
        const val MODE_NEXT = "next_episode"
        const val MODE_TONIGHT = "tonight_pick"
        const val MODE_RANDOM = "random_watchlist"
        const val MODE_COMING = "coming_soon"
        const val STYLE_DARK = "dark"
        const val STYLE_BLACK = "black"
        const val STYLE_LIGHT = "light"
        const val LAYOUT_AUTO = "auto"
        const val LAYOUT_COMPACT = "compact"
        const val LAYOUT_STANDARD = "standard"
        const val ACTION_OPEN_FROM_WIDGET = "com.reelback.app.OPEN_FROM_WIDGET"
        const val EXTRA_OPEN_ROUTE = "com.reelback.app.EXTRA_OPEN_ROUTE"

        private const val DEFAULT_WIDTH_DP = 250
        private const val DEFAULT_HEIGHT_DP = 110
        private const val COMPACT_HEIGHT_DP = 72
        private const val NARROW_WIDTH_DP = 150
        private const val DETAILS_MIN_HEIGHT_DP = 92
        private const val COMPACT_ICON_MIN_WIDTH_DP = 150

        fun modeKey(widgetId: Int): String = "mode_$widgetId"
        fun styleKey(widgetId: Int): String = "style_$widgetId"
        fun layoutKey(widgetId: Int): String = "layout_$widgetId"
        fun logoKey(widgetId: Int): String = "logo_$widgetId"
        fun subtitleKey(widgetId: Int): String = "subtitle_$widgetId"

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
            val coming = suggestion(root, "comingSoon")
            val mode = prefs.getString(modeKey(widgetId), MODE_SMART) ?: MODE_SMART
            val style = prefs.getString(styleKey(widgetId), STYLE_DARK) ?: STYLE_DARK
            val layout = prefs.getString(layoutKey(widgetId), LAYOUT_AUTO) ?: LAYOUT_AUTO
            val showLogo = prefs.getBoolean(logoKey(widgetId), true)
            val showSubtitle = prefs.getBoolean(subtitleKey(widgetId), true)
            val display = resolveDisplay(context, mode, next, tonight, random, coming)

            val options = manager.getAppWidgetOptions(widgetId)
            val widthDp = options.getInt(
                AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH,
                DEFAULT_WIDTH_DP,
            )
            val heightDp = options.getInt(
                AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT,
                DEFAULT_HEIGHT_DP,
            )
            val compact = layout == LAYOUT_COMPACT || heightDp < COMPACT_HEIGHT_DP
            val density = context.resources.displayMetrics.density
            fun dp(value: Int): Int = (value * density).toInt()

            val views = RemoteViews(
                context.packageName,
                if (compact) R.layout.reelback_widget_compact else R.layout.reelback_widget,
            )
            applyStyle(context, views, style, compact)
            views.setTextViewText(R.id.widget_title, display.title)
            views.setContentDescription(
                R.id.widget_root,
                "${display.eyebrow}: ${display.title}. ${display.subtitle}",
            )

            if (compact) {
                val iconVisible = showLogo && widthDp >= COMPACT_ICON_MIN_WIDTH_DP
                views.setViewVisibility(
                    R.id.widget_icon,
                    if (iconVisible) View.VISIBLE else View.GONE,
                )
                views.setViewPadding(
                    R.id.widget_root,
                    dp(12),
                    dp(8),
                    dp(12),
                    dp(8),
                )
                views.setViewPadding(
                    R.id.widget_title,
                    if (iconVisible) dp(8) else 0,
                    0,
                    0,
                    0,
                )
            } else {
                val narrow = widthDp < NARROW_WIDTH_DP
                val showDetails = showSubtitle && heightDp >= DETAILS_MIN_HEIGHT_DP
                val iconVisible = showLogo && !narrow
                val paddingDp = if (narrow) 10 else if (heightDp < DETAILS_MIN_HEIGHT_DP) 12 else 16
                views.setViewPadding(
                    R.id.widget_root,
                    dp(paddingDp),
                    dp(paddingDp),
                    dp(paddingDp),
                    dp(paddingDp),
                )
                views.setTextViewText(R.id.widget_eyebrow, display.eyebrow)
                views.setViewVisibility(
                    R.id.widget_eyebrow,
                    if (heightDp >= DETAILS_MIN_HEIGHT_DP) View.VISIBLE else View.GONE,
                )
                views.setViewVisibility(
                    R.id.widget_icon,
                    if (iconVisible) View.VISIBLE else View.GONE,
                )
                views.setViewPadding(
                    R.id.widget_text,
                    if (iconVisible) dp(12) else 0,
                    0,
                    0,
                    0,
                )
                views.setTextViewText(R.id.widget_subtitle, display.subtitle)
                views.setViewVisibility(
                    R.id.widget_subtitle,
                    if (showDetails) View.VISIBLE else View.GONE,
                )
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                action = ACTION_OPEN_FROM_WIDGET
                putExtra(EXTRA_OPEN_ROUTE, display.route)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                widgetId,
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
            val rawType = if (obj.isNull("mediaType")) {
                ""
            } else {
                obj.optString("mediaType").trim()
            }
            val mediaType = if (rawType == "movie" || rawType == "tv") rawType else null
            val tmdbId = if (obj.isNull("tmdbId")) 0 else obj.optInt("tmdbId", 0)
            return WidgetSuggestion(eyebrow, title, subtitle, mediaType, tmdbId)
        }

        private fun routeFor(suggestion: WidgetSuggestion, mode: String): String {
            if ((suggestion.mediaType == "movie" || suggestion.mediaType == "tv") &&
                suggestion.tmdbId > 0
            ) {
                return "/title/${suggestion.mediaType}/${suggestion.tmdbId}"
            }
            return if (mode == MODE_SMART) "/for-you" else "/watchlist"
        }

        private fun resolveDisplay(
            context: Context,
            mode: String,
            next: WidgetSuggestion?,
            tonight: WidgetSuggestion?,
            random: WidgetSuggestion?,
            coming: WidgetSuggestion?,
        ): WidgetDisplay {
            val chosen = when (mode) {
                MODE_NEXT -> next
                MODE_TONIGHT -> tonight
                MODE_RANDOM -> random
                MODE_COMING -> coming
                else -> next ?: tonight ?: random ?: coming
            }
            if (chosen != null) {
                return WidgetDisplay(
                    chosen.eyebrow,
                    chosen.title,
                    chosen.subtitle,
                    routeFor(chosen, mode),
                )
            }
            val fallbackRoute = if (mode == MODE_SMART) "/for-you" else "/watchlist"
            return when (mode) {
                MODE_NEXT -> WidgetDisplay(
                    context.getString(R.string.widget_mode_next),
                    context.getString(R.string.widget_empty_next_title),
                    context.getString(R.string.widget_empty_next_subtitle),
                    fallbackRoute,
                )
                MODE_TONIGHT -> WidgetDisplay(
                    context.getString(R.string.widget_mode_tonight),
                    context.getString(R.string.widget_empty_tonight_title),
                    context.getString(R.string.widget_empty_tonight_subtitle),
                    fallbackRoute,
                )
                MODE_RANDOM -> WidgetDisplay(
                    context.getString(R.string.widget_empty_random_eyebrow),
                    context.getString(R.string.widget_empty_random_title),
                    context.getString(R.string.widget_empty_random_subtitle),
                    fallbackRoute,
                )
                MODE_COMING -> WidgetDisplay(
                    context.getString(R.string.widget_empty_coming_eyebrow),
                    context.getString(R.string.widget_empty_coming_title),
                    context.getString(R.string.widget_empty_coming_subtitle),
                    fallbackRoute,
                )
                else -> WidgetDisplay(
                    context.getString(R.string.widget_empty_generic_eyebrow),
                    context.getString(R.string.widget_empty_generic_title),
                    context.getString(R.string.widget_empty_generic_subtitle),
                    fallbackRoute,
                )
            }
        }

        private fun applyStyle(
            context: Context,
            views: RemoteViews,
            style: String,
            compact: Boolean,
        ) {
            when (style) {
                STYLE_BLACK -> {
                    views.setInt(
                        R.id.widget_root,
                        "setBackgroundResource",
                        R.drawable.widget_background_black,
                    )
                    views.setInt(
                        R.id.widget_icon,
                        "setBackgroundResource",
                        R.drawable.widget_icon_background,
                    )
                    views.setInt(
                        R.id.widget_icon,
                        "setColorFilter",
                        context.getColor(R.color.widget_accent),
                    )
                    views.setTextColor(
                        R.id.widget_title,
                        context.getColor(R.color.widget_text_primary),
                    )
                    if (!compact) {
                        views.setTextColor(
                            R.id.widget_eyebrow,
                            context.getColor(R.color.widget_accent),
                        )
                        views.setTextColor(
                            R.id.widget_subtitle,
                            context.getColor(R.color.widget_text_muted),
                        )
                    }
                }
                STYLE_LIGHT -> {
                    views.setInt(
                        R.id.widget_root,
                        "setBackgroundResource",
                        R.drawable.widget_background_light,
                    )
                    views.setInt(
                        R.id.widget_icon,
                        "setBackgroundResource",
                        R.drawable.widget_icon_background_light,
                    )
                    views.setInt(
                        R.id.widget_icon,
                        "setColorFilter",
                        context.getColor(R.color.widget_accent_light),
                    )
                    views.setTextColor(
                        R.id.widget_title,
                        context.getColor(R.color.widget_text_primary_light),
                    )
                    if (!compact) {
                        views.setTextColor(
                            R.id.widget_eyebrow,
                            context.getColor(R.color.widget_accent_light),
                        )
                        views.setTextColor(
                            R.id.widget_subtitle,
                            context.getColor(R.color.widget_text_muted_light),
                        )
                    }
                }
                else -> {
                    views.setInt(
                        R.id.widget_root,
                        "setBackgroundResource",
                        R.drawable.widget_background,
                    )
                    views.setInt(
                        R.id.widget_icon,
                        "setBackgroundResource",
                        R.drawable.widget_icon_background,
                    )
                    views.setInt(
                        R.id.widget_icon,
                        "setColorFilter",
                        context.getColor(R.color.widget_accent),
                    )
                    views.setTextColor(
                        R.id.widget_title,
                        context.getColor(R.color.widget_text_primary),
                    )
                    if (!compact) {
                        views.setTextColor(
                            R.id.widget_eyebrow,
                            context.getColor(R.color.widget_accent),
                        )
                        views.setTextColor(
                            R.id.widget_subtitle,
                            context.getColor(R.color.widget_text_muted),
                        )
                    }
                }
            }
        }
    }
}
