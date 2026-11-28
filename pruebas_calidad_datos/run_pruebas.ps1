# Ejecuta las pruebas de calidad en orden y guarda cada salida en resultados\
# Requisito: haber corrido antes el ETL de la EA3 (scripts 01 a 05) o restaurado sus BK.
# Uso:  powershell -ExecutionPolicy Bypass -File run_pruebas.ps1 -Usuario root [-Puerto 3306]
param(
  [string]$Usuario = "root",
  [int]$Puerto = 3306,
  [string]$Mysql = "C:\Program Files\MySQL\MySQL Server 8.4\bin\mysql.exe",
  [switch]$SinContrasena
)
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$base = Split-Path -Parent $MyInvocation.MyCommand.Path
$out = Join-Path $base "resultados"
New-Item -ItemType Directory -Force $out | Out-Null
$args0 = @("-u$Usuario", "-P$Puerto", "--protocol=tcp", "--default-character-set=utf8mb4", "--table")
if (-not $SinContrasena) { $args0 += "-p" }   # se pide por consola, no se guarda
$pasos = @(
  @("00_preparar",         "source 00_preparar_resultados.sql"),
  @("01_origen",           "source 01_pruebas_origen.sql"),
  @("02_staging",          "source 02_pruebas_staging.sql"),
  @("03_datamart_antes",   "source 03_pruebas_datamart.sql", "SET @fase='ANTES'"),
  @("04_correcciones",     "source 04_correcciones_datamart.sql"),
  @("05_datamart_despues", "source 03_pruebas_datamart.sql", "SET @fase='DESPUES'"),
  @("06_resumen",          "source 05_resumen.sql")
)
Push-Location (Join-Path $base "sql")
try {
  foreach ($p in $pasos) {
    Write-Host ">> $($p[0])"
    $extra = @()
    if ($p.Count -gt 2) { $extra += "--init-command=$($p[2])" }   # fase ANTES / DESPUES
    $salida = & $Mysql @args0 @extra -e $p[1]
    if ($LASTEXITCODE -ne 0) { throw "Fallo el paso $($p[0])" }
    $salida | Out-File (Join-Path $out "salida_$($p[0]).txt") -Encoding utf8
  }
} finally { Pop-Location }
Write-Host "Pruebas terminadas. Salidas en $out"
