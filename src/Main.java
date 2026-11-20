package cr.lab.saldolocal;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.*;
import android.widget.Toast;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;

// Aloja la interfaz local y conecta el WebView con servicios de Android.
public class Main extends Activity {
  private WebView web;
  private Bloqueo bloqueo;
  private ValueCallback<Uri[]> selected;
  private String pending;
  @Override public void onCreate(Bundle state) {
    super.onCreate(state);
    getWindow().setStatusBarColor(0xff50349b);
    web = new WebView(this);
    bloqueo = new Bloqueo(this,web);
    if (bloqueo.enabled()) web.setVisibility(android.view.View.INVISIBLE);
    web.getSettings().setJavaScriptEnabled(true);
    web.getSettings().setDomStorageEnabled(true);
    web.getSettings().setAllowFileAccess(false);
    web.getSettings().setAllowContentAccess(false);
    web.setWebViewClient(new WebViewClient() {
      @Override public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest req) { return true; }
    });
    web.setWebChromeClient(new WebChromeClient() {
      @Override public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> cb, FileChooserParams params) {
        if (selected != null) selected.onReceiveValue(null);
        selected = cb;
        startActivityForResult(params.createIntent(), 10);
        return true;
      }
    });
    web.addJavascriptInterface(this, "Archivos");
    setContentView(web);
    web.loadUrl("file:///android_asset/index.html");
  }
  // Pide al usuario un destino y conserva el contenido hasta recibir la respuesta.
  @JavascriptInterface public void guardar(String name, String data) {
    runOnUiThread(() -> {
      pending = data;
      Intent intent = new Intent(Intent.ACTION_CREATE_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE);
      intent.setType(name.endsWith(".csv") ? "text/csv" : "application/json");
      intent.putExtra(Intent.EXTRA_TITLE, name);
      startActivityForResult(intent, 11);
    });
  }
  @JavascriptInterface public void configurarBloqueo() { runOnUiThread(() -> bloqueo.toggle()); }
  @Override protected void onStop() { bloqueo.background(); super.onStop(); }
  @Override protected void onResume() { super.onResume(); bloqueo.resume(); }
  // Programa o cancela un recordatorio y solicita el permiso cuando corresponde.
  @JavascriptInterface public void aviso(String id, String texto, long hora, int dias, boolean pedirPermiso) {
    runOnUiThread(() -> {
      if (pedirPermiso && android.os.Build.VERSION.SDK_INT >= 33 &&
          checkSelfPermission("android.permission.POST_NOTIFICATIONS") != android.content.pm.PackageManager.PERMISSION_GRANTED)
        requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 20);
      Aviso.programar(this,id,texto,hora,dias);
    });
  }
  // Entrega al WebView el archivo elegido o escribe la exportación solicitada.
  @Override protected void onActivityResult(int request, int result, Intent data) {
    super.onActivityResult(request,result,data);
    if (request == 10 && selected != null) {
      selected.onReceiveValue(FileChooserParamsResult(result,data));
      selected = null;
    } else if (request == 11 && result == RESULT_OK && data != null && pending != null) {
      try (OutputStream out = getContentResolver().openOutputStream(data.getData(), "wt")) {
        out.write(pending.getBytes(StandardCharsets.UTF_8));
        Toast.makeText(this,"Archivo guardado",Toast.LENGTH_SHORT).show();
      } catch (Exception e) { Toast.makeText(this,"No se pudo guardar el archivo",Toast.LENGTH_LONG).show(); }
    }
    pending = null;
  }
  private Uri[] FileChooserParamsResult(int result, Intent data) {
    return WebChromeClient.FileChooserParams.parseResult(result,data);
  }
  @Override public void onBackPressed() {
    web.evaluateJavascript("window.volver && volver()", value -> { if (!"true".equals(value)) finish(); });
  }
}
