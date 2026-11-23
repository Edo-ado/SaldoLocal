package cr.lab.saldolocal_flutter

import android.Manifest
import android.content.Intent
import android.provider.Settings
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val integracion by lazy { Integracion(this) }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        integracion.aplicarPrivacidad()
        super.onCreate(savedInstanceState)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!integracion.recibir(requestCode, resultCode, data)) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onDestroy() {
        integracion.cerrar()
        super.onDestroy()
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "saldo/integracion")
            .setMethodCallHandler(integracion::manejar)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "saldo/recordatorios")
            .setMethodCallHandler { call, result ->
                val libro = call.argument<String>("libro")
                val id = call.argument<String>("id")
                try {
                    when (call.method) {
                        "permitido" -> result.success(Avisos.permitido(this))
                        "sincronizar" -> {
                            Avisos.sincronizar(this, libro, id)
                            result.success(null)
                        }
                        "solicitarPermiso" -> {
                            val estado = getSharedPreferences("saldo_permisos", MODE_PRIVATE)
                            val faltaPermiso = Build.VERSION.SDK_INT >= 33 &&
                                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                                android.content.pm.PackageManager.PERMISSION_GRANTED
                            if (faltaPermiso && (!estado.getBoolean("avisos_solicitados", false) ||
                                shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS))) {
                                estado.edit().putBoolean("avisos_solicitados", true).apply()
                                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
                            } else if (!Avisos.permitido(this) && Build.VERSION.SDK_INT >= 26) {
                                startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName))
                            }
                            result.success(null)
                        }
                        "cancelar" -> {
                            requireNotNull(libro)
                            requireNotNull(id)
                            Avisos.cancelar(this, libro, id)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: RuntimeException) {
                    result.error("recordatorio", "No se pudo sincronizar con Android.", null)
                }
            }
    }
}
