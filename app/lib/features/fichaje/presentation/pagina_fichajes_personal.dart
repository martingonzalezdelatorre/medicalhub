import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/mapa_ubicaciones.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../estructura/data/estructura_repositorio.dart';
import '../../planificacion/presentation/tarjeta_turno.dart' show inicialesDe;
import '../data/fichajes_personal_repositorio.dart';

Color _verde() => Colors.green.shade600;
Color _naranja() => Colors.orange.shade800;

/// Color, icono y etiqueta de cada situación: verde si está en el hospital, naranja si ha fichado fuera de él.
(Color, IconData, String) _estilo(BuildContext context, SituacionHoraria s) => switch (s) {
      SituacionHoraria.trabajando => (_verde(), Icons.work_outline, 'Trabajando'),
      SituacionHoraria.enPausa => (_verde(), Icons.pause_circle_outline, 'En pausa'),
      SituacionHoraria.completada => (_verde(), Icons.check_circle_outline, 'Jornada completada'),
      SituacionHoraria.fueraDeJornada => (_naranja(), Icons.wrong_location_outlined, 'Fuera de jornada'),
      SituacionHoraria.sinUbicacion => (Theme.of(context).colorScheme.outline, Icons.location_disabled_outlined, 'Sin ubicación'),
    };

/// Grupo del resumen al que pertenece cada situación.
enum _Grupo { trabajando, fuera, completadas }

_Grupo? _grupoDe(SituacionHoraria s) => switch (s) {
      SituacionHoraria.trabajando || SituacionHoraria.enPausa => _Grupo.trabajando,
      SituacionHoraria.fueraDeJornada => _Grupo.fuera,
      SituacionHoraria.completada => _Grupo.completadas,
      SituacionHoraria.sinUbicacion => null,
    };

/// Control horario: quién está trabajando (verde, fichó dentro del hospital) y quién ha fichado fuera de él (naranja, fuera de jornada),
/// de todos los hospitales o de uno solo. Para administración y RR. HH.; el responsable de hospital solo ve los suyos (lo filtra la API).
class PaginaFichajesPersonal extends ConsumerStatefulWidget {
  const PaginaFichajesPersonal({super.key});

  @override
  ConsumerState<PaginaFichajesPersonal> createState() => _EstadoPaginaFichajesPersonal();
}

class _EstadoPaginaFichajesPersonal extends ConsumerState<PaginaFichajesPersonal> {
  late DateTimeRange _rango = _hoy();
  String? _centroId;
  _Grupo? _grupo;
  String _filtro = '';

  static DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTimeRange _hoy() => DateTimeRange(start: _dia(DateTime.now()), end: _dia(DateTime.now()));
  static DateTimeRange _ultimosSieteDias() => DateTimeRange(start: _dia(DateTime.now()).subtract(const Duration(days: 6)), end: _dia(DateTime.now()));

  bool get _esHoy => _rango.start == _hoy().start && _rango.end == _hoy().end;
  bool get _esSemana => _rango.start == _ultimosSieteDias().start && _rango.end == _ultimosSieteDias().end;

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
    final tema = Theme.of(context);
    final fecha = DateFormat('dd/MM/yyyy');
    final centros = (ref.watch(centrosProvider).value ?? const <CentroDto>[]).where((c) => c.activo).toList();
    final datos = ref.watch(fichajesPersonalProvider((_rango.start, _rango.end, _centroId)));
    return ContenidoCentrado(
      anchoMaximo: 900,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
        Text('Control horario', style: tema.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3)),
        const SizedBox(height: 4),
        Text('Verde: está en el hospital. Naranja: ha fichado fuera del hospital (fuera de jornada).', style: tema.textTheme.bodySmall),
        const SizedBox(height: 14),
        DropdownButtonFormField<String?>(
          key: ValueKey('hospital-$_centroId'),
          initialValue: centros.any((c) => c.id == _centroId) ? _centroId : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Hospital', prefixIcon: Icon(Icons.local_hospital_outlined), isDense: true),
          items: [
            const DropdownMenuItem(value: null, child: Text('General (todos los hospitales)')),
            for (final c in centros) DropdownMenuItem(value: c.id, child: Text(c.nombre, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => _centroId = v),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          ChoiceChip(label: const Text('Hoy'), selected: _esHoy, onSelected: (_) => setState(() => _rango = _hoy())),
          ChoiceChip(label: const Text('7 días'), selected: _esSemana, onSelected: (_) => setState(() => _rango = _ultimosSieteDias())),
          ActionChip(
            avatar: const Icon(Icons.date_range_outlined, size: 18),
            label: Text(_esHoy || _esSemana ? 'Otro periodo' : '${fecha.format(_rango.start)} – ${fecha.format(_rango.end)}'),
            onPressed: _elegirRango,
          ),
        ]),
        const SizedBox(height: 14),
        EstadoAsincrono(
          valor: datos,
          alReintentar: () => ref.invalidate(fichajesPersonalProvider),
          constructor: (lista) {
            final todos = lista.where((f) => f.estado != 'Descartado').toList();
            int cuenta(_Grupo g) => todos.where((f) => _grupoDe(f.situacion) == g).length;
            final visibles = todos
                .where((f) => _grupo == null || _grupoDe(f.situacion) == _grupo)
                .where((f) => _filtro.isEmpty || '${f.profesional} ${f.centro} ${f.servicio}'.toLowerCase().contains(_filtro))
                .toList()
              ..sort(_comparar);
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                for (final g in _Grupo.values) ...[
                  if (g != _Grupo.trabajando) const SizedBox(width: 8),
                  Expanded(child: _Resumen(grupo: g, numero: cuenta(g), seleccionado: _grupo == g, alPulsar: () => setState(() => _grupo = _grupo == g ? null : g))),
                ],
              ]),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Buscar profesional, hospital o servicio', isDense: true),
                onChanged: (v) => setState(() => _filtro = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 14),
              if (visibles.isEmpty)
                const EstadoVacio(mensaje: 'No hay fichajes en el periodo seleccionado.', icono: Icons.fingerprint)
              else if (_centroId == null)
                ..._porHospital(visibles)
              else
                for (final f in visibles) _TarjetaFichaje(fichaje: f, mostrarCentro: false, variosDias: _rango.start != _rango.end),
            ]);
          },
        ),
      ]),
    );
  }

  /// Primero quienes están trabajando, luego los de fuera de jornada, y al final el resto; dentro de cada uno, lo más reciente primero.
  static int _comparar(FichajePersonalDto a, FichajePersonalDto b) {
    int peso(FichajePersonalDto f) => switch (f.situacion) {
          SituacionHoraria.trabajando || SituacionHoraria.enPausa => 0,
          SituacionHoraria.fueraDeJornada => 1,
          _ => 2,
        };
    final c = peso(a).compareTo(peso(b));
    return c != 0 ? c : b.inicioUtc.compareTo(a.inicioUtc);
  }

  /// Vista general: los fichajes agrupados por hospital, con cuántos trabajan y cuántos están fuera en cada uno.
  List<Widget> _porHospital(List<FichajePersonalDto> lista) {
    final porCentro = <String, List<FichajePersonalDto>>{};
    for (final f in lista) {
      porCentro.putIfAbsent(f.centro, () => []).add(f);
    }
    final nombres = porCentro.keys.toList()..sort();
    return [
      for (final n in nombres) ...[
        _CabeceraHospital(nombre: n, fichajes: porCentro[n]!),
        for (final f in porCentro[n]!) _TarjetaFichaje(fichaje: f, mostrarCentro: false, variosDias: _rango.start != _rango.end),
        const SizedBox(height: 8),
      ],
    ];
  }
}

class _CabeceraHospital extends StatelessWidget {
  const _CabeceraHospital({required this.nombre, required this.fichajes});
  final String nombre;
  final List<FichajePersonalDto> fichajes;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final trabajan = fichajes.where((f) => _grupoDe(f.situacion) == _Grupo.trabajando).length;
    final fuera = fichajes.where((f) => _grupoDe(f.situacion) == _Grupo.fuera).length;
    Widget punto(Color c, int n) => Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 4),
            Text('$n', style: tema.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
      child: Row(children: [
        Icon(Icons.local_hospital_outlined, size: 18, color: tema.colorScheme.primary),
        const SizedBox(width: 6),
        Expanded(child: Text(nombre, style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis)),
        punto(_verde(), trabajan),
        punto(_naranja(), fuera),
      ]),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.grupo, required this.numero, required this.seleccionado, required this.alPulsar});
  final _Grupo grupo;
  final int numero;
  final bool seleccionado;
  final VoidCallback alPulsar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final (color, icono, etiqueta) = switch (grupo) {
      _Grupo.trabajando => (_verde(), Icons.work_outline, 'Trabajando'),
      _Grupo.fuera => (_naranja(), Icons.wrong_location_outlined, 'Fuera de jornada'),
      _Grupo.completadas => (tema.colorScheme.primary, Icons.check_circle_outline, 'Completadas'),
    };
    return Semantics(
      button: true,
      selected: seleccionado,
      child: InkWell(
        onTap: alPulsar,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: seleccionado ? 0.2 : 0.09),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: seleccionado ? color : Colors.transparent, width: 2),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icono, size: 20, color: color),
            const SizedBox(height: 6),
            Text('$numero', style: tema.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text(etiqueta, style: tema.textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700), maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}

String _duracion(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  return h > 0 ? '$h h $m min' : '$m min';
}

class _TarjetaFichaje extends StatelessWidget {
  const _TarjetaFichaje({required this.fichaje, required this.mostrarCentro, required this.variosDias});

  final FichajePersonalDto fichaje;
  final bool mostrarCentro;
  final bool variosDias;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cs = tema.colorScheme;
    final f = fichaje;
    final (color, icono, etiqueta) = _estilo(context, f.situacion);
    final hora = DateFormat(variosDias ? 'dd/MM HH:mm' : 'HH:mm');
    final fin = f.finUtc ?? (f.abierto ? DateTime.now().toUtc() : null);
    final periodo = '${hora.format(f.inicioUtc.toLocal())} – ${f.finUtc == null ? (f.abierto ? 'en curso' : '—') : hora.format(f.finUtc!.toLocal())}'
        '${fin == null ? '' : ' · ${_duracion(fin.difference(f.inicioUtc))}'}';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(color.withValues(alpha: 0.04), cs.surface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: color.withValues(alpha: 0.3))),
      child: Container(
        decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 5))),
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 20, backgroundColor: color.withValues(alpha: 0.16), child: Text(inicialesDe(f.profesional), style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.profesional, style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800), maxLines: 2, overflow: TextOverflow.ellipsis),
                Text(mostrarCentro ? '${f.centro} · ${f.servicio}' : f.servicio, style: tema.textTheme.bodySmall),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icono, size: 15, color: color),
                    const SizedBox(width: 4),
                    Flexible(child: Text(etiqueta, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12), overflow: TextOverflow.ellipsis)),
                  ]),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.schedule, size: 16, color: cs.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(child: Text(periodo, style: tema.textTheme.bodyMedium)),
            if (f.esTurnoExtra) Chip(label: const Text('Turno extra'), visualDensity: VisualDensity.compact, padding: EdgeInsets.zero, avatar: Icon(Icons.more_time_outlined, size: 16, color: cs.onSurfaceVariant)),
          ]),
          const SizedBox(height: 4),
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
          size: 18, color: u?.fueraDeZona == true ? _naranja() : cs.onSurfaceVariant),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          u == null
              ? '$etiqueta: sin ubicación'
              : '$etiqueta: ${u.fueraDeZona == true ? 'fuera del hospital' : 'en el hospital'} · ${situacionRespectoAlCentro(fichaje, u)}'
                  '${u.precisionMetros == null ? '' : ' (±${u.precisionMetros!.round()} m)'}',
          style: Theme.of(context).textTheme.bodySmall,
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
