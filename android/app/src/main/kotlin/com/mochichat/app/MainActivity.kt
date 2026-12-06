package com.mochichat.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Notifier.ensureChannel(this)
        SmsBridge(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onResume() {
        super.onResume()
        SmsBridge.inForeground = true
    }

    override fun onPause() {
        SmsBridge.inForeground = false
        super.onPause()
    }
}
