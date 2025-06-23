package com.echoless.the_meet_app

import android.app.Application
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.app.FlutterApplication
import io.flutter.plugin.common.MethodChannel

class TheMeetApplication : FlutterApplication() {
    companion object {
        const val CACHED_ENGINE_ID = "panic_button_engine"
        const val TAG = "TheMeetApplication"
    }

    // App-wide FlutterEngine instance
    private lateinit var flutterEngine: FlutterEngine

    override fun onCreate() {
        super.onCreate()
        
        try {
            Log.d(TAG, "Setting up cached Flutter engine")
            
            // Initialize a FlutterEngine
            flutterEngine = FlutterEngine(this)
            
            // Start executing Dart code
            flutterEngine.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint.createDefault()
            )
            
            // Cache the engine
            FlutterEngineCache.getInstance().put(CACHED_ENGINE_ID, flutterEngine)
            
            // Register our custom plugin
            flutterEngine.plugins.add(VolumeButtonPlugin())
            
            Log.d(TAG, "Flutter engine setup complete")
        } catch (e: Exception) {
            Log.e(TAG, "Error setting up Flutter engine: ${e.message}")
        }
    }
}
