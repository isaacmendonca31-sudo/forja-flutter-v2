package com.example.forja

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.widget.RemoteViews
import android.os.Bundle
import androidx.core.app.NotificationCompat
import io.github.d4viddf.hyperisland_kit.HyperAction
import io.github.d4viddf.hyperisland_kit.HyperIslandNotification
import io.github.d4viddf.hyperisland_kit.HyperPicture
import io.github.d4viddf.hyperisland_kit.models.TimerInfo

/// Serviço em primeiro plano que atualiza a notificação do descanso a
/// cada segundo. Sem ele, o HyperOS segura o cronômetro da notificação
/// e o tempo pula de 2 em 2 segundos.
class RestService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var fim: Long = 0L
    private var total: Long = 1L

    private val tick = object : Runnable {
        override fun run() {
            val prefs = getSharedPreferences("forja_descanso", MODE_PRIVATE)
            fim = prefs.getLong("fim", fim)
            if (fim <= System.currentTimeMillis()) {
                stopSelf()
                return
            }
            // Na Hyper Island a contagem é do sistema: republicar a
            // notificação a cada segundo faz a ilha reexpandir. Só
            // atualiza no fallback, sem ilha.
            val ilha = try {
                HyperIslandNotification.isSupported(this@RestService)
            } catch (e: Exception) {
                false
            }
            if (!ilha) {
                val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
                manager.notify(RestReceiver.TIMER_NOTIFICATION_ID, montar())
            }
            handler.postDelayed(this, 1000)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        fim = intent?.getLongExtra("fim", 0L) ?: 0L
        total = maxOf(1L, fim - System.currentTimeMillis())
        criarCanal()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                RestReceiver.TIMER_NOTIFICATION_ID, montar(),
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(RestReceiver.TIMER_NOTIFICATION_ID, montar())
        }
        handler.removeCallbacks(tick)
        handler.postDelayed(tick, 1000)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun criarCanal() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(
            NotificationChannel(
                RestReceiver.CHANNEL_TIMER_ID,
                "Descanso em andamento",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Contagem regressiva do descanso"
                setShowBadge(false)
            }
        )
    }

    private fun montar(): Notification {
        val restante = maxOf(0L, fim - System.currentTimeMillis())
        val segundos = (restante + 999) / 1000
        val texto = "%d:%02d".format(segundos / 60, segundos % 60)
        val views = RemoteViews(packageName, R.layout.notification_descanso)
        views.setTextViewText(R.id.notif_tempo, texto)
        views.setProgressBar(
            R.id.notif_progresso, 100,
            (restante * 100 / total).toInt().coerceIn(0, 100), false
        )
        fun acao(code: Int, action: String) = PendingIntent.getBroadcast(
            this, code,
            Intent(this, RestReceiver::class.java).apply { this.action = action },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.notif_menos, acao(44, RestReceiver.ACTION_MENOS))
        views.setOnClickPendingIntent(R.id.notif_mais, acao(45, RestReceiver.ACTION_MAIS))
        views.setOnClickPendingIntent(R.id.notif_pular, acao(43, RestReceiver.ACTION_PULAR))
        val openApp = PendingIntent.getActivity(
            this, 0,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = NotificationCompat.Builder(this, RestReceiver.CHANNEL_TIMER_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Descanso")
            .setContentText(texto)
            .setCustomContentView(views)
            .setCustomBigContentView(views)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setSilent(true)
            .setContentIntent(openApp)
        // Hyper Island do HyperOS: mesmo mecanismo do timer nativo da
        // Xiaomi. Se o aparelho não suportar, fica a notificação custom.
        try {
            if (HyperIslandNotification.isSupported(this)) {
                val hyper = HyperIslandNotification.Builder(this, "forja_descanso", "Descanso")
                    .addPicture(HyperPicture("forja_icon", this, R.mipmap.ic_launcher))
                    .setChatInfo(
                        title = "Descanso",
                        timer = TimerInfo(
                            -1, fim,
                            System.currentTimeMillis(),
                            System.currentTimeMillis()
                        ),
                        pictureKey = "forja_icon"
                    )
                    .addAction(HyperAction(
                        key = "menos", title = "-15s",
                        pendingIntent = acao(44, RestReceiver.ACTION_MENOS),
                        actionIntentType = 1
                    ))
                    .addAction(HyperAction(
                        key = "mais", title = "+15s",
                        pendingIntent = acao(45, RestReceiver.ACTION_MAIS),
                        actionIntentType = 1
                    ))
                    .addAction(HyperAction(
                        key = "pular", title = "Pular",
                        pendingIntent = acao(43, RestReceiver.ACTION_PULAR),
                        actionIntentType = 1
                    ))
                    .setBigIslandCountdown(fim, "forja_icon")
                    .setIslandConfig(priority = 1, dismissible = false)
                val extras = Bundle()
                extras.putString("miui.focus.param", hyper.buildJsonParam())
                extras.putAll(hyper.buildResourceBundle())
                builder.addExtras(extras)
            }
        } catch (e: Exception) {
            // Sem ilha, segue com a notificação customizada.
        }
        return builder.build()
    }

    companion object {
        fun iniciar(context: Context, fim: Long) {
            val intent = Intent(context, RestService::class.java)
                .putExtra("fim", fim)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun parar(context: Context) {
            context.stopService(Intent(context, RestService::class.java))
        }
    }
}
