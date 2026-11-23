# Saldo Local para Android

**Versión 1.0.0 · código Android 3**

Saldo Local guarda los datos en SQLite en el dispositivo. Permite trabajar sin conexión con libros, cuentas en varias monedas, ingresos, gastos, transferencias, préstamos, reportes, presupuestos, metas, recurrencias y recordatorios. Desde **Archivos y privacidad** se pueden guardar o restaurar copias, intercambiar CSV y activar el bloqueo del dispositivo.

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

## Preparar el entorno de desarrollo

1. Instalá **Flutter 3.47.5 estable** (Dart 3.13.4) y **Node.js**. Agregá ambos al `PATH`. Node.js ejecuta la referencia WebView durante las pruebas. [Archivo oficial de Flutter](https://docs.flutter.dev/install/archive)
2. Instalá Android Studio y su JDK. Desde SDK Manager instalá Android SDK Platform 36, Build-Tools 36.0.0, Platform-Tools, Command-line Tools y NDK 28.2.13676358. Para probar, iniciá un AVD Android o conectá un dispositivo con depuración USB.
3. Desde `flutter_app`, comprobá licencias, entorno y dispositivos. [Configuración Android para Flutter](https://docs.flutter.dev/platform-integration/android/setup)

```powershell
flutter --version
flutter doctor --android-licenses
flutter doctor -v
flutter devices
node --version
flutter pub get
```

## Ejecutar, probar y compilar

Desde `flutter_app`:

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
node test/referencia_webview/pruebas.cjs
flutter run -d SERIE_DEL_DISPOSITIVO
flutter build apk --debug
```

El APK de desarrollo se genera en `build/app/outputs/flutter-apk/app-debug.apk`. Las pruebas comparan importes, fechas, reportes y copias con JavaScript, y comprueban persistencia, integridad e interacción con la interfaz Flutter. Para reproducir la validación manual y consultar sus límites, abrí la [matriz de paridad](../MATRIZ-PARIDAD.md).

## Arquitectura y colaboración

- `lib/presentacion` mantiene la navegación de libros, cuentas y movimientos y los componentes de Material 3.
- `lib/libros`, `lib/movimientos` y `lib/avanzadas` contienen reglas y vistas de cada función. Los importes se guardan en centésimos. El patrimonio usa tasas vigentes y los movimientos guardan sus tasas históricas.
- `lib/datos` implementa SQLite, transacciones, catálogos por libro y migraciones de esquema. La versión 3 incluye la marca de importación WebView.
- `lib/archivos` implementa la compatibilidad JSON y CSV. Android integra el selector de documentos, la lectura de `saldo-v1`, los comprobantes, la autenticación y la entrega de avisos.
- `test/referencia_webview` conserva solo el código que las pruebas de paridad siguen ejecutando. El APK anterior se puede reconstruir desde el [commit histórico 1cabf22](https://github.com/Edo-ado/SaldoLocal/tree/1cabf226d9bb224b6dc6f13b3300f9374f5d31ee). El HTML mínimo que permanece en `android/app/src/main/assets` sirve para acceder al mismo origen de almacenamiento durante la migración.

Para contribuir, prepará tus cambios en una rama y abrí un PR con las pruebas y resultados. Usá datos ficticios. El proyecto sigue usando el nombre **Saldo Local**. La identidad definitiva y la licencia de código abierto quedan pendientes de decisión del titular.
