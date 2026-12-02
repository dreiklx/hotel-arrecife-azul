
<div class="row g-3 mb-4">
    <div class="col-lg-6">
        <div class="card h-100">
            <div class="card-header">Ingresos de los últimos 6 meses <span class="text-muted small">· SQL Server, sp_ReporteIngresos</span></div>
            <div class="card-body"><canvas id="graficoIngresos" height="220"></canvas></div>
        </div>
    </div>
    <div class="col-lg-3 col-md-6">
        <div class="card h-100">
            <div class="card-header">Habitaciones hoy <span class="text-muted small">· SQL Server</span></div>
            <div class="card-body"><canvas id="graficoHabitaciones" height="220"></canvas></div>
        </div>
    </div>
    <div class="col-lg-3 col-md-6">
        <div class="card h-100">
            <div class="card-header">Calificación promedio <span class="text-muted small">· MongoDB, aggregate</span></div>
            <div class="card-body"><canvas id="graficoCalificaciones" height="220"></canvas></div>
        </div>
    </div>
</div>

@push('scripts')
<script src="{{ asset('assets/js/chart.umd.js') }}"></script>
<script>
document.addEventListener('DOMContentLoaded', () => {
    if (typeof Chart === 'undefined') return;

    const datos   = @json($graficos);
    const colones = v => '₡' + Number(v).toLocaleString('es-CR', { maximumFractionDigits: 0 });
    const colores = {
        bosque: '#0b3c5d', musgo: '#0e7490', lima: '#7dd3dc',
        coral: '#f54320', ceniza: '#cfd9e1', tinta: '#0f2233'
    };
    Chart.defaults.font.family = "'Inter', system-ui, sans-serif";
    Chart.defaults.color = '#3d5266';

    new Chart(document.getElementById('graficoIngresos'), {
        type: 'bar',
        data: {
            labels: datos.ingresos.meses,
            datasets: [
                { label: 'Hospedaje', data: datos.ingresos.hospedaje, backgroundColor: colores.bosque, borderRadius: 4 },
                { label: 'Consumos',  data: datos.ingresos.consumos,  backgroundColor: colores.lima,   borderRadius: 4 }
            ]
        },
        options: {
            responsive: true,
            scales: {
                x: { stacked: true, grid: { display: false } },
                y: { stacked: true, ticks: { callback: colones } }
            },
            plugins: { tooltip: { callbacks: { label: c => c.dataset.label + ': ' + colones(c.parsed.y) } } }
        }
    });

    const estados = { DISPONIBLE: colores.lima, OCUPADA: colores.bosque, SUCIA: colores.ceniza, MANTENIMIENTO: colores.coral };
    new Chart(document.getElementById('graficoHabitaciones'), {
        type: 'doughnut',
        data: {
            labels: Object.keys(datos.habitaciones),
            datasets: [{
                data: Object.values(datos.habitaciones),
                backgroundColor: Object.keys(datos.habitaciones).map(e => estados[e] ?? colores.tinta),
                borderColor: '#fff', borderWidth: 2
            }]
        },
        options: { cutout: '60%', plugins: { legend: { position: 'bottom' } } }
    });

    new Chart(document.getElementById('graficoCalificaciones'), {
        type: 'bar',
        data: {
            labels: Object.keys(datos.calificaciones),
            datasets: [{
                label: 'Promedio',
                data: Object.values(datos.calificaciones).map(c => c.promedio),
                backgroundColor: colores.musgo, borderRadius: 4
            }]
        },
        options: {
            indexAxis: 'y',
            scales: { x: { min: 0, max: 5, ticks: { stepSize: 1 } }, y: { grid: { display: false } } },
            plugins: {
                legend: { display: false },
                tooltip: { callbacks: { label: c => {
                    const info = Object.values(datos.calificaciones)[c.dataIndex];
                    return '★ ' + info.promedio + ' (' + info.total + ' reseñas)';
                } } }
            }
        }
    });
});
</script>
@endpush
