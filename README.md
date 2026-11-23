# Saldo Local

Saldo Local es una aplicación Android para registrar y consultar finanzas personales. Permite organizar movimientos en libros, llevar saldos por cuenta y revisar ingresos, gastos y transferencias. Su interfaz está en español y los datos se guardan localmente en el dispositivo.

El proyecto está en desarrollo. Actualmente incluye categorías, miembros y etiquetas, varias monedas con tasas de cambio, presupuestos, metas, movimientos recurrentes, reportes, comprobantes y opciones de exportación e importación. La copia JSON y el CSV se gestionan desde la aplicación. Usá datos de prueba mientras evaluás sus funciones.

## Actualizaciones

### 23 de noviembre de 2026 · Compatibilidad e integración Android

Flutter puede guardar y restaurar copias JSON de Saldo Local, intercambiar movimientos por CSV, adjuntar comprobantes y usar el bloqueo del dispositivo. Una actualización con el mismo identificador y firma importa los datos de WebView a SQLite. [Compatibilidad y recuperación](#compatibilidad-e-integración-android) · [Épica #21](https://github.com/Edo-ado/SaldoLocal/issues/21)

### 20 de noviembre de 2026 · Funciones avanzadas de Flutter

Reportes, presupuestos, metas, recurrencias y recordatorios están disponibles desde el libro activo. Los reportes distinguen tasas históricas de tasas vigentes. La agenda genera movimientos vencidos y programa avisos locales en Android. [Funciones avanzadas](#funciones-avanzadas-de-flutter) · [Épica #17](https://github.com/Edo-ado/SaldoLocal/issues/17)

### 20 de noviembre de 2026 · Interfaz e identidad de Flutter

Saldo Local conserva el selector de libros, el patrimonio y las listas de cuentas y movimientos en la misma pantalla. La propuesta visual usa lavanda, menta y durazno, con un calendario, vista previa del cálculo y detalles desplegables en los formularios. [Interfaz y formularios](#interfaz-e-identidad-de-flutter) · [Épica #13](https://github.com/Edo-ado/SaldoLocal/issues/13)

### 20 de noviembre de 2026 · Núcleo financiero de Flutter

Flutter ya permite administrar libros y cuentas, registrar cobros y pagos de préstamos y gestionar ingresos, gastos y transferencias. La calculadora y la conversión se verifican contra la implementación WebView. [Núcleo financiero](#núcleo-financiero-de-flutter) · [Épica #9](https://github.com/Edo-ado/SaldoLocal/issues/9)

### 20 de noviembre de 2026 · Arquitectura y persistencia de Flutter

La app Flutter abre su base SQLite y consulta los libros al iniciar. Los repositorios guardan cuentas y movimientos por libro, y registran la transferencia y su comisión en una sola transacción. La etapa incorpora migraciones de esquema y pruebas de recuperación. [Arquitectura, esquema y verificaciones](#arquitectura-y-persistencia-de-flutter) · [Épica #5](https://github.com/Edo-ado/SaldoLocal/issues/5)

### 20 de noviembre de 2026 · Preparación de la migración a Flutter

Se completó la primera etapa de la migración. La aplicación WebView sirve como referencia funcional y el proyecto Flutter ya arranca en Android. [Épica #1](https://github.com/Edo-ado/SaldoLocal/issues/1) · [PR #29](https://github.com/Edo-ado/SaldoLocal/pull/29)

- **Inventario (#2).** Se registraron las entradas, los resultados esperados, la evidencia y las verificaciones pendientes de los flujos financieros, los archivos y las funciones de Android. [Matriz de paridad](MATRIZ-PARIDAD.md)
- **Entorno Android (#3).** Se fijó Flutter 3.47.5 estable con Dart 3.13.4. Se instaló el NDK 28.2.13676358 y se verificaron las herramientas, las licencias y la conexión al emulador. [Guía del entorno](flutter_app/README.md)
- **Proyecto Flutter (#4).** Se creó la pantalla inicial en `flutter_app`. Pasaron el formato, el análisis estático y la prueba de la pantalla. Se generó el APK de desarrollo, se recompiló la app WebView y pasaron sus pruebas de lógica. Ambas aplicaciones se instalaron y abrieron en MoneyPlusLab con Android 15. [Resultados de verificación](flutter_app/README.md#verificación-del-20-de-noviembre-de-2026)

## Guía de preparación para colaboradores y asistentes de IA

Esta guía prepara el proyecto en **Windows**. Un asistente puede ejecutar los comandos en orden, comprobar cada resultado y corregir rutas o dependencias faltantes antes de continuar. Conservá los cambios locales existentes y usá datos ficticios en las pruebas. La configuración de otro sistema operativo requiere adaptar la compilación.

1. **Obtener acceso y código.** El repositorio es privado mientras el titular no cambie su visibilidad. Confirmá que tu cuenta tiene acceso y que Git está autenticado. Si ya tenés una copia, ubicáte en su raíz y revisá `git status --short --branch` antes de modificar archivos. En caso contrario:

   ```powershell
   git clone https://github.com/Edo-ado/SaldoLocal.git
   cd SaldoLocal
   git status --short --branch
   ```

2. **Comprobar herramientas.** Ejecutá los comandos siguientes en PowerShell. El script de compilación usa rutas concretas, aunque el SDK o Java también estén disponibles en otras ubicaciones.

   ```powershell
   git --version
   node --version
   & 'C:\Program Files\Android\Android Studio\jbr\bin\java.exe' -version
   Test-Path "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
   Test-Path "$env:LOCALAPPDATA\Android\Sdk\build-tools\36.0.0\aapt2.exe"
   Test-Path "$env:LOCALAPPDATA\Android\Sdk\platforms\android-37.0\android.jar"
   ```

   Se comprobó el proyecto con Node.js 24. Si faltan Git, Node.js o Android Studio, instalalos desde sus distribuidores oficiales. En Windows también podés usar `winget install --id Git.Git -e`, `winget install --id OpenJS.NodeJS.LTS -e` y `winget install --id Google.AndroidStudio -e`. Abrí una terminal nueva después de instalarlos. Android Studio debe completar su configuración inicial para que su JDK y SDK estén disponibles.

3. **Instalar componentes Android faltantes.** En Android Studio abrí **Tools → SDK Manager**. En **SDK Platforms**, instalá Android API 37. En **SDK Tools**, activá **Show Package Details** e instalá Android SDK Build-Tools 36.0.0, Android SDK Platform-Tools y Android SDK Command-line Tools. Para usar un emulador, instalá también Android Emulator y una imagen de sistema compatible desde SDK Manager. Aceptá las licencias que presente el instalador.

   Si ya está disponible `sdkmanager`, estos comandos instalan los componentes de compilación en la ruta esperada:

   ```powershell
   $sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
   $sdkmanager = Join-Path $sdk 'cmdline-tools\latest\bin\sdkmanager.bat'
   $env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
   & $sdkmanager --sdk_root=$sdk --licenses
   & $sdkmanager --sdk_root=$sdk 'platform-tools' 'build-tools;36.0.0' 'platforms;android-37.0'
   ```

   El comando de licencias puede requerir interacción. Si `sdkmanager.bat` no existe, instalá primero las herramientas de línea de comandos desde SDK Manager. Si alguna ruta de instalación difiere, ajustá las variables al comienzo de `Compilar.ps1` para tu entorno y evitá incluir cambios locales de rutas en una contribución.

4. **Probar y compilar.** Desde la raíz del repositorio:

   ```powershell
   node pruebas.cjs
   .\Compilar.ps1
   Test-Path .\SaldoLocal.apk
   ```

   Las pruebas deben terminar con `Pruebas aprobadas` y el último comando debe devolver `True`. El script verifica la firma del APK durante la compilación. Si PowerShell bloquea el script por su política de ejecución, usá `powershell -ExecutionPolicy Bypass -File .\Compilar.ps1` para esa ejecución.

5. **Preparar un dispositivo y comprobar la app.** Creá e iniciá un dispositivo virtual con Device Manager de Android Studio o conectá un Android con depuración USB autorizada. Para un entorno dedicado, creá un AVD propio con Android 8.0 o posterior. Esperá a que termine de iniciar y ejecutá:

   ```powershell
   $adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
   & $adb devices -l
   ```

   Elegí el identificador del dispositivo de prueba cuyo estado sea `device` y sustituí el ejemplo siguiente. No supongás que un número de emulador corresponde siempre al mismo AVD.

   ```powershell
   $serial = 'emulator-5554'
   & $adb -s $serial emu avd name  # Solo si es un emulador.
   & $adb -s $serial install -r .\SaldoLocal.apk
   & $adb -s $serial shell am start -W -n cr.lab.saldolocal/.Main
   ```

   Revisá el nombre del AVD antes de instalar. En un dispositivo físico, confirmá su identidad con `devices -l`. Si aparece `unauthorized`, autorizá la depuración en el dispositivo. Si `install -r` informa incompatibilidad de firma, conservá o exportá los datos y resolvé la firma antes de desinstalar la app existente.

6. **Registrar el resultado.** Ejecutá la comprobación manual de la sección **Probar** y comunicá las versiones, pruebas realizadas y cualquier paso pendiente o bloqueado. Al hacer cambios, actualizá la documentación y los comentarios pertinentes, ejecutá las pruebas y compilá antes de abrir un pull request. No incluyás claves, APK generados ni datos personales.

## Requisitos

- Windows con PowerShell y Git.
- Android Studio instalado en `C:\Program Files\Android\Android Studio`. El script usa el JDK incluido en esa instalación.
- Android SDK en `%LOCALAPPDATA%\Android\Sdk`, con **Android SDK Build-Tools 36.0.0**, **Android SDK Platform 37** y **Android SDK Platform-Tools**. Instalalos desde SDK Manager de Android Studio. El script espera específicamente esas versiones y rutas.
- Node.js moderno con soporte para `structuredClone` y Web Crypto para ejecutar las pruebas.
- Un dispositivo Android 8.0 (API 26) o posterior, o un dispositivo virtual configurado desde Device Manager.

## Descargar y compilar

Abrí PowerShell y ejecutá:

```powershell
git clone https://github.com/Edo-ado/SaldoLocal.git
cd SaldoLocal
.\Compilar.ps1
```

El script genera y verifica `SaldoLocal.apk` en la raíz del proyecto. En la primera compilación crea una clave de laboratorio en `build/laboratorio.jks`, con credenciales de prueba. Conservá esa clave local si necesitás instalar actualizaciones sobre esa misma instalación. El directorio `build`, la clave y los APK generados están excluidos de Git.

La firma de laboratorio sirve para desarrollo. Una distribución requiere gestionar una clave de firma propia y protegida. Si compilás en otro equipo con una clave distinta, Android puede rechazar la actualización de una instalación anterior. Para desinstalarla primero, respaldá los datos que quieras conservar.

## Instalar y abrir

Iniciá el emulador desde Device Manager o conectá un dispositivo con depuración USB habilitada. Desde la carpeta del proyecto:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb devices
& $adb install -r .\SaldoLocal.apk
& $adb shell am start -n cr.lab.saldolocal/.Main
```

Si aparece más de un dispositivo, agregá `-s SERIAL` después de `$adb` en los comandos `install` y `shell`, usando el identificador mostrado por `devices`. También podés abrir **Saldo Local** desde el menú de aplicaciones del dispositivo.

## Probar

Ejecutá las pruebas de lógica desde la raíz:

```powershell
node pruebas.cjs
```

Para una comprobación manual, abrí la aplicación y usá valores ficticios:

1. Creá o seleccioná un libro y configurá cuentas con saldo inicial.
2. Registrá un ingreso y un gasto. Revisá los movimientos y los saldos.
3. Registrá una transferencia entre dos cuentas e ingresá una comisión. Revisá los saldos y el gasto de comisión.
4. Cerrá y volvé a abrir la aplicación para comprobar que conserva los datos.
5. En **Organizar → Archivos**, probá la exportación y restauración con datos de prueba.

Las pruebas automatizadas cubren lógica financiera y de archivos. La revisión visual y el comportamiento de los selectores de Android se prueban en el dispositivo.

## Desarrollo

La interfaz se ejecuta en un WebView de Android. Los archivos principales son:

- `assets/index.html` y `assets/style.css` contienen la estructura y los estilos.
- `assets/app.js` y los demás archivos de `assets/` implementan pantallas, formularios, operaciones y copias.
- `src/` contiene la integración Android, incluidos la actividad principal, los avisos y el bloqueo.
- `AndroidManifest.xml` declara la aplicación, las versiones de Android y los permisos.
- `pruebas.cjs` contiene las pruebas de lógica.

Después de modificar el código, ejecutá las pruebas, compilá con `Compilar.ps1` y reinstalá el APK con `adb install -r`. Probá los cambios en el emulador o dispositivo. Los datos se almacenan en el almacenamiento local del WebView; desinstalar la aplicación elimina sus datos locales.

El script de compilación utiliza herramientas del SDK directamente y no requiere Gradle. Si Android Studio o el SDK están en otra ubicación, ajustá las rutas al comienzo de `Compilar.ps1` para tu entorno.

Para conocer los flujos y reglas implementadas, consultá [Funcionamiento y guía técnica](FUNCIONAMIENTO.md). El [estado del proyecto](ESTADO.md) reúne los resultados de las pruebas y los pendientes.

Las ideas para próximas etapas están registradas en [Aspectos técnicos y mejoras pendientes](MEJORAS.md).

La secuencia y los criterios de la migración se describen en el [plan de Flutter](PLAN-FLUTTER.md). Para preparar el entorno Android y ejecutar el proyecto base, seguí la [guía de Flutter](flutter_app/README.md). La [matriz de paridad](MATRIZ-PARIDAD.md) reúne la referencia para las etapas siguientes.

## Arquitectura y persistencia de Flutter

### Capas y contratos

La pantalla de inicio muestra el progreso de carga, los libros disponibles o el estado vacío. Cuando falla la lectura, permite reintentar. El punto de entrada abre la base privada `saldo-local.db`, construye el adaptador y entrega a la pantalla la función de lectura. Una prueba de widget puede sustituir esa función. [Punto de entrada](flutter_app/lib/main.dart)

Las funcionalidades de libros y movimientos definen sus tipos y contratos en Dart. El contrato de libros crea y consulta libros y cuentas. El de movimientos recibe el libro y un conjunto de movimientos que se deben confirmar juntos. El caso de uso de transferencia construye ese conjunto y depende del contrato. El adaptador implementa ambos contratos y se encarga de SQLite. Así, las reglas financieras se pueden probar independientemente de Flutter y del dispositivo. [Libros](flutter_app/lib/libros/dominio/libros.dart) · [Movimientos](flutter_app/lib/movimientos/dominio/movimiento.dart) · [Caso de uso](flutter_app/lib/movimientos/aplicacion/guardar_transferencia.dart) · [Adaptador](flutter_app/lib/datos/repositorio_sqlite.dart)

**Ejemplo de transferencia.** Con ₡29.000 en Banco y ₡5.000 en Efectivo, transferir ₡10.000 con una comisión de ₡500 produce dos registros, cada uno con su ID. La transferencia acredita Efectivo y el gasto debita Banco. Los saldos resultantes son ₡18.500 y ₡15.000. Una colisión de ID al insertar la comisión revierte ambos registros. Tras confirmar la operación, la comisión tiene vida propia y se conserva al borrar la transferencia.

La aplicación rechaza una ruta de transferencia inválida o una comisión negativa con `ArgumentError`. Las restricciones de integridad generan `ConflictoDeDatos`. Otros fallos de almacenamiento se propagan al llamador. Quien reintenta una escritura conserva el ID original. Un reintento de una transferencia ya confirmada devuelve conflicto y conserva la operación anterior. Para registros nuevos se pueden generar identificadores aleatorios de 128 bits o proporcionar IDs existentes.

### Esquema y decisiones de almacenamiento

Se eligió SQLite por las transacciones, las claves foráneas entre registros del mismo libro y la posibilidad de migrar el esquema al abrir la base. El JSON completo del WebView depende de validaciones de la aplicación y exige reescribir el estado en cada cambio. Android usa `sqflite` 2.4.6. Las pruebas de escritorio usan `sqflite_common_ffi` 2.4.7 con archivos temporales y el mismo SQL. [Esquema ejecutable](flutter_app/lib/datos/esquema.dart) · [Versiones resueltas](flutter_app/pubspec.lock)

| Versión | Tablas | Datos y relaciones |
| --- | --- | --- |
| 1 | `libros`, `cuentas` | Cada libro tiene moneda base. La cuenta almacena moneda, tipo, saldo inicial, tasa vigente, fecha de apertura e inclusión en patrimonio. El nombre de cuenta es único en el libro. |
| 2 | `movimientos`, `metas` | El movimiento conserva fecha, importe, tasas usadas, importe recibido, categoría, miembro, etiqueta, nota y comprobante. Origen, destino y meta se referencian dentro del mismo libro. La meta tiene cuenta, objetivo, vencimiento y plan. |
| 2 | `presupuestos`, `recurrencias` | El presupuesto conserva límite, fechas, filtro de categoría, repetición y acumulación. La recurrencia conserva cuentas, próxima fecha, día ancla, ciclo y una plantilla de los campos del movimiento para su futura ejecución. |
| 2 | `catalogos`, `recordatorios`, `seleccion` | Categorías, miembros y etiquetas pertenecen a su libro. Cada recordatorio conserva mensaje, fecha, hora y repetición. Una fila opcional identifica el libro activo. |

Los importes se guardan en centésimos de la moneda de la cuenta. Por ejemplo, ₡500 se representa como `50000`. Las tasas se guardan como números reales. La transferencia recibe el importe de destino ya convertido y redondeado. Las cuentas conservan la tasa vigente y los movimientos conservan su tasa histórica. El saldo se deriva del inicial y los movimientos. La etapa de núcleo financiero implementará la conversión y los flujos de edición. La extracción de `saldo-v1` del WebView corresponde a la etapa de compatibilidad Android.

Al abrir una base nueva se ejecutan las migraciones en orden. Al abrir una base existente, se aplican las posteriores a su versión. SQLite mantiene la actualización en una transacción. Ante un error, la apertura falla y quedan disponibles la versión y los datos anteriores. Tras corregir la causa puede repetirse la apertura.

### Verificación de la persistencia

| Comando | Resultado el 20 de noviembre de 2026 |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test` y `flutter analyze` desde `flutter_app` | Formato correcto y análisis sin hallazgos. |
| `flutter test` desde `flutter_app` | Seis pruebas aprobadas. Cubren la pantalla inicial, reapertura de una base real, independencia de la comisión, reintentos concurrentes, rollback de una escritura parcial, aislamiento entre libros y recuperación de una migración fallida. |
| `flutter build apk --debug` desde `flutter_app` | APK generado e instalado en MoneyPlusLab con Android 15. Se verificaron la creación de `saldo-local.db` y la lectura de libros después de cerrar y reabrir la app. |
| `node pruebas.cjs` desde la raíz | Pasaron las pruebas de referencia de la app WebView. |

Los casos de persistencia usan datos ficticios. La prueba de recuperación introduce deliberadamente un conflicto de esquema, comprueba que SQLite revirtió los cambios parciales y vuelve a abrir el archivo después de retirar el conflicto de prueba. [Pruebas de persistencia](flutter_app/test/persistencia_test.dart)

## Núcleo financiero de Flutter

- **Libros y cuentas (#10).** Creá un libro para elegir su moneda base. El selector conserva el libro activo al reabrir Flutter. Para editar, usá el lápiz del libro o tocá el nombre de una cuenta. El nombre del libro es editable y la moneda base se fija al crearlo. El patrimonio aplica las tasas vigentes de las cuentas incluidas y separa activos de deuda. Pagar y cobrar se registran como transferencias entre la cuenta de préstamo y la contrapartida.
- **Movimientos y comisión (#11).** Usá **Nuevo movimiento** para registrar un ingreso, un gasto o una transferencia. Tocá un movimiento para editarlo o usá el icono de eliminar. Con Banco en ₡29.000 y Efectivo en ₡5.000, una transferencia de ₡10.000 con comisión de ₡500 deja ₡18.500 y ₡15.000. Si editás la transferencia a ₡8.000, quedan ₡20.500 y ₡13.000. Al eliminarla, quedan ₡28.500 y ₡5.000. La comisión sigue registrada en ambos pasos.
- **Importes, tasas y fechas (#12).** El importe se guarda en centésimos. El formulario acepta coma o punto decimal y operaciones con la misma precedencia que el calculador WebView. Los empates de redondeo se resuelven hacia el valor superior. La transferencia convierte con las tasas de origen y destino. Si una cuenta se conserva al editar el movimiento, se conserva su tasa histórica. La corrección deliberada frente a JavaScript es que Flutter rechaza fechas de calendario inexistentes, como `2026-02-30`. [Comparación con JavaScript](flutter_app/test/paridad_financiera_test.dart)

Las tasas se actualizan juntas para las cuentas de la misma moneda en un solo libro. El cambio de moneda de una cuenta queda bloqueado cuando tiene movimientos o metas. La escritura de un movimiento y de una comisión adicional queda en una sola transacción de SQLite. El cálculo de saldos admite una fecha de corte inclusiva y la pantalla de cuentas muestra el total del libro, como en WebView.

### Verificación del núcleo financiero

Instalá Node.js y agregalo al `PATH` para que la suite Flutter pueda ejecutar `assets/model.js` durante la comparación.

| Comando | Resultado |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test` y `flutter analyze` desde `flutter_app` | Formato correcto y análisis sin hallazgos. |
| `flutter test` desde `flutter_app` | Trece pruebas aprobadas, incluida la transferencia con comisión desde la pantalla con SQLite, el cálculo de deuda, los cobros y pagos, las tasas históricas y la comparación con JavaScript. |
| `node pruebas.cjs` desde la raíz | Pasaron las pruebas de referencia de la app WebView. |
| `flutter build apk --debug` desde `flutter_app` | Se generó el APK de desarrollo, se instaló en MoneyPlusLab con Android 15 y se verificó el arranque y la opción Nuevo libro en la pantalla inicial. |

## Interfaz e identidad de Flutter

- **Identidad (#14).** La propuesta conserva el nombre Saldo Local y usa la tipografía de sistema de Material 3. El lavanda identifica las acciones y transferencias, el menta acompaña ingresos y el durazno distingue gastos. Los iconos y textos acompañan el color para que cada tipo se pueda reconocer por más de una señal. Los pares de texto y fondo de estos tres tonos tienen contrastes de 11,45:1, 8,67:1 y 7,86:1. La identidad visual queda abierta a revisión. [Tema Flutter](flutter_app/lib/presentacion/tema.dart)
- **Pantalla principal (#15).** El selector sigue guardando el libro activo. Patrimonio, cuentas y movimientos mantienen su orden en una lista vertical. Los estados de carga, vacío y error tienen tratamiento propio. La entrada del contenido y el cambio del importe calculado usan transiciones breves.
- **Formularios (#16).** Los formularios tienen campos espaciados, vista previa del importe, sugerencias editables de categorías y calendario. La comisión aparece para transferencias. Nota, miembro y etiqueta se pueden desplegar cuando hacen falta. Si falla el guardado, se muestran el error y los datos ingresados para corregirlos. Las transiciones personalizadas respetan la preferencia del sistema de reducir animaciones.

### Verificación de la interfaz

| Comando | Resultado |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test` y `flutter analyze --no-pub` | Formato correcto y análisis sin hallazgos. |
| `flutter test --no-pub` | Catorce pruebas aprobadas. Los widgets verifican el selector de libro y un formulario de transferencia de 360 × 680 con el teclado simulado. La prueba introduce un cálculo inválido, verifica que no se guarde, corrige el importe y confirma los saldos. |
| `flutter build apk --debug --no-pub` | APK de Android compilado e instalado en MoneyPlusLab. Se verificó el arranque y la apertura del formulario de libros en el emulador. |
| `node pruebas.cjs` | Pasaron las pruebas de referencia de la app WebView. |

## Funciones avanzadas de Flutter

- **Reportes (#18).** Desde el libro activo, abrí **Reportes** y usá el botón de filtros. El rango explícito tiene prioridad sobre el mes. El filtro de cuenta incluye transferencias hacia esa cuenta. Los ingresos y gastos se agrupan por categoría, cuenta, miembro o etiqueta y se convierten con la tasa guardada en cada movimiento. El gráfico y la tabla de patrimonio usan todas las cuentas incluidas del libro y sus tasas actuales en cada fecha de corte.
- **Presupuestos y metas (#19).** Los presupuestos admiten fechas fijas o ciclos semanales y mensuales, además de inclusión o exclusión por categoría. La acumulación suma los límites previos y resta sus gastos, incluido un exceso. Los aportes a una meta son transferencias hacia su cuenta destino. El avance suma lo recibido en esa moneda. Al borrar el aporte se recalcula el avance y el gasto de comisión sigue disponible como registro independiente.
- **Agenda (#20).** Las recurrencias diarias, semanales y mensuales generan movimientos al abrir o reanudar la app. Cada generación y el avance de su fecha se confirman juntos en SQLite. Una recurrencia del día 31 se ajusta al último día de un mes corto y recupera el 31 cuando el mes permite volver a usarlo. Detener una recurrencia conserva los movimientos ya registrados.
- **Recordatorios de Android (#20).** Se guardan en SQLite y se programan con alarmas inexactas. Un aviso admite una fecha única o repetición cada uno o siete días. Android puede demorar la entrega. En Android 13 o posterior, la app solicita permiso de notificaciones. Android restaura las alarmas futuras mediante `BOOT_COMPLETED`. Si pasó un aviso único con el dispositivo apagado, figura como vencido. Una serie repetida continúa con su próxima ocurrencia. [Permiso de notificaciones](https://developer.android.com/develop/ui/views/notifications/notification-permission) · [Alarmas y reinicio](https://developer.android.com/develop/background-work/services/alarms/schedule#boot)

### Verificación de funciones avanzadas

| Comando o verificación | Resultado |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test` y `flutter analyze --no-pub` desde `flutter_app` | Formato correcto y análisis sin hallazgos. |
| `flutter test --no-pub` desde `flutter_app` | Veinte pruebas aprobadas. Incluyen comparación con el código WebView por Node.js, presupuestos y aportes, reanudación sin duplicados y reversión de un fallo al generar recurrencias. |
| `node pruebas.cjs` desde la raíz | Pasaron las pruebas de referencia de la app WebView. |
| `flutter build apk --debug --no-pub` desde `flutter_app` | APK de desarrollo compilado para Android. Se abrieron Reportes, Presupuestos y metas, y Agenda en MoneyPlusLab. |
| `adb shell dumpsys notification --noredact` en MoneyPlusLab con Android 15 | Se confirmó la entrega de una notificación local de prueba tras conceder permiso a la app. |
| `adb reboot` y `adb shell dumpsys alarm` en MoneyPlusLab | Se creó un recordatorio diario, se reinició el emulador y se confirmó que Android lo volvió a programar antes de abrir Flutter. |

## Compatibilidad e integración Android

- **Copias y CSV (#22).** Abrí **Archivos y privacidad** para guardar o restaurar la copia JSON versión 1 de todos los libros. La restauración confirma el reemplazo y lo ejecuta en una sola transacción. Un error de formato o de integridad conserva los datos previos. El CSV se importa en el libro activo. Los nombres de las cuentas deben coincidir y las transferencias se convierten con las tasas actuales. La copia JSON conserva tasas históricas, comprobantes y datos de planificación. El selector admite archivos de hasta 20 MiB. Las copias exportadas son archivos JSON y CSV legibles.
- **Migración desde WebView (#23).** La actualización abre una página local bajo el mismo origen del WebView, lee `saldo-v1` y copia el estado a SQLite si el destino está vacío. El esquema 3 registra la importación en la misma transacción que guarda los libros. Tras una interrupción, cerrar y reabrir permite reintentar. La fuente WebView se conserva. Si la importación no concluye, se puede restaurar un JSON desde **Archivos y privacidad**.
- **Integración con Android (#24).** El selector del sistema abre y guarda documentos sin pedir acceso general al almacenamiento. En **Más detalles** de un movimiento se puede adjuntar, reemplazar o quitar un comprobante. Android guarda una versión JPEG de hasta 900 px por lado. El bloqueo opcional usa credenciales del dispositivo o biometría fuerte en Android 11 o posterior. Al activarlo, la aplicación vuelve a pedir autenticación al regresar del fondo y protege su ventana de capturas. [Selector de archivos de Android](https://developer.android.com/training/data-storage/shared/documents-files)

### Ensayar la actualización desde WebView

La compilación habitual conserva el identificador `cr.lab.saldolocal_flutter` para desarrollo. Para un ensayo con datos ficticios, primero instalá la versión WebView `cr.lab.saldolocal` y guardá una copia JSON desde esa app. En `flutter_app`, establecé la propiedad Gradle `saldoId=cr.lab.saldolocal`. En PowerShell podés establecer la variable `SALDO_APPLICATION_ID` con el mismo valor. Compilá con un código de versión superior al de la instalación, por ejemplo `flutter build apk --debug --build-number=2` para actualizar desde el código 1. Firmá el APK con la clave original y verificá ambos certificados con `apksigner verify --print-certs`. Instalá con `adb install -r` para conservar el almacenamiento. Abrí la app y compará libro activo, movimientos y saldos correspondientes a la copia. Quitá la variable de entorno antes de volver al identificador habitual. [Firma de aplicaciones Android](https://developer.android.com/studio/publish/app-signing)

Si la firma original no está disponible o se está pasando entre identificadores de aplicación, exportá desde WebView con **Organizar → Archivos → Guardar copia** e importá desde Flutter con **Archivos y privacidad → Restaurar copia JSON**.

### Verificación de compatibilidad

| Comando | Resultado |
| --- | --- |
| `flutter analyze --no-pub` desde `flutter_app` | Análisis sin hallazgos. |
| `flutter test --no-pub` desde `flutter_app` | 24 pruebas aprobadas. La suite genera una copia con el código WebView, comprueba que WebView acepte la copia exportada por Flutter, verifica saldos, simula fallos transaccionales y comprueba el reintento y el CSV con comillas y saltos de línea. |
| `flutter build apk --debug --no-pub --build-number=2` | Se compiló el APK de ensayo y se comprobó que la firma de laboratorio coincidía con la versión WebView. |
| Actualización en un emulador aislado con Android 15 | Se instaló el APK firmado sobre la versión WebView, de código 1 a 2. SQLite conservó 1 libro, 2 cuentas y 3 movimientos, con saldos de ₡18.500 y ₡15.000. Al volver a abrir la app, la importación no se duplicó. |
| Selector, copia y comprobante en Android 15 | Se canceló el selector, se restauró un JSON de WebView, se guardó una copia con tres movimientos en Descargas y se adjuntó una imagen que siguió visible al reabrir el movimiento. |
| Bloqueo en Android 15 | Se verificó el aviso cuando faltaba una credencial. Con un PIN de ensayo se activó el bloqueo, se volvió a la app desde segundo plano, se canceló el diálogo y se comprobó que el contenido siguió oculto. El PIN volvió a mostrar la pantalla. |
| `node pruebas.cjs` desde la raíz | Pasaron las pruebas de referencia de WebView. |

## Contribuciones y licencia

Para proponer un cambio, creá una rama, realizá y probá tus modificaciones y abrí un pull request con una descripción del comportamiento y las pruebas realizadas.

El repositorio todavía no contiene una licencia de código abierto. Antes de reutilizar o redistribuir el código, consultá al titular sobre los permisos aplicables.
