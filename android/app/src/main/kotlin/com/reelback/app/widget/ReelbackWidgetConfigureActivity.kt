package com.reelback.app.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.Button
import android.widget.CheckBox
import android.widget.RadioGroup
import com.reelback.app.R

class ReelbackWidgetConfigureActivity : Activity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)
        appWidgetId = intent?.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID
        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }

        setContentView(R.layout.reelback_widget_configure)
        val prefs = getSharedPreferences(ReelbackWidgetProvider.PREFS_NAME, MODE_PRIVATE)
        val current = prefs.getString(
            ReelbackWidgetProvider.modeKey(appWidgetId),
            ReelbackWidgetProvider.MODE_SMART,
        ) ?: ReelbackWidgetProvider.MODE_SMART
        val group = findViewById<RadioGroup>(R.id.widget_config_modes)
        group.check(
            when (current) {
                ReelbackWidgetProvider.MODE_NEXT -> R.id.widget_config_mode_next
                ReelbackWidgetProvider.MODE_TONIGHT -> R.id.widget_config_mode_tonight
                ReelbackWidgetProvider.MODE_RANDOM -> R.id.widget_config_mode_random
                ReelbackWidgetProvider.MODE_COMING -> R.id.widget_config_mode_coming
                else -> R.id.widget_config_mode_smart
            },
        )

        val currentLayout = prefs.getString(
            ReelbackWidgetProvider.layoutKey(appWidgetId),
            ReelbackWidgetProvider.LAYOUT_AUTO,
        ) ?: ReelbackWidgetProvider.LAYOUT_AUTO
        val layoutGroup = findViewById<RadioGroup>(R.id.widget_config_layouts)
        layoutGroup.check(
            when (currentLayout) {
                ReelbackWidgetProvider.LAYOUT_COMPACT -> R.id.widget_config_layout_compact
                ReelbackWidgetProvider.LAYOUT_STANDARD -> R.id.widget_config_layout_standard
                else -> R.id.widget_config_layout_auto
            },
        )

        val currentStyle = prefs.getString(
            ReelbackWidgetProvider.styleKey(appWidgetId),
            ReelbackWidgetProvider.STYLE_DARK,
        ) ?: ReelbackWidgetProvider.STYLE_DARK
        val styleGroup = findViewById<RadioGroup>(R.id.widget_config_styles)
        styleGroup.check(
            when (currentStyle) {
                ReelbackWidgetProvider.STYLE_BLACK -> R.id.widget_config_style_black
                ReelbackWidgetProvider.STYLE_LIGHT -> R.id.widget_config_style_light
                else -> R.id.widget_config_style_dark
            },
        )
        val showLogo = findViewById<CheckBox>(R.id.widget_config_show_logo)
        showLogo.isChecked = prefs.getBoolean(
            ReelbackWidgetProvider.logoKey(appWidgetId),
            true,
        )
        val showSubtitle = findViewById<CheckBox>(R.id.widget_config_show_subtitle)
        showSubtitle.isChecked = prefs.getBoolean(
            ReelbackWidgetProvider.subtitleKey(appWidgetId),
            true,
        )

        findViewById<Button>(R.id.widget_config_save).setOnClickListener {
            val mode = when (group.checkedRadioButtonId) {
                R.id.widget_config_mode_next -> ReelbackWidgetProvider.MODE_NEXT
                R.id.widget_config_mode_tonight -> ReelbackWidgetProvider.MODE_TONIGHT
                R.id.widget_config_mode_random -> ReelbackWidgetProvider.MODE_RANDOM
                R.id.widget_config_mode_coming -> ReelbackWidgetProvider.MODE_COMING
                else -> ReelbackWidgetProvider.MODE_SMART
            }
            val layout = when (layoutGroup.checkedRadioButtonId) {
                R.id.widget_config_layout_compact -> ReelbackWidgetProvider.LAYOUT_COMPACT
                R.id.widget_config_layout_standard -> ReelbackWidgetProvider.LAYOUT_STANDARD
                else -> ReelbackWidgetProvider.LAYOUT_AUTO
            }
            val style = when (styleGroup.checkedRadioButtonId) {
                R.id.widget_config_style_black -> ReelbackWidgetProvider.STYLE_BLACK
                R.id.widget_config_style_light -> ReelbackWidgetProvider.STYLE_LIGHT
                else -> ReelbackWidgetProvider.STYLE_DARK
            }
            prefs.edit()
                .putString(ReelbackWidgetProvider.modeKey(appWidgetId), mode)
                .putString(ReelbackWidgetProvider.layoutKey(appWidgetId), layout)
                .putString(ReelbackWidgetProvider.styleKey(appWidgetId), style)
                .putBoolean(
                    ReelbackWidgetProvider.logoKey(appWidgetId),
                    showLogo.isChecked,
                )
                .putBoolean(
                    ReelbackWidgetProvider.subtitleKey(appWidgetId),
                    showSubtitle.isChecked,
                )
                .apply()
            ReelbackWidgetProvider.updateWidget(
                this,
                AppWidgetManager.getInstance(this),
                appWidgetId,
            )
            setResult(
                RESULT_OK,
                Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId),
            )
            finish()
        }
        findViewById<Button>(R.id.widget_config_cancel).setOnClickListener { finish() }
    }
}
