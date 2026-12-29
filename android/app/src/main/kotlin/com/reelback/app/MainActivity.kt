package com.reelback.app

import android.content.Intent
import com.reelback.app.widget.ReelbackWidgetProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingRoute: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        captureLaunchRoute(intent)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.reelback.app/home_widget",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val payload = call.arguments as? String
                    if (payload == null) {
                        result.error("bad_args", "Expected a JSON snapshot string", null)
                    } else {
                        ReelbackWidgetProvider.writeSnapshot(applicationContext, payload)
                        ReelbackWidgetProvider.updateAllWidgets(applicationContext)
                        result.success(null)
                    }
                }
                "consumeLaunchTarget" -> {
                    val route = pendingRoute
                    pendingRoute = null
                    result.success(route)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureLaunchRoute(intent)
    }

    private fun captureLaunchRoute(intent: Intent?) {
        val route = intent?.getStringExtra(ReelbackWidgetProvider.EXTRA_OPEN_ROUTE)
        if (!route.isNullOrBlank()) {
            pendingRoute = route
        }
        intent?.removeExtra(ReelbackWidgetProvider.EXTRA_OPEN_ROUTE)
    }
}
