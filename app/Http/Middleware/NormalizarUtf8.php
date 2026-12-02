<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;

class NormalizarUtf8
{
    public function handle(Request $request, Closure $next)
    {
        $request->request->replace($this->normalizar($request->request->all()));
        $request->query->replace($this->normalizar($request->query->all()));

        return $next($request);
    }

    private function normalizar(array $datos): array
    {
        foreach ($datos as $clave => $valor) {
            if (is_array($valor)) {
                $datos[$clave] = $this->normalizar($valor);
            } elseif (is_string($valor) && ! mb_check_encoding($valor, 'UTF-8')) {
                $datos[$clave] = mb_convert_encoding($valor, 'UTF-8', 'Windows-1252');
            }
        }

        return $datos;
    }
}
