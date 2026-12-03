package com.orbitai.app

import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.orbitai.app/storage"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "readCapacity" -> {
                    try {
                        val databaseDirectory = getDatabasePath("orbit_ai.db").parentFile
                            ?: filesDir
                        val stats = StatFs(databaseDirectory.absolutePath)
                        result.success(
                            mapOf(
                                "totalBytes" to stats.totalBytes,
                                "availableBytes" to stats.availableBytes,
                                "freeBytes" to stats.freeBytes
                            )
                        )
                    } catch (error: Exception) {
                        result.error(
                            "STORAGE_STATS_UNAVAILABLE",
                            error.message ?: "Unable to read device storage.",
                            null
                        )
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
