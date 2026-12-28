package com.reelback.app

import com.reelback.app.widget.ReelbackWidgetProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.reelback.app/home_widget",
        ).setMethodCallHandler { call, result ->
            if (call.method == "update") {
                val payload = call.arguments as? String
                if (payload == null) {
                    result.error("bad_args", "Expected a JSON snapshot string", null)
                } else {
                    ReelbackWidgetProvider.writeSnapshot(applicationContext, payload)
                    ReelbackWidgetProvider.updateAllWidgets(applicationContext)
                    result.success(null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
