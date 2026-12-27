package com.dimsseung.nemu

import android.Manifest
import android.annotation.SuppressLint
import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.*
import android.location.*
import android.os.*
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile

// One foreground service owns both sensors, independently of Flutter's lifecycle.
class WalkService : Service(), SensorEventListener, LocationListener {
    companion object {
        var pending: ((Boolean) -> Unit)? = null
        var current: WalkService? = null
            private set
        fun spool(context: Context) = File(context.noBackupFilesDir, "current.track")
    }

    private val sensors by lazy { getSystemService(SensorManager::class.java) }
    private val locations by lazy { getSystemService(LocationManager::class.java) }
    private val state by lazy { getSharedPreferences("walk", MODE_PRIVATE) }
    private val handler = Handler(Looper.getMainLooper())
    private var previous: Int? = null
    private var total = 0
    private var lastStamp = 0L
    private var gps = false
    private var started = 0L
    private var carried = 0L
    private var segment = 0
    val elapsed get() = carried + SystemClock.elapsedRealtime() - started
    private val checkpoint = object : Runnable {
        override fun run() {
            if (current !== this@WalkService) return
            state.edit().putLong("elapsed", elapsed).apply()
            handler.postDelayed(this, 5000)
        }
    }

    override fun onBind(intent: Intent?) = null

    @SuppressLint("MissingPermission")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action != null) {
            if (intent == null || intent.getStringExtra("id") == state.getString("id", null)) {
                finishWalk(intent?.action == "finish")
            } else if (current == null) stopSelf()
            return START_NOT_STICKY
        }
        if (current != null) return START_NOT_STICKY
        try {
            val id = requireNotNull(intent.getStringExtra("id"))
            gps = intent.getBooleanExtra("gps", false)
            val canCount = Build.VERSION.SDK_INT < 29 ||
                checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED
            val sensor = if (canCount) sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) else null
            val channel = "journey"
            val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
            fun action(code: Int, name: String) = PendingIntent.getService(this, code,
                Intent(this, WalkService::class.java).setAction(name).putExtra("id", id),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            if (Build.VERSION.SDK_INT >= 26) {
                getSystemService(NotificationManager::class.java).createNotificationChannel(
                    NotificationChannel(channel, "jalan bersama", NotificationManager.IMPORTANCE_LOW))
            }
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, channel) else Notification.Builder(this)
            builder.setSmallIcon(R.drawable.nemu).setContentTitle("nemu · jalan bersama")
                .setContentText(if (gps) "merekam rute gps · ketuk untuk melihat jalur" else "menghitung langkah")
                .setOngoing(true).setContentIntent(open).addAction(0, "jeda", action(1, "pause"))
            if (gps) builder.addAction(0, "selesai", action(2, "finish"))
            if (Build.VERSION.SDK_INT >= 29) {
                var types = if (gps) ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION else 0
                if (Build.VERSION.SDK_INT >= 34 && sensor != null) {
                    types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH
                }
                startForeground(20, builder.build(), types)
            } else startForeground(20, builder.build())

            total = intent.getIntExtra("steps", 0)
            previous = null
            started = SystemClock.elapsedRealtime()
            lastStamp = SystemClock.elapsedRealtimeNanos()
            carried = intent.getLongExtra("elapsed", 0L)
            val continuing = state.getString("id", null) == id
            if (!continuing && spool(this).exists()) check(spool(this).delete())
            if (continuing && gps && spool(this).exists()) {
                RandomAccessFile(spool(this), "rw").use { file ->
                    var length = file.length()
                    while (length > 0) {
                        file.seek(length - 1)
                        if (file.read() == 10) break
                        length--
                    }
                    if (length != file.length()) file.setLength(length)
                }
            }
            segment = if (continuing) state.getInt("segmentNo", 0) + 1 else 1
            val counting = sensor != null && sensors.registerListener(this, sensor, SensorManager.SENSOR_DELAY_NORMAL)
            check(gps || counting)
            if (gps) locations.requestLocationUpdates(LocationManager.GPS_PROVIDER, 1500L, 0f, this)
            state.edit().putString("id", id).putInt("steps", total).putBoolean("counting", counting)
                .putLong("elapsed", carried).putInt("segmentNo", segment).putLong("ended", 0L).apply()
            current = this
            if (gps) handler.post(checkpoint)
        } catch (_: RuntimeException) { finishWalk() }
        catch (_: IOException) { finishWalk() }
        val reply = pending
        pending = null
        reply?.invoke(current === this)
        return START_NOT_STICKY
    }

    override fun onLocationChanged(fix: Location) {
        if (current !== this || !gps) return
        val stamp = fix.elapsedRealtimeNanos / 1000000
        if (stamp < started || SystemClock.elapsedRealtime() - stamp > 6000) return
        val speed = if (fix.hasSpeed()) fix.speed else -1f
        val time = System.currentTimeMillis() - (SystemClock.elapsedRealtime() - stamp)
        if (!fix.hasAccuracy() || fix.accuracy !in 0.1f..20f) {
            append("$time,$stamp,$segment,0,0,0,-1")
        } else {
            append("$time,$stamp,$segment,${fix.latitude},${fix.longitude},${fix.accuracy},$speed")
        }
    }

    private fun append(row: String) {
        try {
            spool(this).appendText(row + "\n")
        } catch (_: IOException) { finishWalk() }
    }

    override fun onProviderDisabled(provider: String) {
        if (current === this && gps) {
            append("${System.currentTimeMillis()},${SystemClock.elapsedRealtime()},$segment,0,0,0,-1")
            segment++
            state.edit().putInt("segmentNo", segment).apply()
        }
    }
    override fun onProviderEnabled(provider: String) {}
    @Deprecated("Legacy Android")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}

    override fun onSensorChanged(event: SensorEvent) {
        if (current !== this || event.timestamp <= lastStamp) return
        lastStamp = event.timestamp
        val count = event.values[0].toInt()
        previous?.let {
            if (count < it && !gps) { finishWalk(); return }
            total += (count - it).coerceAtLeast(0)
            state.edit().putInt("steps", total).apply()
        }
        previous = count
    }
    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    private fun releaseSensors() {
        handler.removeCallbacks(checkpoint)
        sensors.unregisterListener(this)
        if (gps) runCatching { locations.removeUpdates(this) }
        if (current === this) current = null
    }
    fun finishWalk(done: Boolean = false) {
        if (current === this) {
            state.edit().putLong("elapsed", elapsed)
                .putLong("ended", if (done) System.currentTimeMillis() else 0L).apply()
        }
        releaseSensors()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }
    override fun onDestroy() {
        releaseSensors()
        super.onDestroy()
    }
}
