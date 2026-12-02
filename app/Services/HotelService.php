<?php

namespace App\Services;

use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class HotelService
{
    public function disponibilidad(string $entrada, string $salida, int $personas): array
    {
        return DB::select("
            SELECT t.TipoHabitacionId, t.Nombre, t.Descripcion, t.Capacidad, t.PrecioNoche, t.FotoUrl,
                   COUNT(h.HabitacionId) AS Libres
            FROM TipoHabitacion t
            JOIN Habitacion h ON h.TipoHabitacionId = t.TipoHabitacionId
            WHERE t.Activo = 1
              AND t.Capacidad >= ?
              AND h.Estado <> 'MANTENIMIENTO'
              AND NOT EXISTS (SELECT 1
                              FROM DetalleReserva d
                              JOIN Reserva r ON r.ReservaId = d.ReservaId
                              WHERE d.HabitacionId = h.HabitacionId
                                AND r.Estado IN ('PENDIENTE', 'CONFIRMADA', 'EN_CURSO')
                                AND r.FechaEntrada < ?
                                AND r.FechaSalida > ?)
            GROUP BY t.TipoHabitacionId, t.Nombre, t.Descripcion, t.Capacidad, t.PrecioNoche, t.FotoUrl
            ORDER BY t.PrecioNoche", [$personas, $salida, $entrada]);
    }

    public function crearReserva(int $personaId, int $tipoHabitacionId, string $fechaEntrada, string $fechaSalida,
                                 int $personas, float $adelanto = 0, ?string $metodo = null, bool $esperaDemo = false): object
    {
        return $this->select('sp_CrearReserva', [
            $personaId, $tipoHabitacionId, $fechaEntrada, $fechaSalida, $personas, $adelanto, $metodo, (int) $esperaDemo,
        ])[0];
    }

    public function checkIn(int $reservaId): void
    {
        $this->ejecutar('sp_CheckIn', [$reservaId]);
    }

    public function checkOut(int $reservaId, float $monto = 0, ?string $metodo = null): object
    {
        return $this->select('sp_CheckOut', [$reservaId, $monto, $metodo])[0];
    }

    public function cancelarReserva(int $reservaId): object
    {
        return $this->select('sp_CancelarReserva', [$reservaId])[0];
    }

    public function registrarCargo(int $reservaId, int $servicioId, int $cantidad = 1): void
    {
        $this->select('sp_Cargo_Insertar', [$reservaId, $servicioId, $cantidad]);
    }

    public function registrarPersona(string $tipo, string $cedula, string $nombre, string $apellidos, string $correo,
                                     ?string $telefono = null, ?string $nacionalidad = 'Costa Rica',
                                     ?string $puesto = null, ?float $salario = null, ?string $contrasenaHash = null): int
    {
        $fila = $this->select('sp_RegistrarPersona', [
            $tipo, $cedula, $nombre, $apellidos, $correo, $telefono, $nacionalidad, $puesto, $salario, $contrasenaHash,
        ])[0];

        return (int) $fila->PersonaId;
    }

    public function obtenerPersona(int $personaId): ?object
    {
        return $this->select('sp_ObtenerPersona', [$personaId])[0] ?? null;
    }

    public function reporteIngresos(string $desde, string $hasta): array
    {
        return $this->select('sp_ReporteIngresos', [$desde, $hasta]);
    }

    public function crearTipoHabitacion(array $d): int
    {
        return (int) $this->select('sp_TipoHabitacion_Insertar', [
            $d['Nombre'], $d['Descripcion'] ?? null, $d['Capacidad'], $d['PrecioNoche'], $d['FotoUrl'] ?? null, (int) $d['Activo'],
        ])[0]->TipoHabitacionId;
    }

    public function actualizarTipoHabitacion(int $id, array $d, ?string $fotoActual): void
    {
        $this->ejecutar('sp_TipoHabitacion_Actualizar', [
            $id, $d['Nombre'], $d['Descripcion'] ?? null, $d['Capacidad'], $d['PrecioNoche'], $d['FotoUrl'] ?? $fotoActual, (int) $d['Activo'],
        ]);
    }

    public function eliminarTipoHabitacion(int $id): void
    {
        $this->ejecutar('sp_TipoHabitacion_Eliminar', [$id]);
    }

    public function crearHabitacion(array $d): int
    {
        return (int) $this->select('sp_Habitacion_Insertar', [
            $d['TipoHabitacionId'], $d['Numero'], $d['Piso'], $d['Estado'],
        ])[0]->HabitacionId;
    }

    public function actualizarHabitacion(int $id, array $d): void
    {
        $this->ejecutar('sp_Habitacion_Actualizar', [$id, $d['TipoHabitacionId'], $d['Numero'], $d['Piso'], $d['Estado']]);
    }

    public function cambiarEstadoHabitacion(int $id, int $tipoId, string $numero, int $piso, string $estado): void
    {
        $this->ejecutar('sp_Habitacion_Actualizar', [$id, $tipoId, $numero, $piso, $estado]);
    }

    public function eliminarHabitacion(int $id): void
    {
        $this->ejecutar('sp_Habitacion_Eliminar', [$id]);
    }

    public function crearServicio(array $d): int
    {
        return (int) $this->select('sp_Servicio_Insertar', [$d['Nombre'], $d['Precio'], (int) $d['Activo']])[0]->ServicioId;
    }

    public function actualizarServicio(int $id, array $d): void
    {
        $this->ejecutar('sp_Servicio_Actualizar', [$id, $d['Nombre'], $d['Precio'], (int) $d['Activo']]);
    }

    public function eliminarServicio(int $id): void
    {
        $this->ejecutar('sp_Servicio_Eliminar', [$id]);
    }

    public function crearImagen(array $d): int
    {
        return (int) $this->select('sp_ImagenSitio_Insertar', [
            $d['HotelId'], $d['Tipo'], $d['Titulo'] ?? null, $d['ImagenUrl'], $d['Orden'], (int) $d['Activo'],
        ])[0]->ImagenId;
    }

    public function actualizarImagen(int $id, array $d, string $urlActual): void
    {
        $this->ejecutar('sp_ImagenSitio_Actualizar', [
            $id, $d['Tipo'], $d['Titulo'] ?? null, $d['ImagenUrl'] ?? $urlActual, $d['Orden'], (int) $d['Activo'],
        ]);
    }

    public function eliminarImagen(int $id): void
    {
        $this->ejecutar('sp_ImagenSitio_Eliminar', [$id]);
    }

    public function actualizarHotel(int $id, array $d, ?string $logoActual): void
    {
        $this->ejecutar('sp_Hotel_Actualizar', [
            $id, $d['Nombre'], $d['Descripcion'] ?? null, $d['LogoUrl'] ?? $logoActual, $d['Direccion'],
            $d['Latitud'] ?? null, $d['Longitud'] ?? null, $d['Telefono'], $d['Correo'], $d['PorcentajeImpuesto'],
        ]);
    }

    public function actualizarUsuario(int $id, string $rol, string $hash, bool $activo): void
    {
        $this->ejecutar('sp_Usuario_Actualizar', [$id, $rol, $hash, (int) $activo]);
    }

    private function select(string $procedimiento, array $parametros = []): array
    {
        try {
            return DB::select($this->sql($procedimiento, $parametros), $parametros);
        } catch (QueryException $e) {
            throw $this->traducir($e);
        }
    }

    private function ejecutar(string $procedimiento, array $parametros = []): void
    {
        try {
            DB::statement($this->sql($procedimiento, $parametros), $parametros);
        } catch (QueryException $e) {
            throw $this->traducir($e);
        }
    }

    private function sql(string $procedimiento, array $parametros): string
    {
        $marcas = implode(', ', array_fill(0, count($parametros), '?'));
        return trim("EXEC {$procedimiento} {$marcas}");
    }

    private function traducir(QueryException $e): RuntimeException
    {
        $codigo = (int) ($e->errorInfo[1] ?? 0);

        if ($codigo >= 50000) {
            $mensaje = $e->errorInfo[2] ?? $e->getMessage();
            $mensaje = preg_replace('/^(\[[^\]]*\])+\s*/', '', $mensaje);
            return new RuntimeException($mensaje, $codigo, $e);
        }

        $texto = match ($codigo) {
            547 => 'No se puede completar la operación: el registro está relacionado con otros datos. Desactívelo en su lugar.',
            2601, 2627 => 'Ya existe un registro con ese valor.',
            8152 => 'Uno de los textos es demasiado largo.',
            default => null,
        };
        if ($texto) {
            return new RuntimeException($texto, $codigo, $e);
        }

        report($e);
        return new RuntimeException('Ocurrió un error con la base de datos. Intente de nuevo.', $codigo, $e);
    }
}
