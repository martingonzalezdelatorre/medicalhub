import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/estado_asincrono.dart';
import '../data/mis_turnos_repositorio.dart';
import 'dialogo_turno_extra.dart';

enum _Vista { mes, semana, dia }

DateTime _soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _lunesDe(DateTime d) =>
    _soloFecha(d).subtract(Duration(days: d.weekday - DateTime.monday));

const _inicialesDias = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

String _euros(double v) =>
    NumberFormat.currency(locale: 'es_ES', symbol: '€').format(v);

String _horas(double h) =>
    h == h.roundToDouble() ? '${h.round()} h' : '${h.toStringAsFixed(1)} h';

/// Turnos hechos del profesional conectado (cualquier rol salvo administración y RR. HH.), en calendario mensual,
/// semanal o diario, con el resumen del periodo seleccionado: turnos completos, medios turnos y dobles turnos.
class PaginaMisTurnos extends ConsumerStatefulWidget {
  const PaginaMisTurnos({super.key});

  @override
  ConsumerState<PaginaMisTurnos> createState() => _EstadoPaginaMisTurnos();
}

class _EstadoPaginaMisTurnos extends ConsumerState<PaginaMisTurnos> {
  _Vista _vista = _Vista.mes;
  DateTime _ancla = _soloFecha(DateTime.now());

  /// Día pulsado en el calendario mensual; sin él, el detalle es el del mes completo.
  DateTime? _seleccion;

  /// Periodo seleccionado (el resumen se calcula sobre él).
  (DateTime, DateTime) get _periodo => switch (_vista) {
    _Vista.dia => (_ancla, _ancla),
    _Vista.semana => (
      _lunesDe(_ancla),
      _lunesDe(_ancla).add(const Duration(days: 6)),
    ),
    _Vista.mes => (
      DateTime(_ancla.year, _ancla.month, 1),
      DateTime(_ancla.year, _ancla.month + 1, 0),
    ),
  };

  /// Rango que se consulta: en el mes incluye los días de las semanas incompletas de los extremos.
  (DateTime, DateTime) get _rangoConsulta {
    final p = _periodo;
    return _vista == _Vista.mes
        ? (_lunesDe(p.$1), _lunesDe(p.$2).add(const Duration(days: 6)))
        : p;
  }

  void _mover(int sentido) => setState(() {
    _seleccion = null;
    _ancla = switch (_vista) {
      _Vista.dia => _ancla.add(Duration(days: sentido)),
      _Vista.semana => _ancla.add(Duration(days: 7 * sentido)),
      _Vista.mes => DateTime(_ancla.year, _ancla.month + sentido, 1),
    };
  });

  /// Turno que no estaba planificado: queda pendiente de aprobación y solo computa al aprobarse.
  Future<void> _anadirTurno() async {
    final enviado = await showDialog<bool>(
      context: context,
      builder: (_) => DialogoTurnoExtra(
        fechaInicial: _ancla.isAfter(DateTime.now())
            ? _soloFecha(DateTime.now())
            : _ancla,
      ),
    );
    if (enviado == true) ref.invalidate(misTurnosProvider);
  }

  String get _titulo {
    final p = _periodo;
    final corto = DateFormat('d MMM', 'es_ES');
    return switch (_vista) {
      _Vista.dia => toBeginningOfSentenceCase(
        DateFormat('EEEE d MMMM yyyy', 'es_ES').format(_ancla),
      ),
      _Vista.mes => toBeginningOfSentenceCase(
        DateFormat('MMMM yyyy', 'es_ES').format(_ancla),
      ),
      _Vista.semana =>
        '${corto.format(p.$1)} – ${corto.format(p.$2)} ${p.$2.year}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final rango = _rangoConsulta;
    final turnos = ref.watch(misTurnosProvider(rango));
    final periodo = _periodo;

    return Column(
      children: [
        _Cabecera(
          titulo: _titulo,
          vista: _vista,
          alCambiarVista: (v) => setState(() => _vista = v),
          alMover: _mover,
          alHoy: () => setState(() {
            _ancla = _soloFecha(DateTime.now());
            _seleccion = null;
          }),
          alAnadir: _anadirTurno,
        ),
        Expanded(
          child: EstadoAsincrono(
            valor: turnos,
            alReintentar: () => ref.invalidate(misTurnosProvider(rango)),
            constructor: (lista) {
              final delPeriodo = lista
                  .where(
                    (t) =>
                        !t.fecha.isBefore(periodo.$1) &&
                        !t.fecha.isAfter(periodo.$2),
                  )
                  .toList();
              final esMes = _vista == _Vista.mes;
              final dia = esMes ? _seleccion : null;
              final detalle = dia == null
                  ? delPeriodo
                  : lista.where((t) => t.fecha == dia).toList();
              final titulo = dia == null
                  ? _titulo
                  : toBeginningOfSentenceCase(
                      DateFormat('EEEE d MMMM yyyy', 'es_ES').format(dia),
                    );
              // Todo el contenido se desplaza junto (calendario, resumen y turnos): en móvil no cabe en una pantalla.
              return ListView(
                children: [
                  if (esMes)
                    _VistaMes(
                      ancla: _ancla,
                      seleccion: dia,
                      rango: rango,
                      turnos: lista,
                      // Volver a pulsar el día seleccionado muestra de nuevo el mes completo.
                      alPulsarDia: (d) => setState(() {
                        _seleccion = d == _seleccion ? null : d;
                        _ancla = d;
                      }),
                    )
                  else
                    _ListaDias(
                      desde: periodo.$1,
                      hasta: periodo.$2,
                      turnos: delPeriodo,
                      mostrarVacios: _vista == _Vista.dia,
                    ),
                  _Resumen(
                    titulo: titulo,
                    resumen: ResumenTurnos.de(detalle),
                  ),
                  if (esMes) ...[
                    // Turnos del día seleccionado o, sin selección, de todo el mes (hechos y pendientes).
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        dia == null ? 'Turnos del mes' : 'Turnos del día',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    _ListaDias(
                      desde: dia ?? periodo.$1,
                      hasta: dia ?? periodo.$2,
                      turnos: detalle,
                      mostrarVacios: dia != null,
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({
    required this.titulo,
    required this.vista,
    required this.alCambiarVista,
    required this.alMover,
    required this.alHoy,
    required this.alAnadir,
  });

  final String titulo;
  final _Vista vista;
  final ValueChanged<_Vista> alCambiarVista;
  final ValueChanged<int> alMover;
  final VoidCallback alHoy;
  final VoidCallback alAnadir;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          // En pantallas estrechas el título baja a su propia línea en lugar de desbordar.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width - 32,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Anterior',
                  onPressed: () => alMover(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                IconButton(
                  tooltip: 'Siguiente',
                  onPressed: () => alMover(1),
                  icon: const Icon(Icons.chevron_right),
                ),
                TextButton(onPressed: alHoy, child: const Text('Hoy')),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.titleMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: alAnadir,
                icon: const Icon(Icons.add),
                label: const Text('Añadir turno'),
              ),
              SegmentedButton<_Vista>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: _Vista.mes, label: Text('Mes')),
                  ButtonSegment(value: _Vista.semana, label: Text('Semana')),
                  ButtonSegment(value: _Vista.dia, label: Text('Día')),
                ],
                selected: {vista},
                onSelectionChanged: (s) => alCambiarVista(s.first),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Color _colorClase(ColorScheme cs, ClaseTurno c) => switch (c) {
  ClaseTurno.completo => cs.primary,
  ClaseTurno.medio => cs.tertiary,
  ClaseTurno.doble => cs.error,
};

String _etiquetaClase(ClaseTurno c) => switch (c) {
  ClaseTurno.completo => 'Turno completo',
  ClaseTurno.medio => 'Medio turno',
  ClaseTurno.doble => 'Doble turno',
};

/// Marca de un turno en el calendario. Forma: círculo = planificado, rombo = no planificado (turno extra).
/// Relleno = hecho, hueco = pendiente (o sin aprobar). El color indica la clase (completo, medio o doble).
class _Marca extends StatelessWidget {
  const _Marca({required this.turno, required this.color, this.tamano = 10});

  final TurnoHecho turno;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final marca = Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        shape: turno.esExtra ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: turno.esExtra ? BorderRadius.circular(1.5) : null,
        color: turno.realizado ? color : null,
        border: Border.all(color: color, width: 1.5),
      ),
    );
    return turno.esExtra
        ? Transform.rotate(angle: 0.785398, child: marca)
        : marca;
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final estilo = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    Widget item(Widget marca, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        marca,
        const SizedBox(width: 6),
        Text(texto, style: estilo),
      ],
    );
    TurnoHecho ejemplo({bool extra = false, bool hecho = true}) => TurnoHecho(
      id: '',
      fecha: DateTime(2000),
      inicio: '',
      fin: '',
      cruzaMedianoche: false,
      horas: 0,
      centro: '',
      servicio: '',
      tipoTurno: '',
      esGuardia: false,
      clase: ClaseTurno.completo,
      realizado: hecho,
      esExtra: extra,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          item(
            _Marca(turno: ejemplo(), color: cs.primary),
            'Planificado hecho',
          ),
          item(
            _Marca(turno: ejemplo(hecho: false), color: cs.primary),
            'Planificado pendiente',
          ),
          item(
            _Marca(turno: ejemplo(extra: true), color: cs.primary),
            'No planificado',
          ),
          item(
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.primary,
              ),
            ),
            'Completo',
          ),
          item(
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.tertiary,
              ),
            ),
            'Medio',
          ),
          item(
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: cs.error,
              ),
            ),
            'Doble',
          ),
        ],
      ),
    );
  }
}

class _VistaMes extends StatelessWidget {
  const _VistaMes({
    required this.ancla,
    required this.seleccion,
    required this.rango,
    required this.turnos,
    required this.alPulsarDia,
  });

  final DateTime ancla;
  final DateTime? seleccion;
  final (DateTime, DateTime) rango;
  final List<TurnoHecho> turnos;
  final ValueChanged<DateTime> alPulsarDia;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hoy = _soloFecha(DateTime.now());
    final semanas =
        (rango.$2.difference(rango.$1).inHours / 24).round() ~/ 7 + 1;
    final porDia = <DateTime, List<TurnoHecho>>{};
    for (final t in turnos) {
      porDia.putIfAbsent(t.fecha, () => []).add(t);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Row(
            children: [
              for (final d in _inicialesDias)
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var s = 0; s < semanas; s++)
            SizedBox(
              height: 64,
              child: Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: _celda(
                        context,
                        cs,
                        DateTime(
                          rango.$1.year,
                          rango.$1.month,
                          rango.$1.day + s * 7 + d,
                        ),
                        hoy,
                        porDia,
                      ),
                    ),
                ],
              ),
            ),
          const _Leyenda(),
        ],
      ),
    );
  }

  Widget _celda(
    BuildContext context,
    ColorScheme cs,
    DateTime dia,
    DateTime hoy,
    Map<DateTime, List<TurnoHecho>> porDia,
  ) {
    final delMes = dia.month == ancla.month;
    final lista = porDia[dia] ?? const <TurnoHecho>[];
    return InkWell(
      onTap: () => alPulsarDia(dia),
      child: Container(
        margin: const EdgeInsets.all(1),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: dia == hoy ? cs.primaryContainer.withAlpha(90) : null,
          border: dia == seleccion
              ? Border.all(color: cs.primary, width: 2)
              : Border.all(color: cs.outlineVariant.withAlpha(120)),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${dia.day}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: delMes ? null : cs.onSurfaceVariant.withAlpha(120),
                fontWeight: dia == hoy ? FontWeight.bold : null,
              ),
            ),
            const SizedBox(height: 2),
            Expanded(
              child: ClipRect(
                child: Wrap(
                  spacing: 3,
                  runSpacing: 3,
                  children: [
                    for (final t in lista)
                      Tooltip(
                        message:
                            '${t.esExtra ? 'No planificado · ' : ''}${_etiquetaClase(t.clase)} · ${t.inicio}–${t.fin}${t.realizado ? '' : ' (pendiente)'}',
                        child: _Marca(
                          turno: t,
                          color: _colorClase(cs, t.clase),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lista vertical por días (semana y día).
class _ListaDias extends StatelessWidget {
  const _ListaDias({
    required this.desde,
    required this.hasta,
    required this.turnos,
    required this.mostrarVacios,
  });

  final DateTime desde;
  final DateTime hasta;
  final List<TurnoHecho> turnos;
  final bool mostrarVacios;

  @override
  Widget build(BuildContext context) {
    final formato = DateFormat('EEEE d MMMM', 'es_ES');
    final dias = [
      for (
        var d = desde;
        !d.isAfter(hasta);
        d = DateTime(d.year, d.month, d.day + 1)
      )
        d,
    ];
    final visibles = [
      for (final d in dias)
        if (mostrarVacios || turnos.any((t) => t.fecha == d)) d,
    ];
    if (visibles.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('No hay turnos en este periodo.')),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final d in visibles) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(
                toBeginningOfSentenceCase(formato.format(d)),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            if (!turnos.any((t) => t.fecha == d))
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Sin turnos'),
              ),
            for (final t in turnos.where((t) => t.fecha == d))
              _TarjetaTurno(turno: t),
          ],
        ],
      ),
    );
  }
}

class _TarjetaTurno extends StatelessWidget {
  const _TarjetaTurno({required this.turno});

  final TurnoHecho turno;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rechazado = turno.estadoExtra == EstadoExtra.rechazado;
    final color = rechazado ? cs.outline : _colorClase(cs, turno.clase);
    final estado = switch (turno.estadoExtra) {
      EstadoExtra.pendiente => ' · Pendiente de aprobación',
      EstadoExtra.rechazado => ' · Rechazado',
      _ => turno.realizado ? '' : ' · Pendiente',
    };
    final icono = rechazado
        ? Icons.cancel_outlined
        : turno.estadoExtra == EstadoExtra.pendiente
        ? Icons.hourglass_top
        : turno.realizado
        ? Icons.check_circle
        : Icons.schedule;
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: Icon(icono, color: color),
        title: Text(
          '${turno.inicio} – ${turno.fin}${turno.cruzaMedianoche ? ' (+1)' : ''} · ${turno.tipoTurno}',
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${turno.servicio} · ${turno.centro}'),
            Text(
              '${_etiquetaClase(turno.clase)} · ${_horas(turno.horas)}$estado'
              '${turno.esExtra && turno.realizado && turno.importe != null ? ' · ${_euros(turno.importe!)}' : ''}',
            ),
            if (turno.esExtra)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Marca(turno: turno, color: color, tamano: 9),
                    const SizedBox(width: 8),
                    Text(
                      'No planificado',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.titulo, required this.resumen});

  final String titulo;
  final ResumenTurnos resumen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget dato(String etiqueta, String valor, {Color? color}) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          valor,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          etiqueta,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumen · $titulo',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 28,
              runSpacing: 12,
              children: [
                dato('Turnos hechos', '${resumen.hechos}'),
                dato('Completos', '${resumen.completos}', color: cs.primary),
                dato('Medios turnos', '${resumen.medios}', color: cs.tertiary),
                dato('Dobles turnos', '${resumen.dobles}', color: cs.error),
                dato(
                  'No planificados',
                  '${resumen.noPlanificados} (${_horas(resumen.horasNoPlanificadas)})',
                ),
                dato('Días con doble turno', '${resumen.diasDobles}'),
                dato('Horas hechas', _horas(resumen.horas)),
                dato(
                  'Pendientes',
                  '${resumen.pendientes} (${_horas(resumen.horasPendientes)})',
                ),
                if (resumen.extrasPendientesAprobacion > 0)
                  dato(
                    'Extra por aprobar',
                    '${resumen.extrasPendientesAprobacion}',
                  ),
                if (resumen.importeExtras > 0)
                  dato('Importe de extras', _euros(resumen.importeExtras)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Medio turno: hasta 6 h (en turnos extra, hasta 3 h). Doble turno: dos o más turnos completos el mismo día. '
              'Los turnos no planificados (extra) ya están incluidos en los totales y solo computan una vez aprobados.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
