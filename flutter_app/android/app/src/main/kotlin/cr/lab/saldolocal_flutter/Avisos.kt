package cr.lab.saldolocal_flutter

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteDatabase
import android.net.Uri
import android.os.Build
import android.util.Log

internal object Avisos {
    private const val CANAL = "saldo.recordatorios"
    private const val DIA = 86_400_000L

    private data class Recordatorio(
        val libro: String, val id: String, val mensaje: String, val fecha: Long, val dias: Int
    )

    fun permitido(context: Context): Boolean {
        val manager = context.getSystemService(NotificationManager::class.java)
        val canalHabilitado = Build.VERSION.SDK_INT < 26 ||
            manager.getNotificationChannel(CANAL)?.importance != NotificationManager.IMPORTANCE_NONE
        return manager.areNotificationsEnabled() && canalHabilitado
    }

    private fun consultar(context: Context, libro: String? = null, id: String? = null): List<Recordatorio> {
        val archivo = context.getDatabasePath("saldo-local.db")
        if (!archivo.exists()) return emptyList()
        val filtro = if (libro != null && id != null) "libro=? AND id=?" else null
        val args = if (libro != null && id != null) arrayOf(libro, id) else null
        return SQLiteDatabase.openDatabase(archivo.path, null, SQLiteDatabase.OPEN_READONLY).use { db ->
            db.query("recordatorios", arrayOf("libro", "id", "mensaje", "fecha_hora", "dias"),
                filtro, args, null, null, null).use { cursor ->
                buildList {
                    while (cursor.moveToNext()) {
                        val fecha = cursor.getString(3).toLongOrNull() ?: continue
                        add(Recordatorio(cursor.getString(0), cursor.getString(1),
                            cursor.getString(2), fecha, cursor.getInt(4)))
                    }
                }
            }
        }
    }

    private fun ruta(libro: String, id: String): Uri = Uri.Builder().scheme("saldo")
        .authority("recordatorio").appendPath(libro).appendPath(id).build()

    private fun intent(context: Context, libro: String, id: String): Intent =
        Intent(context, ReceptorAvisos::class.java).setData(ruta(libro, id))

    private fun siguiente(r: Recordatorio, ahora: Long): Long? {
        if (r.fecha > ahora) return r.fecha
        if (r.dias !in listOf(1, 7)) return null
        val intervalo = r.dias * DIA
        return r.fecha + ((ahora - r.fecha) / intervalo + 1) * intervalo
    }

    private fun programar(context: Context, r: Recordatorio, reemplazar: Boolean = false) {
        val token = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_ONE_SHOT
        if (!reemplazar && PendingIntent.getBroadcast(context, 0, intent(context, r.libro, r.id),
                token or PendingIntent.FLAG_NO_CREATE) != null) return
        val proxima = siguiente(r, System.currentTimeMillis()) ?: return
        val accion = intent(context, r.libro, r.id).putExtra("programado", proxima)
        val aviso = PendingIntent.getBroadcast(context, 0, accion,
            token or PendingIntent.FLAG_UPDATE_CURRENT)
        context.getSystemService(AlarmManager::class.java)
            .setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, proxima, aviso)
    }

    fun sincronizar(context: Context, libro: String? = null, id: String? = null) {
        consultar(context, libro, id).forEach { programar(context, it) }
    }

    fun cancelar(context: Context, libro: String, id: String) {
        val aviso = PendingIntent.getBroadcast(context, 0, intent(context, libro, id),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_NO_CREATE)
        if (aviso != null) {
            context.getSystemService(AlarmManager::class.java).cancel(aviso)
            aviso.cancel()
        }
        context.getSystemService(NotificationManager::class.java)
            .cancel(ruta(libro, id).toString(), 0)
    }

    fun entregar(context: Context, intent: Intent) {
        val claves = intent.data?.pathSegments ?: return
        if (claves.size != 2) return
        val programado = intent.getLongExtra("programado", 0)
        if (programado < 1 || programado > System.currentTimeMillis()) return
        val r = consultar(context, claves[0], claves[1]).singleOrNull() ?: return
        if (r.dias > 0) programar(context, r, reemplazar = true)
        if (!permitido(context) || (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)) return

        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(CANAL, "Recordatorios",
                NotificationManager.IMPORTANCE_DEFAULT))
        }
        val abrir = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_IMMUTABLE)
        @Suppress("DEPRECATION")
        val aviso = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CANAL)
            else Notification.Builder(context)
        manager.notify(ruta(r.libro, r.id).toString(), 0, aviso
            .setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentTitle("Saldo Local").setContentText(r.mensaje)
            .setContentIntent(abrir).setAutoCancel(true).build())
    }
}

class ReceptorAvisos : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            if (intent.action == Intent.ACTION_BOOT_COMPLETED) Avisos.sincronizar(context)
            else Avisos.entregar(context, intent)
        } catch (error: RuntimeException) {
            Log.w("SaldoAvisos", "No se pudo procesar el recordatorio", error)
        }
    }
}
