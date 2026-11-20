$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
$env:JAVA_HOME = 'C:\Program Files\Android\Android Studio\jbr'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
$sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
$bt = Join-Path $sdk 'build-tools\36.0.0'
$platform = Join-Path $sdk 'platforms\android-37.0\android.jar'
function Ejecutar($programa, [string[]]$opciones) {
  & $programa @opciones
  if ($LASTEXITCODE -ne 0) { throw "Falló $programa con código $LASTEXITCODE" }
}
$build = Join-Path $PSScriptRoot 'build'
New-Item -ItemType Directory -Force "$build\classes","$build\dex" | Out-Null
Ejecutar "$bt\aapt2.exe" @('link','-o',"$build\base.apk",'-I',$platform,'--manifest','AndroidManifest.xml','-A','assets')
Ejecutar 'javac' @('-encoding','UTF-8','--release','8','-classpath',$platform,'-d',"$build\classes",'src\Main.java','src\Aviso.java','src\Bloqueo.java')
Ejecutar 'jar' @('cf',"$build\app.jar",'-C',"$build\classes",'.')
Ejecutar "$bt\d8.bat" @('--min-api','26','--lib',$platform,'--output',"$build\dex","$build\app.jar")
Ejecutar 'jar' @('uf',"$build\base.apk",'-C',"$build\dex",'classes.dex')
Ejecutar "$bt\zipalign.exe" @('-f','4',"$build\base.apk","$build\aligned.apk")
$key = "$build\laboratorio.jks"
if (!(Test-Path $key)) { Ejecutar 'keytool' @('-genkeypair','-keystore',$key,'-storepass','android','-keypass','android','-alias','lab','-keyalg','RSA','-validity','3650','-dname','CN=Laboratorio local') }
Ejecutar "$bt\apksigner.bat" @('sign','--ks',$key,'--ks-pass','pass:android','--out','SaldoLocal.apk',"$build\aligned.apk")
Ejecutar "$bt\apksigner.bat" @('verify','SaldoLocal.apk')
} finally {
  Pop-Location
}
