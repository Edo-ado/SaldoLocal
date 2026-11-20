# Saldo Local

Saldo Local es una aplicación Android para registrar y consultar finanzas personales. Permite organizar movimientos en libros, llevar saldos por cuenta y revisar ingresos, gastos y transferencias. Su interfaz está en español y los datos se guardan localmente en el dispositivo.

El proyecto está en desarrollo. Actualmente incluye categorías, miembros y etiquetas, varias monedas con tasas de cambio, presupuestos, metas, movimientos recurrentes, reportes, comprobantes y opciones de exportación e importación. La copia JSON y el CSV se gestionan desde la aplicación. Usá datos de prueba mientras evaluás sus funciones.

## Actualizaciones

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

## Contribuciones y licencia

Para proponer un cambio, creá una rama, realizá y probá tus modificaciones y abrí un pull request con una descripción del comportamiento y las pruebas realizadas.

El repositorio todavía no contiene una licencia de código abierto. Antes de reutilizar o redistribuir el código, consultá al titular sobre los permisos aplicables.
