package com.dimsseung.nemu

import android.Manifest.permission.*
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorManager
import android.location.LocationManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.RandomAccessFile

class MainActivity : FlutterActivity() {
    private var afterPermission: (() -> Unit)? = null
    private fun granted(name: String) = checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED
    private fun ask(vararg names: String, next: () -> Unit) {
        if (granted(names.first())) next()
        else {
            afterPermission = next
            requestPermissions(names, 81)
        }
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val messenger = engine.dartExecutor.binaryMessenger
        Vision.attach(applicationContext, messenger)
        MethodChannel(messenger, "nemu/steps").setMethodCallHandler { call, result ->
            val state = getSharedPreferences("walk", MODE_PRIVATE)
            val spool = WalkService.spool(this)
            when (call.method) {
                "read", "track" -> {
                    val data = mutableMapOf<String, Any?>(
                        "active" to (WalkService.current != null),
                        "steps" to state.getInt("steps", 0),
                        "id" to state.getString("id", "")
                    )
                    if (call.method == "track") {
                        data["elapsed"] = WalkService.current?.elapsed ?: state.getLong("elapsed", 0L)
                        data["ended"] = state.getLong("ended", 0L)
                        data["segment"] = state.getInt("segmentNo", 0)
                        data["counting"] = state.getBoolean("counting", false)
                        val offset = call.argument<Number>("offset")!!.toLong()
                        if (spool.exists()) {
                            RandomAccessFile(spool, "r").use {
                                it.seek(offset)
                                val bytes = ByteArray((it.length() - offset).coerceAtLeast(0).toInt())
                                it.readFully(bytes)
                                data["samples"] = String(bytes, Charsets.US_ASCII)
                            }
                        }
                    }
                    result.success(data)
                }
                "stop", "clear", "finish" -> {
                    WalkService.current?.finishWalk(call.method == "finish")
                    if (call.method == "clear") {
                        if (spool.exists() && !spool.delete()) {
                            result.error("storage", "Gagal menghapus rute sementara", null)
                            return@setMethodCallHandler
                        }
                        state.edit().clear().apply()
                    }
                    result.success(null)
                }
                "start" -> {
                    val gps = call.argument<Boolean>("gps") == true
                    val sensor = getSystemService(SensorManager::class.java).getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
                    if (WalkService.current != null || WalkService.pending != null || afterPermission != null) {
                        result.success("Sesi lain masih berjalan.")
                        return@setMethodCallHandler
                    }
                    if (!gps && sensor == null) {
                        result.success("HP ini tidak punya sensor langkah. Pilih Jelajah dari rumah.")
                        return@setMethodCallHandler
                    }
                    fun begin() {
                        try {
                            val intent = Intent(this, WalkService::class.java)
                                .putExtra("id", call.argument<String>("id"))
                                .putExtra("steps", call.argument<Int>("steps") ?: 0)
                                .putExtra("gps", gps)
                                .putExtra("elapsed", call.argument<Number>("elapsed")?.toLong() ?: 0L)
                            WalkService.pending = { running ->
                                result.success(if (running) null else "Sensor belum aktif. Coba lagi dari Jelajah.")
                            }
                            if (Build.VERSION.SDK_INT >= 26) startForegroundService(intent)
                            else startService(intent)
                        } catch (_: RuntimeException) {
                            WalkService.pending = null
                            result.success("Sesi jalan belum bisa dimulai. Coba lagi dari Jelajah.")
                        }
                    }
                    fun notice() {
                        if (!gps && Build.VERSION.SDK_INT >= 29 && !granted(ACTIVITY_RECOGNITION)) {
                            result.success("Izin aktivitas belum diberikan. Kamu tetap bisa jelajah dari rumah.")
                        } else if (Build.VERSION.SDK_INT >= 33) ask(POST_NOTIFICATIONS) { begin() }
                        else begin()
                    }
                    fun activity() {
                        if (gps && (!granted(ACCESS_FINE_LOCATION) ||
                            !getSystemService(LocationManager::class.java).isProviderEnabled(LocationManager.GPS_PROVIDER))) {
                            result.success("Aktifkan GPS dan izinkan lokasi presisi untuk merekam rute.")
                        } else if (sensor != null && Build.VERSION.SDK_INT >= 29) ask(ACTIVITY_RECOGNITION) { notice() }
                        else notice()
                    }
                    if (gps) ask(ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION) { activity() }
                    else activity()
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 81) {
            val next = afterPermission
            afterPermission = null
            next?.invoke()
        }
    }
}
