# Ejecuta todo el proceso ETL en orden y guarda la salida de cada paso en ..\capturas\salida_XX.txt
# Uso:  powershell -ExecutionPolicy Bypass -File run_etl.ps1 -Usuario root [-Puerto 3306] [-Mysql "ruta\mysql.exe"]
# Pide la contrasena por consola (no se guarda en ningun archivo).
param(
  [string]$Usuario = "root",
  [int]$Puerto = 3306,
  [string]$Mysql = "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe",
  [switch]$SinContrasena
)
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8   # tildes correctas en las salidas
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$out = Join-Path (Split-Path -Parent $dir) "capturas"
New-Item -ItemType Directory -Force $out | Out-Null
$args0 = @("-u$Usuario", "-P$Puerto", "--protocol=tcp", "--default-character-set=utf8mb4", "--table")
if (-not $SinContrasena) { $args0 += "-p" }
$pasos = "01_jardineria_origen","02_staging_extraccion","03_verificacion_staging","04_datamart_ddl","05_transformacion_carga","06_validacion_datamart","07_preguntas_negocio","08_analisis_adicional","09_verificar_restauracion"
foreach ($p in $pasos) {
  Write-Host ">> Ejecutando $p.sql"
  Push-Location $dir   # se ejecuta desde la carpeta de scripts: "source" usa nombres sin tildes
  & $Mysql @args0 -e "source $p.sql" | Out-File (Join-Path $out ("salida_" + $p + ".txt")) -Encoding utf8
  Pop-Location
  if ($LASTEXITCODE -ne 0) { throw "Fallo $p" }
}
Write-Host "ETL terminado. Salidas en $out"
