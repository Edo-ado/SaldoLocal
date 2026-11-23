# Saldo Local

Aplicación Android de finanzas personales en Flutter. Los libros, cuentas y movimientos se guardan localmente y se pueden consultar y actualizar sin conexión.

## Instalación y configuración con una IA

Podés usar cualquier asistente que pueda leer el repositorio y ejecutar comandos en el equipo donde querés desarrollar. Si la IA solo tiene chat, usá los bloques de esta guía en tu propia terminal. Si trabaja en un entorno remoto, las herramientas y el APK quedan en ese entorno. Para instalar en tu teléfono desde tu equipo, trasladá el APK y usá Android Platform-Tools localmente.

Copiá este pedido al asistente y adjuntale el repositorio o abrí el proyecto en su entorno de trabajo.

> Prepará Saldo Local para desarrollo siguiendo este README. Detectá el sistema operativo, la arquitectura, la terminal y las herramientas instaladas. Usá la versión de Flutter indicada en `flutter_app/pubspec.yaml` e instalá solo los componentes que falten. Ejecutá los pasos que permita este entorno y pedime intervención si falta acceso al repositorio, permisos del sistema, aceptación de licencias o autorización del dispositivo. Restaurá dependencias, ejecutá todas las verificaciones y compilá el APK de desarrollo. Si hay un emulador o teléfono de pruebas autorizado, instalá el APK y comprobá que abre. Informá las versiones usadas, el resultado de cada verificación, la ruta del APK y cualquier paso que haya quedado pendiente. Trabajá con datos ficticios y mantené las claves de firma fuera del repositorio.

### 1. Obtener el código y preparar las herramientas

Abrí una terminal de Windows, macOS o Linux. Si ya tenés el repositorio, ubicáte en su raíz. Para obtenerlo desde cero, instalá Git primero y usá estos comandos con una cuenta que tenga acceso al repositorio. Si GitHub solicita autenticación, completala desde el flujo de Git o de GitHub CLI.

```sh
git clone https://github.com/Edo-ado/SaldoLocal.git
cd SaldoLocal/flutter_app
```

| Herramienta | Qué configurar |
| --- | --- |
| Git y Node.js LTS | Agregalos al `PATH`. Node.js ejecuta las pruebas de referencia WebView. Las dependencias de la app se instalan con Flutter. [Git](https://git-scm.com/downloads) · [Node.js](https://nodejs.org/en/download) |
| Flutter estable 3.47.5 | Descargá la versión y arquitectura de tu equipo. Extraé el SDK en una carpeta donde puedas escribir y agregá `flutter/bin` al `PATH`. Dart 3.13.4 viene incluido. Consultá [flutter_app/pubspec.yaml](flutter_app/pubspec.yaml) si trabajás en otra rama. [Instalación manual](https://docs.flutter.dev/install/manual) · [Archivo de versiones](https://docs.flutter.dev/install/archive) |
| JDK | Usá el JDK incluido en Android Studio o un JDK 17 para un entorno de terminal o CI. `JAVA_HOME` apunta a la raíz del JDK. `flutter doctor -v` muestra el ejecutable que realmente usa Flutter. [Configuración Android en Flutter](https://docs.flutter.dev/platform-integration/android/setup) |
| Android SDK | Instalá Android Studio para gestionar el SDK desde la interfaz, o descargá Android Command-line Tools para configurar un entorno sin IDE. Si extraés las herramientas manualmente, ubicá su carpeta `bin` dentro de `cmdline-tools/latest` en la raíz del SDK. [Android Studio y Command-line Tools](https://developer.android.com/studio) · [sdkmanager](https://developer.android.com/tools/sdkmanager) |

En Windows podés usar los instaladores oficiales o Winget si está disponible (`Git.Git`, `OpenJS.NodeJS.LTS` y `Google.AndroidStudio`). En macOS elegí los instaladores para Apple Silicon o Intel, según tu equipo. En Linux usá el gestor de paquetes de tu distribución para Git y los requisitos del SDK de Flutter, y seguí la instalación manual para Flutter y Android. En un servidor o contenedor, usá un entorno compatible con los SDK y con permisos de escritura en sus cachés.

### 2. Configurar Android SDK, JDK y licencias

En Android Studio abrí **SDK Manager** y seleccioná **Android SDK Platform 36**, **Build-Tools 36.0.0**, **Platform-Tools**, **Android SDK Command-line Tools** y **NDK (Side by side) 28.2.13676358**. Activá **Show Package Details** para elegir la versión exacta de Build-Tools y NDK. También podés instalar estos paquetes desde terminal con `sdkmanager`.

Los siguientes ejemplos ajustan las variables para la sesión actual. Sustituí las rutas de ejemplo por las reales. La raíz del SDK se puede consultar en **SDK Manager**. Las ubicaciones habituales son `%LOCALAPPDATA%\Android\Sdk` en Windows, `~/Library/Android/sdk` en macOS y `~/Android/Sdk` en Linux.

**Windows (PowerShell)**

```powershell
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:JAVA_HOME = "C:\ruta\al\jdk"
$env:Path = "C:\ruta\a\flutter\bin;$env:JAVA_HOME\bin;$env:ANDROID_HOME\platform-tools;$env:ANDROID_HOME\emulator;$env:ANDROID_HOME\cmdline-tools\latest\bin;$env:Path"

sdkmanager.bat --licenses
sdkmanager.bat "platform-tools" "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358"
```

**macOS y Linux (zsh o bash)**

```sh
export ANDROID_HOME="$HOME/Library/Android/sdk"  # En Linux suele ser "$HOME/Android/Sdk".
export JAVA_HOME="/ruta/al/jdk"
export PATH="/ruta/a/flutter/bin:$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"

sdkmanager --licenses
sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358"
```

Si ya instalaste los paquetes con Android Studio, podés pasar directamente a las comprobaciones. Revisá y aceptá las licencias cuando se soliciten. Si `sdkmanager` no encuentra un paquete, consultá `sdkmanager --list` o usá **SDK Manager**. Las versiones nuevas de las herramientas muestran los identificadores con barras, por ejemplo `platforms/android-36`. Si tu versión pide ese formato, sustituí los puntos y coma por barras. [Android CLI para el SDK](https://developer.android.com/tools/agents/android-cli/commands/sdk) Si el nombre de la carpeta de las herramientas es una versión, usá esa ruta en el `PATH`. Para reutilizar la configuración en otras sesiones, guardá las variables en el perfil de tu terminal o en la configuración de CI.

Desde `flutter_app`, verificá que Flutter usa el SDK y JDK esperados. Si Flutter sigue detectando otro SDK o JDK, y querés fijarlo para tu usuario, usá `flutter config --android-sdk "ruta-al-sdk"` o `flutter config --jdk-dir "ruta-al-jdk"`. Para compilar Android, revisá los resultados de Flutter y **Android toolchain** en `doctor`. Los avisos de otras plataformas se pueden dejar pendientes.

```sh
flutter --version
node --version
java -version
flutter doctor -v
flutter pub get
```

El código y la versión de la app se configuran en `flutter_app/pubspec.yaml`. Gradle usa la versión de su wrapper y Flutter prepara `android/local.properties` con las rutas locales. El desarrollo Android funciona sin un backend, una cuenta de la app ni un archivo `.env`. La primera compilación y la descarga de dependencias requieren red. Una vez instalada, la app funciona sin conexión.

### 3. Elegir un destino para desarrollo

- **Emulador.** Desde **Device Manager** creá un dispositivo virtual con Android 15 (API 35) y una imagen compatible con la arquitectura del equipo. Para configurarlo desde terminal, buscá la imagen con `sdkmanager --list`. Por ejemplo, en un equipo x64 instalá los paquetes con `sdkmanager "emulator" "system-images;android-35;google_apis;x86_64"` y creá el AVD con `avdmanager create avd -n SaldoLocalQA -k "system-images;android-35;google_apis;x86_64"`. Si `avdmanager` pregunta por un perfil de hardware personalizado, respondé `no` para usar el predeterminado. En Windows usá `sdkmanager.bat` y `avdmanager.bat`. En ARM usá una imagen `arm64-v8a` si está disponible para ese entorno. Iniciá el AVD con `emulator -avd SaldoLocalQA` en una terminal aparte. [avdmanager](https://developer.android.com/tools/avdmanager) · [Aceleración del emulador](https://developer.android.com/studio/run/emulator-acceleration)
- **Teléfono de pruebas.** Usá un dispositivo Android 7.0 o posterior. Activá las opciones de desarrollador y la depuración USB, conectalo y aceptá la autorización en el teléfono. [Depuración en un dispositivo físico](https://developer.android.com/studio/run/device)
- **CI o entorno sin dispositivo.** Ejecutá las verificaciones y generá el APK como artefacto. La instalación y la apertura quedan pendientes hasta que puedas usar un destino Android.

Comprobá que Android esté iniciado y que ADB muestre el destino con estado `device`. Si aparece `unauthorized`, aceptá la conexión en el teléfono. Si hay varios destinos, elegí el de pruebas y usá su serie en todos los comandos de instalación y ejecución.

```sh
adb devices -l
flutter devices
```

### 4. Verificar, compilar y ejecutar

Desde `flutter_app`, después de `flutter pub get`, ejecutá cada comando y verificá que termine correctamente antes de seguir. Los mismos pasos sirven en una máquina de desarrollo o un trabajo de CI. En CI, instalá las herramientas en el mismo entorno donde corre el trabajo y conservá el APK al terminar.

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
node test/referencia_webview/pruebas.cjs
flutter build apk --debug --no-pub
```

Verificá que exista `build/app/outputs/flutter-apk/app-debug.apk`. Para instalarlo y comprobar que abre, reemplazá `SERIE_DEL_DISPOSITIVO` por el identificador elegido. En un emulador esperá a que aparezca la pantalla principal de Android.

```sh
adb -s SERIE_DEL_DISPOSITIVO install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s SERIE_DEL_DISPOSITIVO shell am start -W -n cr.lab.saldolocal_flutter/.MainActivity
```

Para desarrollar con depuración y recarga en caliente, ejecutá `flutter run -d SERIE_DEL_DISPOSITIVO`, o abrí `flutter_app` en Android Studio o VS Code con el complemento Flutter y elegí el destino. Probá con un libro, una cuenta y un movimiento ficticios.

La compilación habitual usa el identificador `cr.lab.saldolocal_flutter` y firma de depuración. El perfil `release` también usa la firma de depuración en la configuración actual. Para distribuir, el titular debe configurar el identificador y la firma de publicación en Android. Si ADB devuelve `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, verificá el identificador y la firma del APK instalado. Conservá esa instalación y usá un destino de pruebas limpio o un APK con la firma compatible. Para ensayar la actualización WebView, seguí [el procedimiento de migración y firma](flutter_app/README.md#actualizar-desde-webview-y-conservar-los-datos). Mantené fuera de Git las claves, las contraseñas, `local.properties` y los archivos de compilación.

### 5. Instalar en un iPhone sin Mac

Esta ruta sirve para tener la app en un iPhone desde una PC con Windows, sin Mac y sin pagar. GitHub compila la app en un servidor macOS y vos firmás e instalás el archivo `.ipa` con tu Apple ID gratuito. La app instalada así **caduca a los 7 días** y se renueva repitiendo la instalación. Funcionan libros, cuentas, movimientos, reportes, presupuestos y metas. Copias, CSV, fotos de comprobantes, bloqueo y avisos siguen siendo solo de Android. El detalle y los límites están en [la sección de iPhone de la guía de Flutter](flutter_app/README.md#instalar-en-un-iphone-sin-mac).

Copiá este pedido al asistente:

> Prepará Saldo Local para mi iPhone siguiendo la sección «Instalar en un iPhone sin Mac» de `flutter_app/README.md`. Detectá el sistema operativo, si `gh` tiene sesión iniciada y si hay un iPhone conectado por USB. Ejecutá en GitHub el flujo `ipa-iphone.yml` y esperá a que termine. Descargá el artefacto `SaldoLocal-ipa` en una carpeta nueva y comprobá que contenga `Payload/Runner.app`. Antes de descargar cualquier instalador, decime el nombre, el origen y el tamaño y esperá mi confirmación. Verificá la firma digital de iTunes con `Get-AuthenticodeSignature`. Sideloadly no está firmado: descargalo solo de `sideloadly.io` y mostrame la versión. No instales nada sin mi permiso. No escribas mi Apple ID, mi contraseña ni mis códigos de verificación: pedime que los escriba yo en Sideloadly. Guiame para activar el Modo desarrollador, confiar en la computadora y confiar en el certificado desde el iPhone, que solo se puede hacer en el teléfono. Si el flujo de GitHub falla, leé el registro, corregí la causa y volvé a ejecutarlo. Informame cada paso que hayas hecho, cada paso que me toque a mí y la fecha en que caduca la instalación.

El asistente puede ejecutar el flujo, descargar el `.ipa` y abrir Sideloadly. No puede escribir tu contraseña ni tus códigos de verificación, ni aceptar mensajes en el teléfono: esos pasos son tuyos.

[Instalar desde un APK, actualizar desde WebView y usar la app](flutter_app/README.md)
