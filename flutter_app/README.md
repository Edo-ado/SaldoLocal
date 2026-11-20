# Saldo Local Flutter

Proyecto Android de laboratorio iniciado en la [épica #1](https://github.com/Edo-ado/SaldoLocal/issues/1). La pantalla de inicio administra libros, cuentas y movimientos. La arquitectura y las verificaciones se registran en el [README del repositorio](../README.md#núcleo-financiero-de-flutter). El paquete `cr.lab.saldolocal_flutter` permite instalarla junto a la versión WebView `cr.lab.saldolocal`. La [matriz de paridad](../MATRIZ-PARIDAD.md) describe los comportamientos que se migrarán en las etapas siguientes.

## Preparar el entorno Android

1. Instalá **Flutter 3.47.5 estable**, revisión `6a19cca564`, que incluye Dart 3.13.4. Descargalo del [archivo oficial de Flutter](https://docs.flutter.dev/install/archive) y agregá su directorio `bin` al `PATH`.
2. Instalá Android Studio. En su SDK Manager activá **Show Package Details** e instalá Android SDK Command-line Tools, Platform-Tools, la plataforma Android API 36, Build-Tools 36.0.0 y NDK (Side by side) 28.2.13676358. Instalá el NDK antes de ejecutar Gradle. Usá el JDK de Android Studio. El proyecto fija Gradle 9.3.1 y Android Gradle Plugin 9.1.0.
3. Si Flutter apunta a otro SDK, ejecutá `flutter config --android-sdk "<directorio-del-sdk>"`. Revisá las licencias con `flutter doctor --android-licenses` y confirmá el estado con `flutter doctor -v`. Consultá la [guía oficial de Android para Flutter](https://docs.flutter.dev/platform-integration/android/setup).
4. Iniciá un emulador Android con Device Manager o conectá un dispositivo de pruebas con depuración USB. Ejecutá `flutter devices` para identificarlo.

## Verificar y ejecutar

Desde la raíz del repositorio, entrá a `flutter_app`. La prueba de paridad requiere Node.js en el `PATH` para ejecutar el modelo de referencia WebView.

```text
flutter --version
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
flutter run -d <id-android>
```

El APK de desarrollo queda en `build/app/outputs/flutter-apk/app-debug.apk`. La prueba automatizada verifica que la pantalla inicial muestra «Saldo Local Flutter». Para la aplicación WebView, seguí la [guía de compilación original](../README.md#descargar-y-compilar).

## Verificación del 20 de noviembre de 2026

| Comando | Resultado |
| --- | --- |
| `flutter --version` | Flutter 3.47.5 estable y Dart 3.13.4. |
| `flutter doctor -v` | Flutter y Android toolchain correctos, con licencias aceptadas. Quedaron avisos de Chrome y Visual Studio para los destinos web y Windows. |
| `flutter devices` | Detectó el emulador MoneyPlusLab con Android 15 (API 35). |
| `dart format --output=none --set-exit-if-changed lib test` | Dos archivos verificados, sin cambios. |
| `flutter analyze` | Sin hallazgos. |
| `flutter test` | Pasó la prueba de la pantalla inicial. |
| `flutter build apk --debug` | Se generó el APK de desarrollo. |
| `adb install -r` y `adb shell am start -W` contra MoneyPlusLab | Se instaló el APK Flutter, se verificó el texto de inicio y se confirmó que ambos paquetes arrancan en el mismo emulador. |
| `node pruebas.cjs` y `./Compilar.ps1` desde la raíz | Pasaron las pruebas de la app WebView y se compiló y verificó la firma de su APK. Se instaló y abrió en el mismo emulador. |

En este entorno, el gestor de línea de comandos no instaló el NDK solicitado por Gradle. Se instaló r28c desde el [catálogo oficial de paquetes Android](https://dl.google.com/android/repository/repository2-3.xml), verificando el checksum del ZIP para Windows y la revisión del directorio del NDK antes de repetir la compilación.
