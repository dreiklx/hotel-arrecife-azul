<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Auditoria extends Model
{
    protected $table = 'Auditoria';
    protected $primaryKey = 'AuditoriaId';
    public $timestamps = false;

    protected $casts = ['Fecha' => 'datetime'];

    public function getDetalleAttribute(): array
    {
        return json_decode($this->Datos ?? '', true) ?: [];
    }
}
