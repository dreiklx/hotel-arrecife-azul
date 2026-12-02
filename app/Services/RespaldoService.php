<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;
use PDO;
use RuntimeException;

class RespaldoService
{
    public function carpeta(): ?string
    {
        $carpeta = config('respaldos.carpeta');

        if (! $carpeta) {
            $fila = DB::selectOne("SELECT CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(260)) AS Ruta");
            $carpeta = $fila->Ruta ?? null;
        }

        return $carpeta ? rtrim($carpeta, '\\/') : null;
    }

    public function sqlServer(): array
    {
        $pdo  = DB::connection('sqlsrv')->getPdo();
        $stmt = $pdo->prepare('EXEC sp_RespaldarBase ?');
        $stmt->execute([$this->carpeta()]);

        $fila = null;
        do {
            if ($stmt->columnCount() > 0) {
                $fila = $stmt->fetch(PDO::FETCH_ASSOC) ?: $fila;
            }
        } while ($stmt->nextRowset());

        if (! $fila) {
            throw new RuntimeException('SQL Server no devolvió el resultado del respaldo.');
        }

        return $fila;
    }

    public function descargable(?string $ruta): bool
    {
        $carpeta = $this->carpeta();
        if (! $carpeta || ! $ruta) {
            return false;
        }

        $real = realpath($ruta);

        return $real !== false
            && is_file($real)
            && is_readable($real)
            && str_starts_with(strtolower($real), strtolower(realpath($carpeta) ?: $carpeta) . DIRECTORY_SEPARATOR);
    }
}
