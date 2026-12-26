package com.dimsseung.nemu

import android.app.*
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.*
import android.os.Build
import android.os.SystemClock

class WalkService : Service(), SensorEventListener {
    companion object {
        var pending: ((Boolean) -> Unit)? = null
        var current: WalkService? = null
            private set
    }
    private val sensors by lazy { getSystemService(SensorManager::class.java) }
    private val state by lazy { getSharedPreferences("walk", MODE_PRIVATE) }
    private var previous: Int? = null
    private var total = 0
    private var lastStamp = 0L

    override fun onBind(intent: Intent?) = null
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "stop" || intent == null) {
            finishWalk()
            return START_NOT_STICKY
        }
        try {
            val channel = "journey"
            val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
            val stop = PendingIntent.getService(this, 1, Intent(this, WalkService::class.java).setAction("stop"), PendingIntent.FLAG_IMMUTABLE)
            if (Build.VERSION.SDK_INT >= 26) {
                getSystemService(NotificationManager::class.java).createNotificationChannel(
                    NotificationChannel(channel, "Jalan bersama", NotificationManager.IMPORTANCE_LOW))
            }
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, channel) else Notification.Builder(this)
            val notice = builder.setSmallIcon(R.drawable.nemu).setContentTitle("Nemu · Jalan bersama")
                .setContentText("Menghitung langkah. Buka untuk pulang.").setOngoing(true)
                .setContentIntent(open).addAction(0, "Berhenti", stop).build()
            if (Build.VERSION.SDK_INT >= 34) startForeground(20, notice, ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH)
            else startForeground(20, notice)
            total = intent.getIntExtra("steps", 0)
            previous = null
            lastStamp = SystemClock.elapsedRealtimeNanos()
            state.edit().putString("id", intent.getStringExtra("id")).putInt("steps", total)
                .putLong("segment", lastStamp).apply()
            val sensor = sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
            if (sensor != null && sensors.registerListener(this, sensor, SensorManager.SENSOR_DELAY_NORMAL)) {
                current = this
            } else finishWalk()
        } catch (_: RuntimeException) { finishWalk() }
        val reply = pending
        pending = null
        reply?.invoke(current === this)
        return START_NOT_STICKY
    }
    override fun onSensorChanged(event: SensorEvent) {
        if (current !== this || event.timestamp <= lastStamp) return
        lastStamp = event.timestamp
        val count = event.values[0].toInt()
        previous?.let {
            if (count < it) { finishWalk(); return }
            total += count - it
            state.edit().putInt("steps", total).apply()
        }
        previous = count
    }
    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    fun finishWalk() {
        sensors.unregisterListener(this)
        if (current === this) current = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }
    override fun onDestroy() {
        sensors.unregisterListener(this)
        if (current === this) current = null
        super.onDestroy()
    }
}
