# Saldo Local

Saldo Local es una aplicación Android para registrar y consultar finanzas personales. Permite organizar movimientos en libros, llevar saldos por cuenta y revisar ingresos, gastos y transferencias. Su interfaz está en español y los datos se guardan localmente en el dispositivo.

El proyecto está en desarrollo. Actualmente incluye categorías, miembros y etiquetas, varias monedas con tasas de cambio, presupuestos, metas, movimientos recurrentes, reportes, comprobantes y opciones de exportación e importación. La copia JSON y el CSV se gestionan desde la aplicación. Usá datos de prueba mientras evaluás sus funciones.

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

## Contribuciones y licencia

Para proponer un cambio, creá una rama, realizá y probá tus modificaciones y abrí un pull request con una descripción del comportamiento y las pruebas realizadas.

El repositorio todavía no contiene una licencia de código abierto. Antes de reutilizar o redistribuir el código, consultá al titular sobre los permisos aplicables.
