@echo off
setlocal
set "E=%~dp0entorno-emulador"
set "ANDROID_HOME=%E%\sdk"
set "ANDROID_SDK_ROOT=%ANDROID_HOME%"
set "ANDROID_USER_HOME=%E%\android"
set "ANDROID_EMULATOR_HOME=%ANDROID_USER_HOME%"
set "ANDROID_AVD_HOME=%E%\avd"
if not exist "%ANDROID_HOME%\emulator\emulator.exe" (
    echo Falta el emulador en entorno-emulador\sdk.
    exit /b 1
)
start "" "%ANDROID_HOME%\emulator\emulator.exe" -avd SaldoLocalPrueba
