param(
    [string]$Servidor = "localhost",
    [string]$ClaveDemo = "Hotel2026*",
    [switch]$Reiniciar,
    [switch]$OmitirMongo
)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$sql = Join-Path $PSScriptRoot "sql"
$envArchivo = Join-Path $raiz ".env"
$secretos = Join-Path $PSScriptRoot ".secretos.local"

function Leer-Env($ruta, $clave) {
    if (-not (Test-Path $ruta)) { return $null }
    $linea = Get-Content $ruta | Where-Object { $_ -match "^\s*$clave\s*=" } | Select-Object -First 1
    if (-not $linea) { return $null }
    return ($linea -replace "^\s*$clave\s*=\s*", "").Trim().Trim('"')
}

function Nueva-Clave {
    $a = -join ((48..57) + (65..90) + (97..122) | Get-Random -Count 18 | ForEach-Object { [char]$_ })
    return "Hk#${a}9!"
}

$claveApp = Leer-Env $envArchivo "DB_PASSWORD"
if (-not $claveApp) { throw "Defina DB_PASSWORD en el archivo .env (copie .env.example)." }

if (-not (Test-Path $secretos)) {
    @("ClaveMaestra=$(Nueva-Clave)", "ClaveAdmin=$(Nueva-Clave)", "ClaveRecep=$(Nueva-Clave)") | Set-Content $secretos -Encoding UTF8
}
$s = @{}
Get-Content $secretos | ForEach-Object { $k, $v = $_ -split "=", 2; $s[$k] = $v }

$env:ClaveApp = $claveApp
$env:ClaveMaestra = $s["ClaveMaestra"]
$env:ClaveAdmin = $s["ClaveAdmin"]
$env:ClaveRecep = $s["ClaveRecep"]
$env:ClaveDemo = $ClaveDemo
$env:HashDemo = (php -r 'echo password_hash(getenv("ClaveDemo"), PASSWORD_BCRYPT, ["cost" => 12]);')
if (-not $env:HashDemo) { throw "PHP no pudo generar el hash de la clave de demostración." }

function Ejecutar-Sql($archivo, $base = $null) {
    $parametros = @("-S", $Servidor, "-E", "-C", "-b", "-I", "-f", "65001", "-i", $archivo)
    if ($base) { $parametros += @("-d", $base) }
    & sqlcmd @parametros
    if ($LASTEXITCODE -ne 0) { throw "Falló la ejecución de $archivo" }
}

$existe = (& sqlcmd -S $Servidor -E -C -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name = 'HotelDB'").Trim()

if ($existe -eq "1" -and $Reiniciar) {
    $copia = (& sqlcmd -S $Servidor -E -C -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(260))").Trim()
    $archivoCopia = Join-Path $copia ("HotelDB_antes_de_reiniciar_{0}.bak" -f (Get-Date -Format "yyyyMMdd_HHmmss"))
    & sqlcmd -S $Servidor -E -C -b -Q "BACKUP DATABASE HotelDB TO DISK = N'$archivoCopia' WITH COPY_ONLY, INIT, CHECKSUM"
    if ($LASTEXITCODE -ne 0) { throw "No se pudo respaldar HotelDB; no se reinicia." }
    Write-Host "Respaldo previo: $archivoCopia"
    & sqlcmd -S $Servidor -E -C -b -Q "ALTER DATABASE HotelDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE HotelDB;"
    if ($LASTEXITCODE -ne 0) { throw "No se pudo reiniciar HotelDB." }
}

foreach ($archivo in "00_crear_base.sql", "01_estructura.sql", "02_cifrado.sql", "03_procedimientos_basicos.sql",
                     "04_procedimientos_no_basicos.sql", "05_triggers.sql", "06_seguridad.sql", "07_datos_demostracion.sql") {
    Write-Host "Ejecutando $archivo"
    Ejecutar-Sql (Join-Path $sql $archivo)
}

if (-not $OmitirMongo) {
    $env:HOTEL_MONGO_REINICIAR = if ($Reiniciar) { "1" } else { "0" }
    Write-Host "Inicializando hotel_mongo"
    & mongosh --quiet --file (Join-Path $PSScriptRoot "mongo\hotel_mongo.js")
    if ($LASTEXITCODE -ne 0) { throw "Falló la inicialización de MongoDB." }
}

Write-Host "Instalación terminada."
