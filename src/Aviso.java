package cr.lab.saldolocal;

import android.app.*;
import android.content.*;
import android.net.Uri;

// Recibe alarmas locales y muestra las notificaciones de recordatorios.
public class Aviso extends BroadcastReceiver {
  // Una hora cero cancela la alarma; los ciclos se programan de forma inexacta.
  static void programar(Context context, String id, String texto, long hora, int dias) {
    Intent intent = new Intent(context, Aviso.class).setData(Uri.parse("saldo:aviso/" + Uri.encode(id)));
    intent.putExtra("texto", texto);
    PendingIntent sender = PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    AlarmManager alarm = context.getSystemService(AlarmManager.class);
    alarm.cancel(sender);
    if (hora > 0 && dias > 0) alarm.setInexactRepeating(AlarmManager.RTC_WAKEUP, hora, AlarmManager.INTERVAL_DAY * dias, sender);
    else if (hora > 0) alarm.set(AlarmManager.RTC_WAKEUP, hora, sender);
  }
  @Override public void onReceive(Context context, Intent intent) {
    NotificationManager manager = context.getSystemService(NotificationManager.class);
    manager.createNotificationChannel(new NotificationChannel("agenda", "Recordatorios", NotificationManager.IMPORTANCE_DEFAULT));
    PendingIntent launch = PendingIntent.getActivity(context,0,new Intent(context, Main.class),PendingIntent.FLAG_IMMUTABLE);
    Notification notice = new Notification.Builder(context, "agenda").setSmallIcon(android.R.drawable.ic_popup_reminder)
      .setContentTitle("Saldo Local").setContentText(intent.getStringExtra("texto")).setContentIntent(launch).setAutoCancel(true).build();
    manager.notify(intent.getDataString().hashCode(),notice);
  }
}
