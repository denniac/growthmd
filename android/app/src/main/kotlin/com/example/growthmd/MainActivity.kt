package com.example.growthmd

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "growthmd/build_info",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getBuildDate" -> result.success(BuildConfig.BUILD_DATE)
                else -> result.notImplemented()
            }
        }
    }
}
