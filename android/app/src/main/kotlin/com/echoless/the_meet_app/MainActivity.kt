package com.echoless.the_meet_app

import android.util.Log
import android.view.KeyEvent
import android.os.PowerManager
import android.content.Context
import android.content.Intent
import android.app.KeyguardManager
import android.os.Build
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.GeneratedPluginRegistrant

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.echoless.the_meet_app/volume_buttons"
    private var isListening = false
    private val TAG = "SafeModuleButtons"
    private lateinit var methodChannel: MethodChannel
    private var wakeLock: PowerManager.WakeLock? = null
    
    // Use cached engine
    override fun getCachedEngineId(): String? {
        return TheMeetApplication.CACHED_ENGINE_ID
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        Log.d(TAG, "Setting up method channel")
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        
        // We'll now use the VolumeButtonPlugin for reliable method channels
        // But keep this for backward compatibility        // For backward compatibility, register our method channel
        methodChannel.setMethodCallHandler { call, result ->
            Log.d(TAG, "Method call received in MainActivity: ${call.method}")
            when (call.method) {
                "startListening" -> {
                    // This functionality is now handled in VolumeButtonPlugin
                    // but we'll still execute the code here for compatibility
                    isListening = true
                    startPanicButtonService(true)
                    Log.d(TAG, "Started listening for button presses with background service (from MainActivity)")
                    result.success(true)
                }
                "stopListening" -> {
                    // This functionality is now handled in VolumeButtonPlugin
                    isListening = false
                    startPanicButtonService(false)
                    Log.d(TAG, "Stopped listening for button presses and stopped background service (from MainActivity)")
                    result.success(true)
                }
                "isServiceRunning" -> {
                    // This check is still valid from MainActivity
                    val isRunning = PanicButtonService.isRunning
                    Log.d(TAG, "Checking service running status: $isRunning (from MainActivity)")
                    result.success(isRunning)
                }
                "buttonPressed" -> {
                    // If Flutter calls back to native code with button event
                    val action = call.argument<String>("action") ?: ""
                    val type = call.argument<String>("type") ?: "volume"
                    Log.d(TAG, "Received button event from Flutter: $action ($type)")
                    result.success(true)
                }                "requestNotificationPermissions" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        try {
                            Log.d(TAG, "Requesting notification permissions for Android 13+")
                            // Request POST_NOTIFICATIONS permission
                            requestPermissions(arrayOf(android.Manifest.permission.POST_NOTIFICATIONS), 101)
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e(TAG, "Error requesting notification permissions: ${e.message}")
                            result.error("PERMISSION_ERROR", e.message, null)
                        }
                    } else {
                        // Permissions automatically granted on older Android versions
                        Log.d(TAG, "Notification permissions not needed on Android < 13")
                        result.success(true)
                    }
                }"requestForegroundLocationPermissions" -> {
                    Log.d(TAG, "Requesting foreground location permissions")
                    // For Android 12+ we need explicit foreground service permission for location
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        try {
                            val permissionsToRequest = mutableListOf(
                                android.Manifest.permission.FOREGROUND_SERVICE_LOCATION,
                                android.Manifest.permission.ACCESS_FINE_LOCATION,
                                android.Manifest.permission.ACCESS_COARSE_LOCATION
                            )
                            
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                permissionsToRequest.add(android.Manifest.permission.POST_NOTIFICATIONS)
                            }
                            
                            // Request the permissions
                            val permissions = permissionsToRequest.toTypedArray()
                            requestPermissions(permissions, 100)
                            Log.d(TAG, "Requested permissions: ${permissions.joinToString()}")
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e(TAG, "Error requesting foreground location permissions: ${e.message}")
                            result.error("PERMISSION_ERROR", e.message, null)
                        }
                    } else {
                        // On Android < 12, we don't need the specific foreground location permission
                        result.success(true)
                    }
                }
                else -> {
                    // Let the Flutter engine handle other method calls
                    Log.d(TAG, "Method not implemented in MainActivity: ${call.method}")
                    result.notImplemented()
                }
            }
        }
    }
      private fun startPanicButtonService(startListening: Boolean) {
        try {
            val serviceIntent = Intent(applicationContext, PanicButtonService::class.java).apply {
                putExtra(PanicButtonService.KEY_LISTENING, startListening)
            }
            
            if (startListening) {
                Log.d(TAG, "Starting foreground panic button service from MainActivity")
                
                // Make sure the service starts as a foreground service to avoid Android killing it
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    ContextCompat.startForegroundService(applicationContext, serviceIntent)
                } else {
                    startService(serviceIntent)
                }
                
                // Also enable wake lock for when in activity
                acquireWakeLock()
                
                // Register key events just in case
                KeyEventReceiver.register(applicationContext)
                
                Log.d(TAG, "Service start requested")
            } else {
                Log.d(TAG, "Stopping panic button service from MainActivity")
                stopService(serviceIntent)
                
                // Also release wake lock
                releaseWakeLock()
                
                // Unregister key events
                KeyEventReceiver.unregister(applicationContext)
                
                Log.d(TAG, "Service stop requested")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error controlling panic button service: ${e.message}")
            // Try to log more details
            e.printStackTrace()
        }
    }

    private fun acquireWakeLock() {
        try {
            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = powerManager.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "$TAG::PanicButtonWakeLock"
            )
            wakeLock?.acquire(10*60*1000L /* 10 minutes */)
            Log.d(TAG, "Wake lock acquired for panic button monitoring")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to acquire wake lock: ${e.message}")
        }
    }

    private fun releaseWakeLock() {
        try {
            wakeLock?.let {
                if (it.isHeld) {
                    it.release()
                    Log.d(TAG, "Wake lock released")
                }
            }
            wakeLock = null
        } catch (e: Exception) {
            Log.e(TAG, "Failed to release wake lock: ${e.message}")
        }
    }    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        // Log key events for debugging
        Log.d(TAG, "Key event: keyCode=${event.keyCode}, action=${event.action}, isListening=$isListening")
        
        // Process ONLY key down events when actively listening
        if ((isListening || PanicButtonService.isRunning) && event.action == KeyEvent.ACTION_DOWN) {
            when (event.keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP -> {
                    Log.d(TAG, "🚨 PANIC: Volume UP pressed during SafeWalk monitoring")
                    // Use the plugin for reliable event handling
                    VolumeButtonPlugin.sendButtonEvent("volume_up", "volume")
                    return true // Consume the event to prevent normal volume behavior
                }
                KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    Log.d(TAG, "🚨 PANIC: Volume DOWN pressed during SafeWalk monitoring")
                    // Use the plugin for reliable event handling
                    VolumeButtonPlugin.sendButtonEvent("volume_down", "volume")
                    return true // Consume the event to prevent normal volume behavior
                }
                // Add other hardware buttons if needed
                KeyEvent.KEYCODE_POWER -> {
                    // Optionally handle power button (be careful with this)
                    Log.d(TAG, "Power button detected during SafeWalk monitoring")
                    // VolumeButtonPlugin.sendButtonEvent("power", "hardware")
                    // return true
                }
            }
        }
        
        // Let system handle all other key events normally
        return super.dispatchKeyEvent(event)
    }

    private fun sendButtonEvent(action: String, type: String) {
        // Legacy method - use VolumeButtonPlugin.sendButtonEvent instead
        VolumeButtonPlugin.sendButtonEvent(action, type)
    }
      private fun wakeDeviceScreen() {
        try {
            // Attempt to wake up the device in case of emergency but no flutter method channel
            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
            val wakeLockScreen = powerManager.newWakeLock(
                PowerManager.FULL_WAKE_LOCK or 
                PowerManager.ACQUIRE_CAUSES_WAKEUP or 
                PowerManager.ON_AFTER_RELEASE, "SafeModuleButtons:WakeLock"
            )
            wakeLockScreen.acquire(10*1000L) // 10 seconds
            
            // Create and use an activity intent to bring app to foreground
            val intent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
            
            if (intent != null) {
                Log.d(TAG, "Starting activity to wake device")
                startActivity(intent)
            }
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to wake device screen: ${e.message}")
        }
    }override fun onDestroy() {
        releaseWakeLock()
        super.onDestroy()
    }

    override fun onPause() {
        super.onPause()
        Log.d(TAG, "Activity paused - current listening status: $isListening")
        // Don't stop the service in onPause - the foreground service will keep running
    }

    override fun onResume() {
        super.onResume()
        Log.d(TAG, "Activity resumed - panic button monitoring status: $isListening, service running: ${PanicButtonService.isRunning}")
        
        // Sync activity state with service state when resuming
        if (PanicButtonService.isRunning && !isListening) {
            isListening = true
            acquireWakeLock()
            Log.d(TAG, "Resuming activity - synced listening state with running service")
        }
    }
    
    override fun onStop() {
        Log.d(TAG, "Activity stopped - panic monitoring continuing in background service")
        super.onStop()
    }
    
    override fun onStart() {
        super.onStart()
        Log.d(TAG, "Activity started - checking service status")
    }
    
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        
        if (requestCode == 100) {
            // Check if all permissions were granted
            val allGranted = grantResults.all { it == android.content.pm.PackageManager.PERMISSION_GRANTED }
            
            Log.d(TAG, "Permission request results: $allGranted")
            Log.d(TAG, "Permissions: ${permissions.joinToString()}")
            Log.d(TAG, "Grant results: ${grantResults.joinToString()}")
            
            if (allGranted) {
                Log.d(TAG, "🟢 All required permissions granted")
            } else {
                // If the permissions were not granted, we should notify the user
                Log.e(TAG, "⚠️ Some permissions were denied - foreground service might not work properly")
                
                // Check specifically for foreground service permissions
                val locationIndex = permissions.indexOfFirst { it == android.Manifest.permission.FOREGROUND_SERVICE_LOCATION }
                if (locationIndex != -1 && grantResults[locationIndex] != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                    Log.e(TAG, "⚠️ FOREGROUND_SERVICE_LOCATION permission denied - service will fail!")
                    
                    // Notify Flutter about the denied permission
                    methodChannel.invokeMethod("permissionResult", mapOf(
                        "granted" to false,
                        "permission" to "foreground_service_location"
                    ))
                }
            }
        }
    }
}
