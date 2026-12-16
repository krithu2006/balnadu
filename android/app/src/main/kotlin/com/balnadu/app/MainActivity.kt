package com.balnadu.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import androidx.core.content.ContextCompat
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.view.WindowInsets
import android.view.WindowInsetsAnimation
import android.view.WindowInsetsController
import androidx.annotation.RequiresApi
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var worldClock: MethodChannel? = null
    private val clockChanges = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            worldClock?.invokeMethod("changed", null)
        }
    }

    override fun onStart() {
        super.onStart()
        val filter = IntentFilter(Intent.ACTION_TIME_CHANGED).apply {
            addAction(Intent.ACTION_TIMEZONE_CHANGED)
        }
        ContextCompat.registerReceiver(this, clockChanges, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    override fun onStop() {
        unregisterReceiver(clockChanges)
        super.onStop()
    }

    @Suppress("DEPRECATION")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.navigationBarColor = Color.TRANSPARENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            observeKeyboardDismissal()
        }
    }

    override fun onPostResume() {
        super.onPostResume()
        restoreNavigationMode()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) restoreNavigationMode()
    }

    private fun restoreNavigationMode() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        val decor = window.decorView
        decor.post {
            if (!hasWindowFocus() || isFinishing || isDestroyed) return@post
            if (decor.rootWindowInsets?.isVisible(WindowInsets.Type.ime()) == true) return@post
            window.insetsController?.apply {
                systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                hide(WindowInsets.Type.navigationBars())
            }
        }
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun observeKeyboardDismissal() {
        // Continue dispatch to Flutter's own keyboard-insets animation callback.
        window.decorView.setWindowInsetsAnimationCallback(
            object : WindowInsetsAnimation.Callback(DISPATCH_MODE_CONTINUE_ON_SUBTREE) {
                override fun onProgress(
                    insets: WindowInsets,
                    runningAnimations: List<WindowInsetsAnimation>,
                ): WindowInsets = insets

                override fun onEnd(animation: WindowInsetsAnimation) {
                    if (animation.typeMask and WindowInsets.Type.ime() != 0) {
                        restoreNavigationMode()
                    }
                }
            },
        )
    }


    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        // Copying a large installed APK must not block the Android UI thread.
        worldClock = MethodChannel(messenger, "balnadu/world_clock")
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
