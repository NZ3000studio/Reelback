package com.reelback.app.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.Button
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
                else -> R.id.widget_config_mode_smart
            },
        )

        findViewById<Button>(R.id.widget_config_save).setOnClickListener {
            val mode = when (group.checkedRadioButtonId) {
                R.id.widget_config_mode_next -> ReelbackWidgetProvider.MODE_NEXT
                R.id.widget_config_mode_tonight -> ReelbackWidgetProvider.MODE_TONIGHT
                R.id.widget_config_mode_random -> ReelbackWidgetProvider.MODE_RANDOM
                else -> ReelbackWidgetProvider.MODE_SMART
            }
            prefs.edit()
                .putString(ReelbackWidgetProvider.modeKey(appWidgetId), mode)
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
