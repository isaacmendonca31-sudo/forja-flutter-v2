package com.example.forja

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat

/// Dispara no fim do descanso mesmo com o app fechado ou a tela bloqueada:
/// o AlarmManager acorda este receiver, que posta a notificação com o
/// padrão de vibração de notificação importante.
class RestReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_PULAR) {
            val alarm = context.getSystemService(Context.ALARM_SERVICE)
                as android.app.AlarmManager
            val pending = PendingIntent.getBroadcast(
                context, 42, Intent(context, RestReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            alarm.cancel(pending)
            esconderCronometro(context)
            return
        }
        esconderCronometro(context)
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

    companion object {
        const val CHANNEL_ID = "forja_descanso"
        const val CHANNEL_TIMER_ID = "forja_descanso_timer"
        const val NOTIFICATION_ID = 42
        const val TIMER_NOTIFICATION_ID = 43
        const val ACTION_PULAR = "com.example.forja.PULAR_DESCANSO"
        val PATTERN = longArrayOf(0, 400, 150, 400, 150, 650)

        /// Notificação flutuante e fixa com a contagem regressiva do
        /// descanso: simples, só o tempo e o botão de pular.
        fun mostrarCronometro(context: Context, fim: Long) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_TIMER_ID,
                        "Descanso em andamento",
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        description = "Contagem regressiva do descanso"
                        setShowBadge(false)
                    }
                )
            }
            val openApp = PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val pular = PendingIntent.getBroadcast(
                context, 43,
                Intent(context, RestReceiver::class.java).apply {
                    action = ACTION_PULAR
                },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val notification = NotificationCompat.Builder(context, CHANNEL_TIMER_ID)
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle("Descansando")
                .setContentText("Toque pra voltar ao treino")
                .setWhen(fim)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setContentIntent(openApp)
                .addAction(0, "Pular", pular)
                .build()
            manager.notify(TIMER_NOTIFICATION_ID, notification)
        }

        fun esconderCronometro(context: Context) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
            manager.cancel(TIMER_NOTIFICATION_ID)
        }
    }
}
