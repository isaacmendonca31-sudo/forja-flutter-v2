package com.example.forja

import android.content.Context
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
                } else {
                    result.notImplemented()
                }
            }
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
