<?php

namespace App\Models;

use Illuminate\Foundation\Auth\User as Authenticatable;

class Usuario extends Authenticatable
{
    protected $table = 'Usuario';
    protected $primaryKey = 'UsuarioId';
    public $timestamps = false;

    protected $fillable = ['PersonaId', 'Rol', 'ContrasenaHash', 'Activo'];
    protected $hidden = ['ContrasenaHash'];
    protected $casts = ['Activo' => 'boolean'];

    public function persona()
    {
        return $this->belongsTo(Persona::class, 'PersonaId', 'PersonaId');
    }

    public function getAuthPasswordName()
    {
        return 'ContrasenaHash';
    }

    public function getAuthPassword()
    {
        return $this->ContrasenaHash;
    }

    public function getRememberTokenName()
    {
        return null;
    }

    public function esAdmin(): bool
    {
        return $this->Rol === 'ADMINISTRADOR';
    }

    public function esEmpleado(): bool
    {
        return in_array($this->Rol, ['ADMINISTRADOR', 'RECEPCIONISTA']);
    }
}
