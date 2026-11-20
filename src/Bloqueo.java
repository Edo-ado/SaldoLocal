package cr.lab.saldolocal;

import android.app.Activity;
import android.app.KeyguardManager;
import android.hardware.biometrics.BiometricManager;
import android.hardware.biometrics.BiometricPrompt;
import android.os.Build;
import android.os.CancellationSignal;
import android.view.View;
import android.webkit.WebView;
import android.widget.Toast;

// Controla el acceso al WebView mediante la autenticación del dispositivo.
final class Bloqueo {
  private final Activity activity;
  private final WebView web;
  private boolean needsUnlock = true;
  private boolean prompting;

  Bloqueo(Activity activity, WebView web) { this.activity = activity; this.web = web; }

  boolean enabled() { return activity.getPreferences(0).getBoolean("bloqueo", false); }

  void background() {
    if (enabled() && !prompting) {
      needsUnlock = true;
      web.setVisibility(View.INVISIBLE);
    }
  }

  void resume() {
    if (enabled() && needsUnlock && !prompting) authenticate(true, false);
  }

  void toggle() {
    if (Build.VERSION.SDK_INT < 30 || !activity.getSystemService(KeyguardManager.class).isDeviceSecure()) {
      Toast.makeText(activity,"El dispositivo necesita un bloqueo de pantalla configurado.",Toast.LENGTH_LONG).show();
      return;
    }
    authenticate(!enabled(), true);
  }

  // Autentica antes de mostrar el contenido o cambiar la preferencia de bloqueo.
  private void authenticate(boolean enabledAfter, boolean changing) {
    if (Build.VERSION.SDK_INT < 30 || prompting) return;
    prompting = true;
    BiometricPrompt prompt = new BiometricPrompt.Builder(activity)
      .setTitle("Desbloquear Saldo Local")
      .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG | BiometricManager.Authenticators.DEVICE_CREDENTIAL)
      .build();
    prompt.authenticate(new CancellationSignal(),activity.getMainExecutor(),new BiometricPrompt.AuthenticationCallback(){
      @Override public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult result){
        prompting=false;needsUnlock=false;web.setVisibility(View.VISIBLE);
        if (changing) {
          activity.getPreferences(0).edit().putBoolean("bloqueo",enabledAfter).apply();
          Toast.makeText(activity,enabledAfter?"Bloqueo activado":"Bloqueo desactivado",Toast.LENGTH_SHORT).show();
        }
      }
      @Override public void onAuthenticationError(int code,CharSequence message){
        prompting=false;
        if (!changing || enabled()) activity.finish();
        else Toast.makeText(activity,message,Toast.LENGTH_SHORT).show();
      }
    });
  }
}
