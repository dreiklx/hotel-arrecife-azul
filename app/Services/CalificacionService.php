<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;
use Throwable;

class CalificacionService
{
    private ?array $cache = null;

    public function promedios(): array
    {
        if ($this->cache !== null) {
            return $this->cache;
        }

        try {
            $cursor = DB::connection('mongodb')->getCollection('resenas')->aggregate([
                ['$group' => [
                    '_id'      => '$tipoHabitacion',
                    'promedio' => ['$avg' => '$calificacion'],
                    'total'    => ['$sum' => 1],
                ]],
                ['$sort' => ['promedio' => -1]],
            ], ['typeMap' => ['root' => 'array', 'document' => 'array']]);

            $resultado = [];
            foreach ($cursor as $fila) {
                $resultado[$fila['_id']] = [
                    'promedio' => round((float) $fila['promedio'], 1),
                    'total'    => (int) $fila['total'],
                ];
            }
        } catch (Throwable) {
            $resultado = [];
        }

        return $this->cache = $resultado;
    }
}
