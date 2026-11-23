# Saldo Local para Android

**Versión 1.0.0 · código Android 3**

Saldo Local guarda los datos en SQLite en el dispositivo. Permite trabajar sin conexión con libros, cuentas en varias monedas, ingresos, gastos, transferencias, préstamos, reportes, presupuestos, metas, recurrencias y recordatorios. Desde **Archivos y privacidad** se pueden guardar o restaurar copias, intercambiar CSV y activar el bloqueo del dispositivo.

[Preparar el entorno de desarrollo con o sin una IA](../README.md#instalación-y-configuración-con-una-ia)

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

## Instalar en un iPhone sin Mac

El proyecto incluye la carpeta `ios/` (identificador `cr.lab.saldolocalFlutter`, iOS 15 o posterior). Apple solo permite compilar en macOS, pero no hace falta tener un Mac: un servidor macOS de GitHub Actions compila la app y la firmás e instalás desde Windows con tu Apple ID gratuito. Esta ruta se ensayó con un iPhone con iOS 27.0.1 y Sideloadly 0.72: la compilación en GitHub terminó bien y la instalación se completó. Es experimental: no se ha confirmado el funcionamiento de la app en el teléfono ni el uso prolongado.

### Qué funciona en iPhone

| Función | iPhone |
| --- | --- |
| Libros, cuentas, movimientos, reportes, presupuestos y metas | Disponible. Usa Dart y SQLite (`sqflite`), sin código nativo propio. |
| Archivos (copias JSON, CSV), comprobantes con foto y bloqueo con credenciales | No disponible. Muestra «Esta función está disponible en Android». |
| Recordatorios con aviso del sistema | No disponible. Las recurrencias vencidas se siguen generando al abrir la app. |
| Migración desde WebView | No aplica. Solo existió en Android. |

Estas funciones dependen de código nativo en Kotlin (`android/app/src/main/kotlin`). Para llevarlas a iPhone hay que implementarlas en Swift o con complementos de Flutter, por ejemplo `file_picker`, `share_plus`, `image_picker`, `local_auth` y `flutter_local_notifications`. Esa parte no se ha probado.

### Requisitos

| Dónde | Qué necesitás |
| --- | --- |
| PC con Windows | [iTunes](https://www.apple.com/itunes/) de apple.com, no la versión de la Microsoft Store, que instala los controladores del iPhone. [Sideloadly](https://sideloadly.io/) para firmar e instalar. [GitHub CLI](https://cli.github.com/) (`gh`) con sesión iniciada si querés ejecutar y descargar desde la terminal. Un cable USB que transmita datos. |
| iPhone | iOS 15 o posterior. Modo desarrollador activado desde iOS 16. |
| Cuentas | Un Apple ID gratuito, sin tarjeta. Conviene usar uno aparte del principal. Acceso al repositorio en GitHub. |

Verificá las descargas: el instalador de iTunes tiene firma digital de Apple Inc. y se comprueba con `Get-AuthenticodeSignature`. Sideloadly no está firmado para Windows, así que descargalo solo de `sideloadly.io` y confirmá la versión. Si usás `winget`, su suma SHA-256 puede estar desactualizada respecto del sitio.

### Paso 1: compilar el IPA en GitHub

El flujo [`ipa-iphone.yml`](../.github/workflows/ipa-iphone.yml) compila la app sin firmar y publica `SaldoLocal.ipa` como artefacto `SaldoLocal-ipa`, que se conserva 7 días. Se ejecuta a mano y tarda unos 10 minutos.

- **Desde GitHub:** abrí la pestaña **Actions**, elegí **Compilar IPA para iPhone**, pulsá **Run workflow** y descargá el artefacto al terminar.
- **Desde la terminal:**

```sh
gh workflow run ipa-iphone.yml --ref main
gh run list --workflow ipa-iphone.yml --limit 1
gh run watch ID_DE_LA_EJECUCION --exit-status
gh run download ID_DE_LA_EJECUCION -n SaldoLocal-ipa -D ipa
```

Comprobá que `ipa/SaldoLocal.ipa` exista y que contenga `Payload/Runner.app`. Si la compilación falla, abrí el registro de la ejecución, corregí la causa y volvé a ejecutarla. Los minutos de macOS cuentan diez veces en repositorios privados, y una compilación consume unos diez minutos de macOS.

### Paso 2: preparar el iPhone

1. Conectalo por USB, desbloquealo y tocá **Confiar** cuando pregunte si confiás en la computadora.
2. En iOS 16 o posterior, activá **Ajustes, Privacidad y seguridad, Modo desarrollador**. Pide reiniciar. Al volver, confirmá el aviso.

### Paso 3: firmar e instalar con Sideloadly

1. Abrí Sideloadly. Arriba debe aparecer tu iPhone en **iDevice**.
2. Arrastrá `SaldoLocal.ipa` sobre el icono grande «IPA» de la izquierda.
3. Escribí tu Apple ID y pulsá **Start**.
4. Escribí la contraseña cuando se pida y, si tu cuenta tiene verificación en dos pasos, el código que llega a tu dispositivo.
5. Esperá a que termine. La app aparece en la pantalla de inicio.

### Paso 4: confiar en el certificado

En el iPhone, abrí **Ajustes, General, VPN y gestión de dispositivos**, tocá tu Apple ID y elegí **Confiar**. Hasta entonces la app no abre. Después abrí **Saldo Local**, creá un libro y probá con datos ficticios.

### Caducidad y límites

- Con un Apple ID gratuito la app **caduca a los 7 días**. Para renovarla, repetí el paso 3 con el mismo `.ipa` desde la misma PC con el mismo Apple ID, sin desinstalarla. Eso normalmente conserva los datos, pero no se ha verificado en esta app, y en iPhone no hay copias de seguridad porque Archivos no está disponible. Usá datos que puedas volver a crear. Si el artefacto ya venció, volvé a ejecutar el flujo.
- Apple limita a 3 las apps instaladas así a la vez y a 10 los identificadores de app nuevos por semana.
- Si desinstalás la app, se pierden los datos locales.
- Para evitar la caducidad semanal hace falta el Apple Developer Program, de pago, que permite TestFlight y la App Store.

### Delegarlo a una IA

La [guía del README principal](../README.md#5-instalar-en-un-iphone-sin-mac) incluye un pedido listo para copiar. El asistente puede ejecutar el flujo, descargar el `.ipa` y abrir Sideloadly. No puede escribir tu contraseña ni tus códigos de verificación, ni activar el Modo desarrollador ni confiar en el certificado, porque esos pasos se hacen en el teléfono. Si trabaja en un entorno remoto, el `.ipa` queda en ese entorno y vos tenés que instalarlo desde tu PC con Sideloadly.

### Compilar con un Mac

Si tenés un Mac con Xcode y CocoaPods, no necesitás el flujo de GitHub:

```sh
cd flutter_app
flutter pub get
flutter doctor -v
open ios/Runner.xcworkspace
```

En Xcode, elegí tu equipo en **Signing & Capabilities** y conectá el iPhone. Con un Apple ID gratuito la app se instala por 7 días. Para TestFlight o App Store hace falta el Apple Developer Program. Después ejecutá `flutter run` o compilá con `flutter build ios`.

## Arquitectura y colaboración

- `lib/presentacion` mantiene la navegación de libros, cuentas y movimientos y los componentes de Material 3.
- `lib/libros`, `lib/movimientos` y `lib/avanzadas` contienen reglas y vistas de cada función. Los importes se guardan en centésimos. El patrimonio usa tasas vigentes y los movimientos guardan sus tasas históricas.
- `lib/datos` implementa SQLite, transacciones, catálogos por libro y migraciones de esquema. La versión 3 incluye la marca de importación WebView.
- `lib/archivos` implementa la compatibilidad JSON y CSV. Android integra el selector de documentos, la lectura de `saldo-v1`, los comprobantes, la autenticación y la entrega de avisos.
- `test/referencia_webview` conserva solo el código que las pruebas de paridad siguen ejecutando. El APK anterior se puede reconstruir desde el [commit histórico 1cabf22](https://github.com/Edo-ado/SaldoLocal/tree/1cabf226d9bb224b6dc6f13b3300f9374f5d31ee). El HTML mínimo que permanece en `android/app/src/main/assets` sirve para acceder al mismo origen de almacenamiento durante la migración.

Para contribuir, prepará tus cambios en una rama y abrí un PR con las pruebas y resultados. Usá datos ficticios. El proyecto sigue usando el nombre **Saldo Local**. La identidad definitiva y la licencia de código abierto quedan pendientes de decisión del titular.
