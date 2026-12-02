param(
    [string]$Servidor = "localhost",
    [string]$Puerto = ""
)

$ErrorActionPreference = "Stop"
$raiz = Split-Path -Parent $PSScriptRoot
$envArchivo = Join-Path $raiz ".env"
$secretos = Join-Path $PSScriptRoot ".secretos.local"

function Leer-Env($ruta, $clave) {
    if (-not (Test-Path $ruta)) { return $null }
    $linea = Get-Content $ruta | Where-Object { $_ -match "^\s*$clave\s*=" } | Select-Object -First 1
    if (-not $linea) { return $null }
    return ($linea -replace "^\s*$clave\s*=\s*", "").Trim().Trim('"')
}

function Ejecutar($texto, $color) { Write-Host $texto -ForegroundColor $color }

$claveApp = Leer-Env $envArchivo "DB_PASSWORD"
$usuario = Leer-Env $envArchivo "DB_USERNAME"
$base = Leer-Env $envArchivo "DB_DATABASE"
$host_ = Leer-Env $envArchivo "DB_HOST"
$puertoEnv = Leer-Env $envArchivo "DB_PORT"
if (-not $claveApp) { throw "Falta DB_PASSWORD en el archivo .env" }
if (-not (Test-Path $secretos)) { throw "Falta database\.secretos.local (viene en el ZIP de entrega)" }
$s = @{}
Get-Content $secretos | ForEach-Object { $k, $v = $_ -split "=", 2; $s[$k] = $v }

Ejecutar "== Diagnostico de acceso a SQL Server ==" Cyan
Ejecutar ("Archivo .env : {0}" -f $envArchivo) Gray
Ejecutar ("Conexion     : {0}:{1}  base={2}  usuario={3}" -f $host_, $puertoEnv, $base, $usuario) Gray

$salida = & sqlcmd -S $Servidor -E -C -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(SERVERPROPERTY('IsIntegratedSecurityOnly') AS INT), @@SERVERNAME, CAST(SERVERPROPERTY('ProductMajorVersion') AS NVARCHAR(10))" 2>&1
if ($LASTEXITCODE -ne 0) { Ejecutar "No se pudo entrar a SQL Server con autenticacion de Windows en '$Servidor'. Ejecute este script desde un usuario administrador de SQL Server o indique -Servidor." Red; Write-Host $salida; exit 1 }
$partes = ($salida | Select-Object -First 1) -split "\s+"
if ($partes[0] -eq "1") {
    Ejecutar "SQL Server esta en modo SOLO autenticacion de Windows. Cambie a modo mixto: SSMS > clic derecho al servidor > Propiedades > Seguridad > 'SQL Server y modo de autenticacion de Windows', reinicie el servicio y vuelva a ejecutar este script." Red
    exit 1
}
Ejecutar ("Instancia     : {0}  (modo mixto activo)" -f $partes[1]) Gray

$env:ClaveApp = $claveApp
$env:ClaveAdmin = $s["ClaveAdmin"]
$env:ClaveRecep = $s["ClaveRecep"]
& sqlcmd -S $Servidor -E -C -b -I -f 65001 -i (Join-Path $PSScriptRoot "sql\reparar_acceso.sql")
if ($LASTEXITCODE -ne 0) { Ejecutar "Fallo la reparacion de logins y usuarios." Red; exit 1 }
Ejecutar "Logins app_hotel, admin_hotel y recep_hotel creados/actualizados y habilitados; usuarios de la base vinculados." Green

$destino = if ($Puerto) { "$Servidor,$Puerto" } elseif ($puertoEnv) { "$host_,$puertoEnv" } else { $Servidor }
$null = & sqlcmd -S $destino -U $usuario -P $claveApp -C -d $base -b -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM ImagenSitio" 2>&1
if ($LASTEXITCODE -eq 0) {
    Ejecutar "PRUEBA OK: $usuario inicia sesion en $base y consulta ImagenSitio." Green
} else {
    Ejecutar "PRUEBA FALLIDA: $usuario no puede consultar ImagenSitio en $base (destino $destino)." Red
    & sqlcmd -S $Servidor -E -C -h -1 -W -Q "SET NOCOUNT ON; EXEC xp_readerrorlog 0, 1, N'18456'" 2>&1 | Select-Object -Last 6
    & sqlcmd -S $Servidor -E -C -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE WHEN DB_ID('$base') IS NULL THEN 'La base $base NO existe en esta instancia: ejecute database\instalar_bases.ps1' ELSE 'La base $base existe' END" 2>&1
    exit 1
}
