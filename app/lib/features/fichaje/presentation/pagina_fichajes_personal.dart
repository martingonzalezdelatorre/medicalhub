import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/mapa_ubicaciones.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../data/fichajes_personal_repositorio.dart';

/// Fichajes del personal con su geolocalización (administración y RR. HH.; el responsable de hospital solo ve los de sus centros,
/// filtrado por la API).
class PaginaFichajesPersonal extends ConsumerStatefulWidget {
  const PaginaFichajesPersonal({super.key});

  @override
  ConsumerState<PaginaFichajesPersonal> createState() => _EstadoPaginaFichajesPersonal();
}

class _EstadoPaginaFichajesPersonal extends ConsumerState<PaginaFichajesPersonal> {
  late DateTimeRange _rango = _ultimosSieteDias();
  String _filtro = '';

  static DateTimeRange _ultimosSieteDias() {
    final hoy = DateTime.now();
    final d = DateTime(hoy.year, hoy.month, hoy.day);
    return DateTimeRange(start: d.subtract(const Duration(days: 6)), end: d);
  }

  Future<void> _elegirRango() async {
    final r = await showDateRangePicker(
      context: context,
      initialDateRange: _rango,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (r != null) setState(() => _rango = r);
  }

  @override
  Widget build(BuildContext context) {
    final fecha = DateFormat('dd/MM/yyyy');
    final datos = ref.watch(fichajesPersonalProvider((_rango.start, _rango.end)));
    return ContenidoCentrado(
      anchoMaximo: 900,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Fichajes del personal', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              OutlinedButton.icon(
                onPressed: _elegirRango,
                icon: const Icon(Icons.date_range_outlined),
                label: Text('${fecha.format(_rango.start)} – ${fecha.format(_rango.end)}'),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar profesional, centro o servicio', isDense: true),
                  onChanged: (v) => setState(() => _filtro = v.trim().toLowerCase()),
                ),
              ),
            ]),
          ]),
        ),
        Expanded(
          child: EstadoAsincrono(
            valor: datos,
            alReintentar: () => ref.invalidate(fichajesPersonalProvider),
            constructor: (lista) {
              final visibles = lista
                  .where((f) => _filtro.isEmpty || '${f.profesional} ${f.centro} ${f.servicio}'.toLowerCase().contains(_filtro))
                  .toList();
              if (visibles.isEmpty) return const EstadoVacio(mensaje: 'No hay fichajes en el periodo seleccionado.', icono: Icons.fingerprint);
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: visibles.length,
                itemBuilder: (_, i) => _TarjetaFichaje(fichaje: visibles[i]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _TarjetaFichaje extends StatelessWidget {
  const _TarjetaFichaje({required this.fichaje});

  final FichajePersonalDto fichaje;

  @override
  Widget build(BuildContext context) {
    final hora = DateFormat('dd/MM HH:mm');
    final f = fichaje;
    final periodo = '${hora.format(f.inicioUtc.toLocal())} – ${f.finUtc == null ? (f.abierto ? 'en curso' : '—') : hora.format(f.finUtc!.toLocal())}';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(f.profesional, style: Theme.of(context).textTheme.titleMedium)),
            if (f.esTurnoExtra) const Chip(label: Text('Turno extra'), visualDensity: VisualDensity.compact),
          ]),
          Text('${f.centro} · ${f.servicio}'),
          Text(periodo, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          _FilaUbicacion(etiqueta: 'Entrada', fichaje: f, ubicacion: f.entrada, registrada: true),
          _FilaUbicacion(etiqueta: 'Salida', fichaje: f, ubicacion: f.salida, registrada: !f.abierto),
          if (f.entrada != null || f.salida != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(onPressed: () => _verMapa(context, f), icon: const Icon(Icons.map_outlined), label: const Text('Ver en el mapa')),
            ),
        ]),
      ),
    );
  }
}

class _FilaUbicacion extends StatelessWidget {
  const _FilaUbicacion({required this.etiqueta, required this.fichaje, required this.ubicacion, required this.registrada});

  final String etiqueta;
  final FichajePersonalDto fichaje;
  final UbicacionFichaje? ubicacion;
  /// false si la marca aún no existe (jornada abierta): no se muestra como «sin ubicación».
  final bool registrada;

  @override
  Widget build(BuildContext context) {
    final u = ubicacion;
    if (u == null && !registrada) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Row(children: [
      Icon(u == null ? Icons.location_disabled_outlined : (u.fueraDeZona == true ? Icons.location_off_outlined : Icons.location_on_outlined),
          size: 18, color: u?.fueraDeZona == true ? Colors.orange.shade800 : cs.onSurfaceVariant),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          u == null
              ? '$etiqueta: sin ubicación'
              : '$etiqueta: ${u.coordenadas}${u.precisionMetros == null ? '' : ' (±${u.precisionMetros!.round()} m)'}'
                  ' · ${situacionRespectoAlCentro(fichaje, u)}',
        ),
      ),
      if (u != null)
        IconButton(
          tooltip: 'Copiar coordenadas',
          icon: const Icon(Icons.copy, size: 18),
          visualDensity: VisualDensity.compact,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: u.coordenadas));
            if (context.mounted) mostrarMensaje(context, 'Coordenadas copiadas');
          },
        ),
    ]);
  }
}

void _verMapa(BuildContext context, FichajePersonalDto f) {
  final marcas = [
    if (f.entrada != null)
      MarcaMapa(posicion: LatLng(f.entrada!.latitud, f.entrada!.longitud), etiqueta: 'Entrada', color: Colors.green.shade700, icono: Icons.login),
    if (f.salida != null)
      MarcaMapa(posicion: LatLng(f.salida!.latitud, f.salida!.longitud), etiqueta: 'Salida', color: Colors.red.shade700, icono: Icons.logout),
  ];
  showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(f.profesional),
      content: SizedBox(
        width: 560,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          MapaUbicaciones(marcas: marcas, centroGeovalla: f.centroPunto, radioMetros: f.centroRadioMetros, alto: 360),
          const SizedBox(height: 8),
          Text(f.centroPunto == null
              ? '${f.centro}: sin ubicación definida (no se puede comparar).'
              : 'Hospital y radio permitido de ${f.centro} en azul · verde: entrada · rojo: salida.'),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))],
    ),
  );
}
