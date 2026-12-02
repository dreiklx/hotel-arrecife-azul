<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Servicio;
use App\Services\HotelService;
use Illuminate\Http\Request;
use RuntimeException;

class ServicioController extends Controller
{
    public function __construct(private HotelService $hotel)
    {
    }

    public function index()
    {
        return view('admin.servicios.index', ['servicios' => Servicio::orderBy('Nombre')->get()]);
    }

    public function create()
    {
        return view('admin.servicios.form', ['servicio' => new Servicio(['Activo' => true])]);
    }

    public function store(Request $request)
    {
        try {
            $this->hotel->crearServicio($this->datos($request));
        } catch (RuntimeException $e) {
            return back()->withInput()->with('error', $e->getMessage());
        }
        return redirect()->route('admin.servicios.index')->with('ok', 'Servicio creado.');
    }

    public function edit(Servicio $servicio)
    {
        return view('admin.servicios.form', compact('servicio'));
    }

    public function update(Request $request, Servicio $servicio)
    {
        try {
            $this->hotel->actualizarServicio($servicio->ServicioId, $this->datos($request, $servicio));
        } catch (RuntimeException $e) {
            return back()->withInput()->with('error', $e->getMessage());
        }
        return redirect()->route('admin.servicios.index')->with('ok', 'Servicio actualizado.');
    }

    public function destroy(Servicio $servicio)
    {
        try {
            $this->hotel->eliminarServicio($servicio->ServicioId);
        } catch (RuntimeException $e) {
            return back()->with('error', 'No se puede eliminar: ya se usó en consumos. Desactívelo en su lugar.');
        }
        return back()->with('ok', 'Servicio eliminado.');
    }

    private function datos(Request $request, ?Servicio $servicio = null): array
    {
        $d = $request->validate([
            'Nombre' => 'required|string|max:80|unique:Servicio,Nombre,' . ($servicio?->ServicioId ?? 'NULL') . ',ServicioId',
            'Precio' => 'required|numeric|min:1',
        ]);
        $d['Activo'] = $request->boolean('Activo');
        return $d;
    }
}
