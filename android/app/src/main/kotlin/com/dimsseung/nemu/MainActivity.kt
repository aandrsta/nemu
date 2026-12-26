package com.dimsseung.nemu

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var afterPermission: ((Boolean) -> Unit)? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "nemu/steps").setMethodCallHandler { call, result ->
            val state = getSharedPreferences("walk", MODE_PRIVATE)
            when (call.method) {
                "read" -> result.success(mapOf(
                    "active" to (WalkService.current != null),
                    "steps" to state.getInt("steps", 0),
                    "id" to state.getString("id", "")
                ))
                "stop", "clear" -> {
                    WalkService.current?.finishWalk()
                    if (call.method == "clear") state.edit().clear().apply()
                    result.success(null)
                }
                "start" -> {
                    val manager = getSystemService(SensorManager::class.java)
                    if (manager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) == null) {
                        result.success("HP ini tidak punya sensor langkah. Pilih Jelajah dari rumah.")
                        return@setMethodCallHandler
                    }
                    val begin: (Boolean) -> Unit = { allowed ->
                        if (!allowed) {
                            result.success("Izin aktivitas belum diberikan. Kamu tetap bisa jelajah dari rumah.")
                        } else {
                            try {
                                val intent = Intent(this, WalkService::class.java)
                                    .putExtra("id", call.argument<String>("id"))
                                    .putExtra("steps", call.argument<Int>("steps") ?: 0)
                                WalkService.pending = { running ->
                                    result.success(if (running) null else "Sensor tidak aktif. Coba jelajah dari rumah.")
                                }
                                if (Build.VERSION.SDK_INT >= 26) startForegroundService(intent)
                                else startService(intent)
                            } catch (_: RuntimeException) {
                                WalkService.pending = null
                                result.success("Sesi jalan belum bisa dimulai. Coba lagi dari Jelajah.")
                            }
                        }
                    }
                    val withNotice: (Boolean) -> Unit = { allowed ->
                        if (allowed && Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED &&
                            !getSharedPreferences("settings", MODE_PRIVATE).getBoolean("askedNotice", false)) {
                            getSharedPreferences("settings", MODE_PRIVATE).edit().putBoolean("askedNotice", true).apply()
                            afterPermission = { begin(true) }
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 82)
                        } else begin(allowed)
                    }
                    if (Build.VERSION.SDK_INT >= 29 && checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) != PackageManager.PERMISSION_GRANTED) {
                        afterPermission = withNotice
                        requestPermissions(arrayOf(Manifest.permission.ACTIVITY_RECOGNITION), 81)
                    } else withNotice(true)
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 81 || requestCode == 82) {
            val next = afterPermission
            afterPermission = null
            next?.invoke(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        }
    }
}
