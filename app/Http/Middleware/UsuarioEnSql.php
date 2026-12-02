<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Throwable;

class UsuarioEnSql
{
    public function handle(Request $request, Closure $next)
    {
        if (Auth::check()) {
            try {
                DB::statement(
                    "DECLARE @Usuario NVARCHAR(256) = ?;
                     EXEC sp_set_session_context @key = N'usuario', @value = @Usuario;",
                    [Auth::user()->persona->Correo]
                );
            } catch (Throwable $e) {
                Log::warning('UsuarioEnSql: ' . $e->getMessage());
            }
        }

        return $next($request);
    }
}
