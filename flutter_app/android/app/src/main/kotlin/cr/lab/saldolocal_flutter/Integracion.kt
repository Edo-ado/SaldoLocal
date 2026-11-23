package cr.lab.saldolocal_flutter

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.net.Uri
import android.os.Build
import android.os.CancellationSignal
import android.view.WindowManager
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors
import org.json.JSONArray
import org.json.JSONObject

internal class Integracion(private val actividad: Activity) {
    private val io = Executors.newSingleThreadExecutor()
    private val preferencias = actividad.getSharedPreferences("proteccion", Activity.MODE_PRIVATE)
    private var documento: Documento? = null
    private var autenticando = false
    private var web: WebView? = null
    private data class Documento(val resultado: MethodChannel.Result, val bytes: ByteArray?, val imagen: Boolean)

    fun bloqueoActivo(): Boolean = preferencias.getBoolean("activo",
        actividad.packageName == "cr.lab.saldolocal" &&
            actividad.getSharedPreferences("Main", Activity.MODE_PRIVATE).getBoolean("bloqueo", false))

    fun aplicarPrivacidad() {
        if (bloqueoActivo()) actividad.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else actividad.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    fun manejar(call: MethodCall, resultado: MethodChannel.Result) {
        try {
            when (call.method) {
                "bloqueoActivo" -> resultado.success(bloqueoActivo())
                "autenticar" -> autenticar(resultado, null)
                "configurarBloqueo" -> autenticar(resultado, !bloqueoActivo())
                "datosWebView" -> extraer(resultado)
                "elegir", "exportar", "imagen" -> documento(call, resultado)
                else -> resultado.notImplemented()
            }
        } catch (_: Exception) {
            resultado.error("integracion", "No se pudo abrir el servicio de Android.", null)
        }
    }

    private fun autenticar(resultado: MethodChannel.Result, cambio: Boolean?) {
        if (Build.VERSION.SDK_INT < 30 ||
            !actividad.getSystemService(KeyguardManager::class.java).isDeviceSecure) {
            resultado.error("credenciales", "Configurá un PIN, patrón o contraseña en Android 11 o posterior.", null)
            return
        }
        if (autenticando) {
            resultado.success(false)
            return
        }
        val prompt = BiometricPrompt.Builder(actividad)
            .setTitle(if (cambio == true) "Activar bloqueo" else "Desbloquear Saldo Local")
            .setAllowedAuthenticators(BiometricManager.Authenticators.BIOMETRIC_STRONG or
                BiometricManager.Authenticators.DEVICE_CREDENTIAL)
            .build()
        autenticando = true
        try {
            prompt.authenticate(CancellationSignal(), actividad.mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                        autenticando = false
                        if (cambio != null) preferencias.edit().putBoolean("activo", cambio).apply()
                        aplicarPrivacidad()
                        resultado.success(true)
                    }
                    override fun onAuthenticationError(code: Int, message: CharSequence) {
                        autenticando = false
                        resultado.success(false)
                    }
                })
        } catch (error: Exception) {
            autenticando = false
            throw error
        }
    }

    private fun documento(call: MethodCall, resultado: MethodChannel.Result) {
        if (documento != null) {
            resultado.error("selector", "Ya hay un selector abierto.", null)
            return
        }
        val imagen = call.method == "imagen"
        val guardar = call.method == "exportar"
        val bytes = if (guardar) requireNotNull(call.argument<ByteArray>("bytes")) else null
        val mime = if (imagen) "image/*" else call.argument<String>("mime") ?: "*/*"
        val intent = Intent(if (guardar) Intent.ACTION_CREATE_DOCUMENT else Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE).setType(mime)
        if (guardar) intent.putExtra(Intent.EXTRA_TITLE, call.argument<String>("nombre"))
        documento = Documento(resultado, bytes, imagen)
        try {
            actividad.startActivityForResult(intent, SELECTOR)
        } catch (error: RuntimeException) {
            documento = null
            throw error
        }
    }

    fun recibir(request: Int, estado: Int, data: Intent?): Boolean {
        if (request != SELECTOR) return false
        val pendiente = documento ?: return true
        documento = null
        val uri = data?.data
        if (estado != Activity.RESULT_OK || uri == null) {
            pendiente.resultado.success(null)
            return true
        }
        io.execute {
            try {
                val respuesta: Any = when {
                    pendiente.bytes != null -> {
                        requireNotNull(actividad.contentResolver.openOutputStream(uri, "wt"))
                            .use { it.write(pendiente.bytes) }
                        true
                    }
                    pendiente.imagen -> jpeg(uri)
                    else -> requireNotNull(actividad.contentResolver.openInputStream(uri)).use { input ->
                        val salida = ByteArrayOutputStream()
                        val buffer = ByteArray(8192)
                        while (true) {
                            val n = input.read(buffer)
                            if (n < 0) break
                            if (salida.size() + n > MAX_BYTES) {
                                throw IllegalArgumentException("El archivo supera 20 MiB.")
                            }
                            salida.write(buffer, 0, n)
                        }
                        salida.toByteArray()
                    }
                }
                actividad.runOnUiThread { pendiente.resultado.success(respuesta) }
            } catch (error: Exception) {
                val mensaje = when {
                    error is IllegalArgumentException && error.message == "El archivo supera 20 MiB." -> error.message
                    pendiente.imagen -> "La imagen está dañada o tiene un formato incompatible."
                    pendiente.bytes != null -> "No se pudo escribir en el destino elegido."
                    else -> "No se pudo leer el archivo seleccionado."
                }
                actividad.runOnUiThread { pendiente.resultado.error("archivo", mensaje, null) }
            }
        }
        return true
    }

    private fun jpeg(uri: Uri): ByteArray {
        val bitmap = if (Build.VERSION.SDK_INT >= 28) {
            val origen = ImageDecoder.createSource(actividad.contentResolver, uri)
            ImageDecoder.decodeBitmap(origen) { decoder, info, _ ->
                val (w, h) = dimensiones(info.size.width, info.size.height)
                decoder.setTargetSize(w, h)
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            }
        } else {
            val resolver = actividad.contentResolver
            val limites = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            requireNotNull(resolver.openInputStream(uri)).use { BitmapFactory.decodeStream(it, null, limites) }
            val (w, h) = dimensiones(limites.outWidth, limites.outHeight)
            val opciones = BitmapFactory.Options().apply {
                inSampleSize = maxOf(1, maxOf(limites.outWidth, limites.outHeight) / 900)
            }
            val original = requireNotNull(resolver.openInputStream(uri)).use {
                requireNotNull(BitmapFactory.decodeStream(it, null, opciones))
            }
            Bitmap.createScaledBitmap(original, w, h, true).also {
                if (it !== original) original.recycle()
            }
        }
        return try {
            ByteArrayOutputStream().use {
                check(bitmap.compress(Bitmap.CompressFormat.JPEG, 70, it))
                it.toByteArray()
            }
        } finally {
            bitmap.recycle()
        }
    }

    private fun dimensiones(ancho: Int, alto: Int): Pair<Int, Int> {
        require(ancho > 0 && alto > 0)
        val escala = minOf(1.0, 900.0 / maxOf(ancho, alto))
        return maxOf(1, (ancho * escala).toInt()) to maxOf(1, (alto * escala).toInt())
    }

    private fun extraer(resultado: MethodChannel.Result) {
        if (actividad.packageName != "cr.lab.saldolocal") {
            resultado.success(null)
            return
        }
        if (web != null) {
            resultado.error("webview", "Ya hay una lectura de WebView en curso.", null)
            return
        }
        val vista = WebView(actividad)
        web = vista
        var terminado = false
        fun finalizar(dato: String?, error: String? = null) {
            if (terminado) return
            terminado = true
            web = null
            vista.stopLoading()
            vista.destroy()
            if (error == null) resultado.success(dato) else resultado.error("webview", error, null)
        }
        val handler = android.os.Handler(actividad.mainLooper)
        val tiempo = Runnable { finalizar(null, "No se pudo leer el almacenamiento del WebView.") }
        vista.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            allowFileAccess = false
            allowContentAccess = false
            blockNetworkLoads = true
        }
        val local = "file:///android_asset/index.html"
        vista.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: android.webkit.WebResourceRequest) = true

            override fun onPageFinished(view: WebView, url: String?) {
                if (url != local || terminado) return
                view.evaluateJavascript(
                    "(function(){try{return JSON.stringify({dato:localStorage.getItem('saldo-v1')});}" +
                        "catch(_){return JSON.stringify({error:true});}})()"
                ) { valor ->
                    handler.removeCallbacks(tiempo)
                    try {
                        val lectura = JSONArray("[$valor]").getString(0)
                        val dato = JSONObject(lectura)
                        if (dato.optBoolean("error") || !dato.has("dato")) {
                            finalizar(null, "No se pudo leer el almacenamiento anterior.")
                        } else {
                            finalizar(if (dato.isNull("dato")) null else dato.getString("dato"))
                        }
                    } catch (_: Exception) {
                        finalizar(null, "La lectura del almacenamiento anterior quedó incompleta.")
                    }
                }
            }
        }
        handler.postDelayed(tiempo, 12_000)
        vista.loadUrl(local)
    }

    fun cerrar() {
        io.shutdown()
    }

    private companion object {
        const val SELECTOR = 210
        const val MAX_BYTES = 20 * 1024 * 1024
    }
}
