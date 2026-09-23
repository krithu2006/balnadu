package com.example.jain_stories_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        // Copying a large installed APK must not block the Android UI thread.
        MethodChannel(messenger, "balnadu/installed_apk",
            io.flutter.plugin.common.StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()).setMethodCallHandler { call, result ->
            if (call.method != "prepareShare") {
                result.notImplemented()
            } else if (call.arguments != null) {
                result.error("invalid_arguments", "No arguments accepted", null)
            } else {
                try {
                    val info = applicationInfo
                    result.success(InstalledApk.prepare(info.sourceDir, info.splitSourceDirs, cacheDir))
                } catch (_: Exception) {
                    result.error("apk_unavailable", "Unable to prepare APK", null)
                }
            }
        }
    }
}
