<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Habitacion;
use App\Models\TipoHabitacion;
use App\Services\HotelService;
use Illuminate\Http\Request;
use RuntimeException;

class HabitacionController extends Controller
{
    public const ESTADOS = ['DISPONIBLE', 'OCUPADA', 'SUCIA', 'MANTENIMIENTO'];

    public function __construct(private HotelService $hotel)
    {
    }

    public function index()
    {
        $habitaciones = Habitacion::with('tipo')->orderBy('Numero')->get();
        return view('admin.habitaciones.index', compact('habitaciones'));
    }

    public function create()
    {
        return $this->formulario(new Habitacion(['Estado' => 'DISPONIBLE']));
    }

    public function store(Request $request)
    {
        try {
            $this->hotel->crearHabitacion($this->datos($request));
        } catch (RuntimeException $e) {
            return back()->withInput()->with('error', $e->getMessage());
        }
        return redirect()->route('admin.habitaciones.index')->with('ok', 'Habitación creada.');
    }

    public function edit(Habitacion $habitacion)
    {
        return $this->formulario($habitacion);
    }

    public function update(Request $request, Habitacion $habitacion)
    {
        try {
            $this->hotel->actualizarHabitacion($habitacion->HabitacionId, $this->datos($request, $habitacion));
        } catch (RuntimeException $e) {
            return back()->withInput()->with('error', $e->getMessage());
        }
        return redirect()->route('admin.habitaciones.index')->with('ok', 'Habitación actualizada.');
    }

    public function destroy(Habitacion $habitacion)
    {
        try {
            $this->hotel->eliminarHabitacion($habitacion->HabitacionId);
        } catch (RuntimeException $e) {
            return back()->with('error', 'No se puede eliminar: la habitación tiene reservas.');
        }
        return back()->with('ok', 'Habitación eliminada.');
    }

    public function estado(Request $request, Habitacion $habitacion)
    {
        $request->validate(['Estado' => 'required|in:DISPONIBLE,SUCIA,MANTENIMIENTO']);
        if ($habitacion->Estado === 'OCUPADA') {
            return back()->with('error', 'Una habitación ocupada solo cambia con el check-out.');
        }
        try {
            $this->hotel->cambiarEstadoHabitacion(
                $habitacion->HabitacionId, $habitacion->TipoHabitacionId, $habitacion->Numero, $habitacion->Piso, $request->Estado
            );
        } catch (RuntimeException $e) {
            return back()->with('error', $e->getMessage());
        }
        return back()->with('ok', "Habitación {$habitacion->Numero}: {$request->Estado}.");
    }

    private function formulario(Habitacion $habitacion)
    {
        return view('admin.habitaciones.form', [
            'habitacion' => $habitacion,
            'tipos'      => TipoHabitacion::orderBy('Nombre')->get(),
            'estados'    => self::ESTADOS,
        ]);
    }

    private function datos(Request $request, ?Habitacion $habitacion = null): array
    {
        return $request->validate([
            'TipoHabitacionId' => 'required|integer|exists:TipoHabitacion,TipoHabitacionId',
            'Numero'           => 'required|string|max:10|unique:Habitacion,Numero,' . ($habitacion?->HabitacionId ?? 'NULL') . ',HabitacionId',
            'Piso'             => 'required|integer|min:0|max:50',
            'Estado'           => 'required|in:' . implode(',', self::ESTADOS),
        ]);
    }
}
