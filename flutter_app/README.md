# Saldo Local para Android

**Versión 1.0.0 · código Android 3**

Saldo Local guarda los datos en SQLite en el dispositivo. Permite trabajar sin conexión con libros, cuentas en varias monedas, ingresos, gastos, transferencias, préstamos, reportes, presupuestos, metas, recurrencias y recordatorios. Desde **Archivos y privacidad** se pueden guardar o restaurar copias, intercambiar CSV y activar el bloqueo del dispositivo.

[Preparar el entorno de desarrollo con o sin una IA](#instalación-y-configuración-con-una-ia)

## Instalar desde un APK

El APK admite Android 7.0 o posterior. La validación de esta entrega se realizó en Android 15.

1. Para una instalación nueva, abrí el APK firmado de Saldo Local en Android. Si Android te pide permitir instalaciones desde la aplicación que abrió el archivo, habilitá ese permiso para continuar.
2. Abrí **Saldo Local Flutter** y creá un libro con su moneda base. Agregá una cuenta y registrá tu primer movimiento.
3. Para instalar desde un equipo con Android Platform-Tools, conectá el dispositivo de pruebas, habilitá la depuración USB y aceptá la autorización en Android. Verificá el dispositivo con `adb devices` e instalá el APK.

```powershell
adb devices
adb -s SERIE_DEL_DISPOSITIVO install -r build/app/outputs/flutter-apk/app-debug.apk
```

Usá el identificador que aparece en `adb devices`. El comando supone que estás en el directorio `flutter_app` y que ya compilaste el APK de desarrollo.

## Actualizar desde WebView y conservar los datos

1. En la app anterior, abrí **Organizar → Archivos → Guardar copia** y guardá el JSON fuera del almacenamiento privado de la app. Conservá la app anterior instalada hasta concluir la actualización.
2. El APK de actualización debe tener el identificador `cr.lab.saldolocal`, la firma de la instalación anterior y un código de versión mayor. La compilación habitual usa `cr.lab.saldolocal_flutter` y se instala como app independiente.
3. Instalá el APK compatible con `adb install -r` o abrilo desde Android. Al abrir Flutter, verificá el libro activo, las cuentas, los movimientos y los saldos. La primera apertura lee `saldo-v1` del WebView e importa su contenido si SQLite está vacío. Los registros y la marca de migración se guardan juntos.
4. Si la importación se interrumpe, volvé a abrir la app para reintentar. Para cambiar de identificador o recuperar una copia, abrí **Archivos y privacidad → Restaurar copia JSON**, elegí el archivo y revisá la confirmación. Una restauración correcta reemplaza los libros locales. Una restauración fallida conserva los datos previos.

### Compilar y firmar un APK de actualización de laboratorio

Con Flutter y Android SDK preparados, desde `flutter_app`:

```powershell
$env:SALDO_APPLICATION_ID = 'cr.lab.saldolocal'
flutter build apk --debug --build-number=3
Remove-Item Env:SALDO_APPLICATION_ID
```

Si el código instalado es 3 o superior, pasá a `--build-number` un valor mayor que el instalado. Usá `apksigner` de Android SDK Build-Tools y la clave que firmó la app anterior. Sustituí las rutas y el alias por los de tu entorno. La herramienta solicita la contraseña de la clave.

```powershell
apksigner sign --ks "ruta-a-la-clave-original.jks" --ks-key-alias "alias-original" --out "SaldoLocal-actualizacion.apk" "build/app/outputs/flutter-apk/app-debug.apk"
apksigner verify --print-certs "SaldoLocal-anterior.apk"
apksigner verify --print-certs "SaldoLocal-actualizacion.apk"
adb -s SERIE_DEL_DISPOSITIVO install -r "SaldoLocal-actualizacion.apk"
```

Confirmá que el SHA-256 del certificado coincide en ambos APK antes de instalar. El APK de laboratorio sirve para el ensayo con datos ficticios. La distribución pública sigue pendiente de las decisiones de licencia, identidad, canal y firma del titular. Las claves y contraseñas se conservan fuera del repositorio. [Firma de aplicaciones Android](https://developer.android.com/studio/publish/app-signing)

## Usar la app

| Área | Operaciones |
| --- | --- |
| Libros y catálogos | Elegí el libro activo, creá o renombrá libros y agregá categorías, miembros y etiquetas por libro. |
| Cuentas y movimientos | Editá cuentas, configurá tasas y su inclusión en patrimonio. Registrá préstamos, pagos y cobros. Filtrá movimientos por mes y buscá por tipo, categoría, nota, cuenta, miembro o etiqueta. |
| Transferencias | La comisión se guarda en la misma transacción como un gasto con su propio registro. Permanece al editar o borrar la transferencia. Los movimientos conservan las tasas históricas de sus cuentas. |
| Reportes | Filtrá fechas y cuentas, agrupá ingresos y gastos, consultá la evolución del patrimonio y proyectá a 30, 60 y 90 días a partir del flujo reciente. |
| Presupuestos y metas | Configurá períodos fijos, semanales o mensuales, filtros por categoría y acumulación. Registrá aportes como transferencias a la cuenta de la meta. |
| Agenda | Programá recurrencias y recordatorios. Los movimientos vencidos se generan al abrir o reanudar la app. Android puede retrasar los avisos y requiere permiso de notificaciones en Android 13 o posterior. |
| Archivos y privacidad | Guardá copias JSON y exportá, filtrá o importá CSV. Adjuntá comprobantes desde **Más detalles** de un movimiento. El bloqueo opcional requiere credenciales del dispositivo en Android 11 o posterior. |

El JSON versión 1 contiene todos los libros e incluye tasas históricas, comprobantes y planificación. El CSV opera sobre el libro activo y las cuentas se identifican por nombre. Al importarlo, la conversión usa las tasas vigentes. Las copias exportadas son archivos de texto legible. Conservalas en un lugar privado.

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
| Flutter estable 3.47.5 | Descargá la versión y arquitectura de tu equipo. Extraé el SDK en una carpeta donde puedas escribir y agregá `flutter/bin` al `PATH`. Dart 3.13.4 viene incluido. Consultá `pubspec.yaml` si trabajás en otra rama. [Instalación manual](https://docs.flutter.dev/install/manual) · [Archivo de versiones](https://docs.flutter.dev/install/archive) |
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

El código y la versión de la app se configuran en `pubspec.yaml`. Gradle usa la versión de su wrapper y Flutter prepara `android/local.properties` con las rutas locales. El desarrollo Android funciona sin un backend, una cuenta de la app ni un archivo `.env`. La primera compilación y la descarga de dependencias requieren red. Una vez instalada, la app funciona sin conexión.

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

Para desarrollar con depuración y recarga en caliente, ejecutá `flutter run -d SERIE_DEL_DISPOSITIVO`, o abrí `flutter_app` en Android Studio o VS Code con el complemento Flutter y elegí el destino. Probá con un libro, una cuenta y un movimiento ficticios. La [matriz de paridad](../MATRIZ-PARIDAD.md) describe las pruebas manuales de migración y de las funciones Android.

La compilación habitual usa el identificador `cr.lab.saldolocal_flutter` y firma de depuración. El perfil `release` también usa la firma de depuración en la configuración actual. Para distribuir, el titular debe configurar el identificador y la firma de publicación en Android. Si ADB devuelve `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, verificá el identificador y la firma del APK instalado. Conservá esa instalación y usá un destino de pruebas limpio o un APK con la firma compatible. Para ensayar la actualización WebView, seguí [el procedimiento de migración y firma](#actualizar-desde-webview-y-conservar-los-datos). Mantené fuera de Git las claves, las contraseñas, `local.properties` y los archivos de compilación.

## Arquitectura y colaboración

- `lib/presentacion` mantiene la navegación de libros, cuentas y movimientos y los componentes de Material 3.
- `lib/libros`, `lib/movimientos` y `lib/avanzadas` contienen reglas y vistas de cada función. Los importes se guardan en centésimos. El patrimonio usa tasas vigentes y los movimientos guardan sus tasas históricas.
- `lib/datos` implementa SQLite, transacciones, catálogos por libro y migraciones de esquema. La versión 3 incluye la marca de importación WebView.
- `lib/archivos` implementa la compatibilidad JSON y CSV. Android integra el selector de documentos, la lectura de `saldo-v1`, los comprobantes, la autenticación y la entrega de avisos.
- `test/referencia_webview` conserva solo el código que las pruebas de paridad siguen ejecutando. El APK anterior se puede reconstruir desde el [commit histórico 1cabf22](https://github.com/Edo-ado/SaldoLocal/tree/1cabf226d9bb224b6dc6f13b3300f9374f5d31ee). El HTML mínimo que permanece en `android/app/src/main/assets` sirve para acceder al mismo origen de almacenamiento durante la migración.

Para contribuir, prepará tus cambios en una rama y abrí un PR con las pruebas y resultados. Usá datos ficticios. El proyecto sigue usando el nombre **Saldo Local**. La identidad definitiva y la licencia de código abierto quedan pendientes de decisión del titular.
