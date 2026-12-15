package com.example.forja

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat

/// Dispara no fim do descanso mesmo com o app fechado ou a tela bloqueada:
/// o AlarmManager acorda este receiver, que posta a notificação com o
/// padrão de vibração de notificação importante.
class RestReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_MAIS || intent.action == ACTION_MENOS) {
            val prefs = context.getSharedPreferences("forja_descanso", Context.MODE_PRIVATE)
            val atual = prefs.getLong("fim", 0L)
            if (atual > 0L) {
                val delta = if (intent.action == ACTION_MAIS) 15_000L else -15_000L
                val novo = maxOf(System.currentTimeMillis() + 1_000L, atual + delta)
                prefs.edit().putLong("fim", novo).apply()
                reagendar(context, novo)
                mostrarCronometro(context, novo)
            }
            return
        }
        if (intent.action == ACTION_PULAR) {
            val alarm = context.getSystemService(Context.ALARM_SERVICE)
                as android.app.AlarmManager
            val pending = PendingIntent.getBroadcast(
                context, 42, Intent(context, RestReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            alarm.cancel(pending)
            context.getSharedPreferences("forja_descanso", Context.MODE_PRIVATE)
                .edit().putLong("fim", 0L).apply()
            vibrarComoAlarme(context)
            esconderCronometro(context)
            return
        }
        esconderCronometro(context)
        vibrarComoAlarme(context)
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Fim do descanso",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Avisa quando o descanso entre séries termina"
                enableVibration(true)
                vibrationPattern = PATTERN
            }
            manager.createNotificationChannel(channel)
        }
        val openApp = PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("Descanso acabou")
            .setContentText("Bora pra próxima série.")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVibrate(PATTERN)
            .setAutoCancel(true)
            .setContentIntent(openApp)
            .build()
        manager.notify(NOTIFICATION_ID, notification)
    }

    /// Vibra direto pelo Vibrator como alarme: não passa pelo feedback
    /// háptico/toque do sistema, então funciona com ele desligado.
    private fun vibrarComoAlarme(context: Context) {
        val vibrator: android.os.Vibrator =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = context.getSystemService(
                    Context.VIBRATOR_MANAGER_SERVICE
                ) as android.os.VibratorManager
                manager.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                context.getSystemService(Context.VIBRATOR_SERVICE)
                    as android.os.Vibrator
            }
        if (!vibrator.hasVibrator()) return
        val amplitudes = intArrayOf(0, 255, 0, 255, 0, 255)
        val effect = android.os.VibrationEffect.createWaveform(PATTERN, amplitudes, -1)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val attrs = android.os.VibrationAttributes.createForUsage(
                android.os.VibrationAttributes.USAGE_ALARM
            )
            vibrator.vibrate(effect, attrs)
        } else {
            vibrator.vibrate(effect)
        }
    }

    companion object {
        const val CHANNEL_ID = "forja_descanso"
        const val CHANNEL_TIMER_ID = "forja_descanso_timer_v2"
        const val NOTIFICATION_ID = 42
        const val TIMER_NOTIFICATION_ID = 43
        const val ACTION_PULAR = "com.example.forja.PULAR_DESCANSO"
        const val ACTION_MAIS = "com.example.forja.MAIS_DESCANSO"
        const val ACTION_MENOS = "com.example.forja.MENOS_DESCANSO"

        fun reagendar(context: Context, fim: Long) {
            val alarm = context.getSystemService(Context.ALARM_SERVICE)
                as android.app.AlarmManager
            val pending = PendingIntent.getBroadcast(
                context, 42, Intent(context, RestReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val exato = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                alarm.canScheduleExactAlarms()
            if (exato) {
                alarm.setExactAndAllowWhileIdle(
                    android.app.AlarmManager.RTC_WAKEUP, fim, pending
                )
            } else {
                alarm.setAndAllowWhileIdle(
                    android.app.AlarmManager.RTC_WAKEUP, fim, pending
                )
            }
        }
        val PATTERN = longArrayOf(0, 400, 150, 400, 150, 650)

        /// Notificação flutuante com a contagem regressiva, atualizada
        /// a cada segundo pelo RestService.
        fun mostrarCronometro(context: Context, fim: Long) {
            context.getSharedPreferences("forja_descanso", Context.MODE_PRIVATE)
                .edit().putLong("fim", fim).apply()
            RestService.iniciar(context, fim)
        }

        fun esconderCronometro(context: Context) {
            RestService.parar(context)
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            manager.cancel(TIMER_NOTIFICATION_ID)
        }
    }
}
