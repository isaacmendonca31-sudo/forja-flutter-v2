package com.example.forja

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibrationAttributes
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "forja/haptics")
            .setMethodCallHandler { call, result ->
                if (call.method == "vibrar") {
                    val tempos = (call.argument<List<Number>>("tempos") ?: emptyList())
                        .map { it.toLong() }.toLongArray()
                    val amplitudes = (call.argument<List<Number>>("amplitudes") ?: emptyList())
                        .map { it.toInt() }.toIntArray()
                    vibrar(tempos, amplitudes)
                    result.success(null)
                } else if (call.method == "agendarDescanso") {
                    val quando = call.argument<Number>("quando")?.toLong()
                    if (quando != null) agendarDescanso(quando)
                    result.success(null)
                } else if (call.method == "fimDescanso") {
                    val fim = getSharedPreferences("forja_descanso", MODE_PRIVATE)
                        .getLong("fim", 0L)
                    result.success(fim)
                } else if (call.method == "cancelarDescanso") {
                    cancelarDescanso()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun descansoIntent(): PendingIntent {
        val intent = Intent(this, RestReceiver::class.java)
        return PendingIntent.getBroadcast(
            this, 42, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun agendarDescanso(quando: Long) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7)
        }
        RestReceiver.mostrarCronometro(this, quando)
        val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pending = descansoIntent()
        val exato = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarm.canScheduleExactAlarms()
        if (exato) {
            alarm.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quando, pending)
        } else {
            alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, quando, pending)
        }
    }

    private fun cancelarDescanso() {
        val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarm.cancel(descansoIntent())
        RestReceiver.esconderCronometro(this)
    }

    private fun vibrar(tempos: LongArray, amplitudes: IntArray) {
        if (tempos.isEmpty()) return
        val vibrator: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            manager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            amplitudes.size == tempos.size
        ) {
            val effect = VibrationEffect.createWaveform(tempos, amplitudes, -1)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                // Como alarme: nao passa pelo feedback ao toque do sistema,
                // que no Poco/HyperOS pode estar desligado e calar o app.
                val attrs = VibrationAttributes.createForUsage(
                    VibrationAttributes.USAGE_ALARM
                )
                vibrator.vibrate(effect, attrs)
            } else {
                vibrator.vibrate(effect)
            }
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(tempos, -1)
        }
    }
}
