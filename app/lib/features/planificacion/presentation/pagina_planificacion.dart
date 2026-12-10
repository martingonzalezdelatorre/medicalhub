import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/auth/modelos.dart';
import '../../../core/tema/tema.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../../core/errores/fallo_api.dart';
import '../../ausencias/data/ausencias_repositorio.dart';
import '../../profesionales/data/profesionales_repositorio.dart';
import '../../estructura/data/estructura_repositorio.dart';
import '../data/planificacion_repositorio.dart';
import 'hoja_turno.dart';
import 'nuevo_turno.dart';
import 'tarjeta_turno.dart';

enum VistaCalendario { dia, semana, mes, agenda }

DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime lunesDe(DateTime d) => soloFecha(d).subtract(Duration(days: d.weekday - DateTime.monday));

/// Calendario de planificación (día, semana, mes y agenda). En pantallas estrechas la cuadrícula semanal
/// se muestra como agenda vertical y se propone la agenda por defecto.
class PaginaPlanificacion extends ConsumerStatefulWidget {
  const PaginaPlanificacion({super.key, this.fechaInicial, this.propia = false});

  final DateTime? fechaInicial;

  /// true = «mi planificación» (solo los turnos del profesional conectado).
  final bool propia;

  @override
  ConsumerState<PaginaPlanificacion> createState() => _EstadoPaginaPlanificacion();
}

class _EstadoPaginaPlanificacion extends ConsumerState<PaginaPlanificacion> {
  VistaCalendario? _vista;
  late DateTime _ancla = soloFecha(widget.fechaInicial ?? DateTime.now());
  String? _centroId;
  String? _servicioId;
  bool _soloSinCubrir = false;
  bool _panelProfesionales = false;
  /// Últimos cambios hechos arrastrando, del más antiguo al más reciente; cada uno sabe cómo revertirse.
  final _cambios = <Future<void> Function()>[];

  static const _estrecho = 600.0;

  (DateTime, DateTime) _rango(VistaCalendario v) => switch (v) {
        VistaCalendario.dia => (_ancla, _ancla),
        VistaCalendario.semana => (lunesDe(_ancla), lunesDe(_ancla).add(const Duration(days: 6))),
        VistaCalendario.mes => (
            lunesDe(DateTime(_ancla.year, _ancla.month, 1)),
            lunesDe(DateTime(_ancla.year, _ancla.month + 1, 0)).add(const Duration(days: 6)),
          ),
        VistaCalendario.agenda => (_ancla, _ancla.add(const Duration(days: 13))),
      };

  void _mover(int sentido, VistaCalendario v) => setState(() {
        _ancla = switch (v) {
          VistaCalendario.dia => _ancla.add(Duration(days: sentido)),
          VistaCalendario.semana => _ancla.add(Duration(days: 7 * sentido)),
          VistaCalendario.mes => DateTime(_ancla.year, _ancla.month + sentido, 1),
          VistaCalendario.agenda => _ancla.add(Duration(days: 14 * sentido)),
        };
      });

  String _titulo(VistaCalendario v, (DateTime, DateTime) r) {
    final largo = DateFormat('EEEE d MMMM yyyy', 'es_ES');
    final corto = DateFormat('d MMM', 'es_ES');
    return switch (v) {
      VistaCalendario.dia => toBeginningOfSentenceCase(largo.format(_ancla)),
      VistaCalendario.mes => toBeginningOfSentenceCase(DateFormat('MMMM yyyy', 'es_ES').format(_ancla)),
      _ => '${corto.format(r.$1)} – ${corto.format(r.$2)} ${r.$2.year}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final vista = _vista ?? (ancho < _estrecho ? VistaCalendario.agenda : VistaCalendario.semana);
    final rango = _rango(vista);
    final perfil = ref.watch(authProvider).perfil;
    final puedeGestionar = perfil != null && (perfil.tieneRol(Rol.administradorSociedad) || perfil.tieneRol(Rol.coordinadorMedico));

    final filtro = FiltroCalendario(
      desde: rango.$1,
      hasta: rango.$2,
      centroId: _centroId,
      servicioId: _servicioId,
      soloSinCubrir: _soloSinCubrir,
      propia: widget.propia,
    );
    final turnos = ref.watch(turnosProvider(filtro));
    // En «Mi planificación» también se ven los días que el profesional ofreció y el coordinador aprobó (no son turnos asignados).
    final ofrecidas = widget.propia ? ofrecidasEnRango(ref.watch(miDisponibilidadProvider).value ?? const [], rango.$1, rango.$2) : const <DiaOfrecido>[];

    void abrirTurno(TurnoDto turno) => showDialog<void>(
        context: context, builder: (_) => HojaTurno(turnoId: turno.id, filtro: filtro, puedeGestionar: puedeGestionar && !widget.propia));
    final arrastrar = puedeGestionar && !widget.propia;
    Future<void> deshacerUltimo() async {
      if (_cambios.isEmpty) return;
      final t = AppLocalizations.of(context);
      final ultimo = _cambios.removeLast();
      try {
        await ultimo();
      } catch (e) {
        if (mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
      }
      ref.invalidate(turnosProvider(filtro));
      if (mounted) setState(() {});
    }

    Future<void> soltar(TurnoDto turno, ArrastreProfesional a) async {
      final t = AppLocalizations.of(context);
      final repo = ref.read(planificacionRepositorioProvider);
      final n = turno.necesidades.where((n) => n.plazasLibres > 0).firstOrNull;
      if (n == null) {
        mostrarMensaje(context, t.turnoCompleto);
        return;
      }
      void refrescar() {
        ref.invalidate(turnosProvider(filtro));
      }

      if (a.grupo.isNotEmpty) {
        // Varias personas a la vez: se reparten entre las plazas libres del turno; las que no encajan se indican.
        final libres = {for (final x in turno.necesidades) x.id: x.plazasLibres};
        final creadas = <String>[];
        final fallos = <String>[];
        for (final p in [a, ...a.grupo]) {
          final destino = libres.entries.where((e) => e.value > 0).firstOrNull;
          if (destino == null) {
            fallos.add(p.nombre);
            continue;
          }
          try {
            final r = await repo.asignar(destino.key, p.profesionalId);
            libres[destino.key] = destino.value - 1;
            creadas.add(r.id);
          } on FalloApi {
            fallos.add(p.nombre);
          }
        }
        refrescar();
        if (creadas.isNotEmpty) {
          _cambios.add(() async {
            for (final id in creadas) {
              await repo.quitarAsignacion(id);
            }
          });
          setState(() {});
        }
        if (!context.mounted) return;
        mostrarMensaje(context, fallos.isEmpty ? t.asignadosN(creadas.length) : '${t.asignadosN(creadas.length)} · ${t.noAsignados(fallos.join(', '))}');
        return;
      }

      try {
        final r = await repo.asignar(n.id, a.profesionalId);
        if (a.asignacionOrigenId != null) await repo.quitarAsignacion(a.asignacionOrigenId!);
        refrescar();
        if (!context.mounted) return;
        _cambios.add(() async {
          await repo.quitarAsignacion(r.id);
          if (a.necesidadOrigenId != null) await repo.asignar(a.necesidadOrigenId!, a.profesionalId);
        });
        if (_cambios.length > 20) _cambios.removeAt(0);
        setState(() {});
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(a.asignacionOrigenId == null ? t.asignadoA(a.nombre) : t.movidoA(a.nombre)),
            action: SnackBarAction(
              label: t.deshacer,
              onPressed: deshacerUltimo,
            ),
          ));
      } on FalloApi catch (f) {
        if (!context.mounted) return;
        mostrarMensaje(context, mensajeDeFallo(t, f));
        // Se ofrece la lista de quienes sí pueden cubrir el hueco, con el motivo de cada uno.
        if (await showDialog<bool>(
                context: context,
                builder: (_) => DialogoCandidatos(
                    necesidadId: n.id, asignar: (profesionalId) => repo.asignar(n.id, profesionalId))) ==
            true) {
          refrescar();
        }
      }
    }

    void irADia(DateTime d) => setState(() {
          _ancla = d;
          _vista = VistaCalendario.dia;
        });

    final estrecho = ancho < _estrecho;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: arrastrar
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: Text(AppLocalizations.of(context).anadirTurno),
              onPressed: () async {
                if (await showDialog<bool>(context: context, builder: (_) => DialogoNuevoTurno(fechaInicial: _ancla, centroId: _centroId, servicioId: _servicioId)) == true) {
                  ref.invalidate(turnosProvider(filtro));
                }
              },
            )
          : null,
      body: Column(children: [
      _Cabecera(
        titulo: _titulo(vista, rango),
        vista: vista,
        alCambiarVista: (v) => setState(() => _vista = v),
        alMover: (s) => _mover(s, vista),
        alHoy: () => setState(() => _ancla = soloFecha(DateTime.now())),
        ancho: ancho,
      ),
      if (!widget.propia)
        _Filtros(
          centroId: _centroId,
          servicioId: _servicioId,
          soloSinCubrir: _soloSinCubrir,
          estrecho: estrecho,
          alCambiar: (c, s, v) => setState(() {
            _centroId = c;
            _servicioId = s;
            _soloSinCubrir = v;
          }),
        ),
      if (arrastrar && (_cambios.isNotEmpty || ancho >= 1000))
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Wrap(spacing: 8, children: [
              if (_cambios.isNotEmpty)
                ActionChip(
                  avatar: const Icon(Icons.undo, size: 18),
                  label: Text('${AppLocalizations.of(context).deshacer} (${_cambios.length})'),
                  onPressed: deshacerUltimo,
                ),
              if (ancho >= 1000) FilterChip(
              avatar: const Icon(Icons.drag_indicator, size: 18),
              label: Text(AppLocalizations.of(context).panelProfesionales),
              selected: _panelProfesionales,
              onSelected: (v) => setState(() => _panelProfesionales = v),
            ),
            ]),
          ),
        ),
      Expanded(
        child: Row(children: [
          Expanded(
            // En móvil, deslizar hacia los lados avanza o retrocede el periodo.
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: estrecho
                  ? (d) {
                      final v = d.primaryVelocity ?? 0;
                      if (v.abs() > 400) _mover(v < 0 ? 1 : -1, vista);
                    }
                  : null,
              child: EstadoAsincrono(
                valor: turnos,
                alReintentar: () => ref.invalidate(turnosProvider(filtro)),
                constructor: (lista) {
                  final cuerpo = switch (vista) {
                    VistaCalendario.mes => _VistaMes(ancla: _ancla, rango: rango, turnos: lista, ofrecidas: ofrecidas, alPulsarDia: irADia),
                    VistaCalendario.semana when !estrecho =>
                      _VistaSemana(lunes: rango.$1, turnos: lista, ofrecidas: ofrecidas, alPulsarTurno: abrirTurno, alPulsarDia: irADia, alSoltar: arrastrar ? soltar : null),
                    // Semana en móvil: tira de días con semáforo y los turnos del día elegido.
                    VistaCalendario.semana => _VistaSemanaMovil(
                        lunes: rango.$1,
                        seleccionado: _ancla,
                        turnos: lista,
                        ofrecidas: ofrecidas,
                        alElegirDia: (d) => setState(() => _ancla = d),
                        alPulsarTurno: abrirTurno,
                        alSoltar: arrastrar ? soltar : null),
                    VistaCalendario.dia => _VistaAgenda(desde: rango.$1, hasta: rango.$2, turnos: lista, ofrecidas: ofrecidas, alPulsarTurno: abrirTurno, mostrarDiasVacios: true, alSoltar: arrastrar ? soltar : null),
                    _ => _VistaAgenda(
                        desde: rango.$1, hasta: rango.$2, turnos: lista, ofrecidas: ofrecidas, alPulsarTurno: abrirTurno, mostrarDiasVacios: false, alSoltar: arrastrar ? soltar : null),
                  };
                  if (widget.propia || lista.isEmpty) return cuerpo;
                  return Column(children: [
                    _Resumen(
                      turnos: lista,
                      soloSinCubrir: _soloSinCubrir,
                      alAlternarSinCubrir: () => setState(() => _soloSinCubrir = !_soloSinCubrir),
                    ),
                    Expanded(child: cuerpo),
                  ]);
                },
              ),
            ),
          ),
          if (arrastrar && ancho >= 1000 && _panelProfesionales) const _PanelProfesionales(),
        ]),
      ),
    ]),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.titulo, required this.vista, required this.alCambiarVista, required this.alMover, required this.alHoy, required this.ancho});

  final String titulo;
  final VistaCalendario vista;
  final ValueChanged<VistaCalendario> alCambiarVista;
  final ValueChanged<int> alMover;
  final VoidCallback alHoy;
  final double ancho;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final etiquetas = {
      VistaCalendario.dia: t.vistaDia,
      VistaCalendario.semana: t.vistaSemana,
      VistaCalendario.mes: t.vistaMes,
      VistaCalendario.agenda: t.vistaAgenda,
    };
    final navegacion = Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton.outlined(tooltip: t.anterior, icon: const Icon(Icons.chevron_left), onPressed: () => alMover(-1)),
      const SizedBox(width: 6),
      IconButton.outlined(tooltip: t.siguiente, icon: const Icon(Icons.chevron_right), onPressed: () => alMover(1)),
      const SizedBox(width: 12),
      OutlinedButton(onPressed: alHoy, child: Text(t.hoy)),
    ]);
    final tituloW = Text(titulo,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3), overflow: TextOverflow.ellipsis);
    final selector = SegmentedButton<VistaCalendario>(
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(visualDensity: VisualDensity.compact),
      segments: [for (final e in etiquetas.entries) ButtonSegment(value: e.key, label: Text(e.value))],
      selected: {vista},
      onSelectionChanged: (v) => alCambiarVista(v.first),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(ancho < 600 ? 16 : 20, ancho < 600 ? 12 : 20, ancho < 600 ? 16 : 20, 8),
      child: ancho < 600
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(titulo, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                  ),
                ),
                IconButton.filledTonal(tooltip: t.hoy, visualDensity: VisualDensity.compact, icon: const Icon(Icons.today_outlined), onPressed: alHoy),
                const SizedBox(width: 6),
                IconButton.filledTonal(tooltip: t.anterior, visualDensity: VisualDensity.compact, icon: const Icon(Icons.chevron_left), onPressed: () => alMover(-1)),
                const SizedBox(width: 4),
                IconButton.filledTonal(tooltip: t.siguiente, visualDensity: VisualDensity.compact, icon: const Icon(Icons.chevron_right), onPressed: () => alMover(1)),
              ]),
              const SizedBox(height: 10),
              selector,
            ])
          : Row(children: [
              Expanded(child: tituloW),
              navegacion,
              const SizedBox(width: 20),
              selector,
            ]),
    );
  }
}

class _Filtros extends ConsumerWidget {
  const _Filtros({required this.centroId, required this.servicioId, required this.soloSinCubrir, required this.alCambiar, this.estrecho = false});

  final String? centroId;
  final String? servicioId;
  final bool soloSinCubrir;
  final bool estrecho;
  final void Function(String? centro, String? servicio, bool soloSinCubrir) alCambiar;

  /// Hoja inferior para elegir una opción con el dedo; devuelve `(id,)` (id nulo = «todos») o null si se cierra sin elegir.
  Future<(String?,)?> _elegir(BuildContext context, String titulo, String? actual, List<(String?, String)> opciones) {
    return showModalBottomSheet<(String?,)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(titulo, style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final o in opciones)
                  ListTile(
                    title: Text(o.$2),
                    trailing: o.$1 == actual ? Icon(Icons.check_circle, color: Theme.of(ctx).colorScheme.primary) : null,
                    onTap: () => Navigator.pop(ctx, (o.$1,)),
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final centros = ref.watch(centrosProvider).value ?? const <CentroDto>[];
    final servicios = (ref.watch(serviciosActivosProvider).value ?? const <ServicioDto>[]).where((s) => centroId == null || s.centroId == centroId).toList();

    if (estrecho) {
      // Móvil: una sola fila deslizable de chips; cada selector abre una hoja inferior.
      final centro = centros.where((c) => c.id == centroId).firstOrNull;
      final servicio = servicios.where((s) => s.id == servicioId).firstOrNull;
      Widget selector(IconData icono, String etiqueta, String? valor, VoidCallback alPulsar) => ActionChip(
            avatar: Icon(icono, size: 18),
            label: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(valor == null ? etiqueta : '$etiqueta: $valor'),
              const Icon(Icons.arrow_drop_down, size: 20),
            ]),
            backgroundColor: valor == null ? null : Theme.of(context).colorScheme.primaryContainer,
            onPressed: alPulsar,
          );
      return SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          children: [
            selector(Icons.local_hospital_outlined, t.filtroCentro, centro?.nombre, () async {
              final r = await _elegir(context, t.filtroCentro, centroId, [(null, t.todos), for (final c in centros) (c.id, c.nombre)]);
              if (r != null) alCambiar(r.$1, null, soloSinCubrir);
            }),
            const SizedBox(width: 8),
            selector(Icons.layers_outlined, t.filtroServicio, servicio?.nombre, () async {
              final r = await _elegir(context, t.filtroServicio, servicioId, [(null, t.todos), for (final s in servicios) (s.id, s.nombre)]);
              if (r != null) alCambiar(centroId, r.$1, soloSinCubrir);
            }),
            const SizedBox(width: 8),
            FilterChip(label: Text(t.soloSinCubrir), selected: soloSinCubrir, onSelected: (v) => alCambiar(centroId, servicioId, v)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(
          width: 190,
          child: DropdownButtonFormField<String?>(
            key: ValueKey('centro-$centroId'),
            initialValue: centros.any((c) => c.id == centroId) ? centroId : null,
            isExpanded: true,
            decoration: InputDecoration(labelText: t.filtroCentro, isDense: true),
            items: [
              DropdownMenuItem(value: null, child: Text(t.todos)),
              for (final c in centros) DropdownMenuItem(value: c.id, child: Text(c.nombre, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => alCambiar(v, null, soloSinCubrir),
          ),
        ),
        SizedBox(
          width: 190,
          child: DropdownButtonFormField<String?>(
            key: ValueKey('servicio-$servicioId-$centroId'),
            initialValue: servicios.any((s) => s.id == servicioId) ? servicioId : null,
            isExpanded: true,
            decoration: InputDecoration(labelText: t.filtroServicio, isDense: true),
            items: [
              DropdownMenuItem(value: null, child: Text(t.todos)),
              for (final s in servicios) DropdownMenuItem(value: s.id, child: Text(s.nombre, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => alCambiar(centroId, v, soloSinCubrir),
          ),
        ),
        FilterChip(label: Text(t.soloSinCubrir), selected: soloSinCubrir, onSelected: (v) => alCambiar(centroId, servicioId, v)),
      ]),
    );
  }
}

String _nombreDia(DateTime d) => toBeginningOfSentenceCase(DateFormat('EEEE d MMMM', 'es_ES').format(d));

/// Lista vertical agrupada por día (agenda, día y semana en móvil).
class _VistaAgenda extends StatelessWidget {
  const _VistaAgenda({required this.desde, required this.hasta, required this.turnos, required this.ofrecidas, required this.alPulsarTurno, required this.mostrarDiasVacios, this.alSoltar});

  final DateTime desde;
  final DateTime hasta;
  final List<TurnoDto> turnos;
  final List<DiaOfrecido> ofrecidas;
  final ValueChanged<TurnoDto> alPulsarTurno;
  final bool mostrarDiasVacios;
  final Future<void> Function(TurnoDto, ArrastreProfesional)? alSoltar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final dias = <DateTime>[for (var d = desde; !d.isAfter(hasta); d = d.add(const Duration(days: 1))) d];
    final porDia = {for (final d in dias) d: turnos.where((x) => soloFecha(x.dia) == d).toList()};
    final visibles = dias.where((d) => mostrarDiasVacios || porDia[d]!.isNotEmpty || ofrecidas.any((o) => o.dia == d)).toList();

    if (visibles.isEmpty) return EstadoVacio(mensaje: t.sinTurnos, icono: Icons.event_busy_outlined);
    final cs = Theme.of(context).colorScheme;
    final hoy = soloFecha(DateTime.now());
    return ContenidoCentrado(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        itemCount: visibles.length,
        separatorBuilder: (_, _) => const SizedBox(height: 20),
        itemBuilder: (context, idx) {
          final d = visibles[idx];
          final esHoy = d == hoy;
          final vacio = porDia[d]!.isEmpty && !ofrecidas.any((o) => o.dia == d);
          if (MediaQuery.sizeOf(context).width < 600) {
            // Móvil: cabecera del día a todo el ancho y tarjetas ocupando la pantalla entera.
            final semaforo = colorDia(context, porDia[d]!);
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  _FichaFecha(dia: d, esHoy: esHoy),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_nombreDia(d), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: esHoy ? cs.primary : null))),
                  if (semaforo != null) _PildoraDia(turnos: porDia[d]!, color: semaforo),
                ]),
              ),
              for (final o in ofrecidas.where((o) => o.dia == d)) _TarjetaOfrecida(o),
              if (vacio)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Text(t.sinTurnos, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.outline)),
                ),
              for (final turno in porDia[d]!) TarjetaTurno(turno: turno, alPulsar: () => alPulsarTurno(turno), mostrarNombres: true, alSoltar: alSoltar == null ? null : (a) => alSoltar!(turno, a)),
            ]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 56,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: esHoy ? TemaApp.degradadoMarca : null,
                  color: esHoy ? null : cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(children: [
                  Text(DateFormat('EEE', 'es_ES').format(d).toUpperCase().replaceAll('.', ''),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          letterSpacing: 0.8, fontWeight: FontWeight.w700, color: esHoy ? Colors.white70 : cs.onSurfaceVariant)),
                  Text('${d.day}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: esHoy ? Colors.white : null)),
                ]),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 8),
                  child: Text(_nombreDia(d), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: esHoy ? cs.primary : cs.onSurfaceVariant)),
                ),
                for (final o in ofrecidas.where((o) => o.dia == d)) _TarjetaOfrecida(o),
                if (vacio) Text(t.sinTurnos, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.outline)),
                for (final turno in porDia[d]!) TarjetaTurno(turno: turno, alPulsar: () => alPulsarTurno(turno), mostrarNombres: true, alSoltar: alSoltar == null ? null : (a) => alSoltar!(turno, a)),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

/// Fecha en bloque (día de la semana + número), con el degradado de marca si es hoy.
class _FichaFecha extends StatelessWidget {
  const _FichaFecha({required this.dia, required this.esHoy});
  final DateTime dia;
  final bool esHoy;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 48,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(gradient: esHoy ? TemaApp.degradadoMarca : null, color: esHoy ? null : cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(14)),
      child: Column(children: [
        Text(DateFormat('EEE', 'es_ES').format(dia).toUpperCase().replaceAll('.', ''),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 0.6, fontWeight: FontWeight.w700, color: esHoy ? Colors.white70 : cs.onSurfaceVariant)),
        Text('${dia.day}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: esHoy ? Colors.white : null)),
      ]),
    );
  }
}

/// Píldora con el semáforo del día y el número de turnos.
class _PildoraDia extends StatelessWidget {
  const _PildoraDia({required this.turnos, required this.color});
  final List<TurnoDto> turnos;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text('${turnos.length}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: color)),
      ]),
    );
  }
}

/// Resumen del periodo: anillo de cobertura, plazas cubiertas y acceso rápido al filtro «solo sin cubrir».
class _Resumen extends StatelessWidget {
  const _Resumen({required this.turnos, required this.soloSinCubrir, required this.alAlternarSinCubrir});
  final List<TurnoDto> turnos;
  final bool soloSinCubrir;
  final VoidCallback alAlternarSinCubrir;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final total = turnos.fold<int>(0, (a, x) => a + x.plazasTotales);
    final cubiertas = turnos.fold<int>(0, (a, x) => a + (x.plazasCubiertas > x.plazasTotales ? x.plazasTotales : x.plazasCubiertas));
    final sinCubrir = turnos.where((x) => x.sinCubrir).length;
    final valor = total == 0 ? 1.0 : (cubiertas / total).clamp(0.0, 1.0);
    final color = turnos.any((x) => x.excedido) ? cs.error : (sinCubrir > 0 ? Colors.amber.shade700 : Colors.green.shade600);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        SizedBox(
          width: 44,
          height: 44,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(child: CircularProgressIndicator(value: valor, strokeWidth: 5, strokeCap: StrokeCap.round, color: color, backgroundColor: color.withValues(alpha: 0.18))),
            Text('${(valor * 100).round()}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Wrap(spacing: 10, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(t.plazasCubiertasDe(cubiertas, total), style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
            if (sinCubrir > 0)
              ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(Icons.error_outline, size: 18, color: soloSinCubrir ? cs.onPrimaryContainer : color),
                label: Text('$sinCubrir · ${t.soloSinCubrir}'),
                backgroundColor: soloSinCubrir ? cs.primaryContainer : color.withValues(alpha: 0.12),
                side: BorderSide.none,
                onPressed: alAlternarSinCubrir,
              ),
          ]),
        ),
      ]),
    );
  }
}

/// Semana en móvil: tira de siete días con semáforo de cobertura y, debajo, los turnos del día elegido.
class _VistaSemanaMovil extends StatelessWidget {
  const _VistaSemanaMovil({required this.lunes, required this.seleccionado, required this.turnos, required this.ofrecidas, required this.alElegirDia, required this.alPulsarTurno, this.alSoltar});

  final DateTime lunes;
  final DateTime seleccionado;
  final List<TurnoDto> turnos;
  final List<DiaOfrecido> ofrecidas;
  final ValueChanged<DateTime> alElegirDia;
  final ValueChanged<TurnoDto> alPulsarTurno;
  final Future<void> Function(TurnoDto, ArrastreProfesional)? alSoltar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final hoy = soloFecha(DateTime.now());
    final delDia = turnos.where((x) => soloFecha(x.dia) == seleccionado).toList();
    final ofrecidasDia = ofrecidas.where((o) => o.dia == seleccionado).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Row(children: [
          for (var i = 0; i < 7; i++)
            Builder(builder: (context) {
              final dia = lunes.add(Duration(days: i));
              final turnosDia = turnos.where((x) => soloFecha(x.dia) == dia).toList();
              final semaforo = colorDia(context, turnosDia);
              final elegido = dia == seleccionado;
              final esHoy = dia == hoy;
              final texto = elegido ? Colors.white : null;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: elegido,
                  label: '${DateFormat('d MMMM', 'es_ES').format(dia)}: ${t.resumenDia(turnosDia.length, turnosDia.where((x) => x.sinCubrir).length)}',
                  child: ExcludeSemantics(
                    child: InkWell(
                      onTap: () => alElegirDia(dia),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          gradient: elegido ? TemaApp.degradadoMarca : null,
                          color: elegido ? null : cs.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: esHoy && !elegido ? cs.primary : Colors.transparent, width: 1.5),
                        ),
                        child: Column(children: [
                          Text(DateFormat('EEE', 'es_ES').format(dia).toUpperCase().replaceAll('.', ''),
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700, color: elegido ? Colors.white70 : cs.onSurfaceVariant)),
                          const SizedBox(height: 2),
                          Text('${dia.day}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: texto)),
                          const SizedBox(height: 4),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: semaforo ?? Colors.transparent,
                              shape: BoxShape.circle,
                              border: elegido && semaforo != null ? Border.all(color: Colors.white, width: 1.5) : null,
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
              );
            }),
        ]),
      ),
      Expanded(
        child: ContenidoCentrado(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 2),
                child: Text(_nombreDia(seleccionado), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              for (final o in ofrecidasDia) _TarjetaOfrecida(o),
              if (delDia.isEmpty && ofrecidasDia.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(children: [
                    Icon(Icons.event_busy_outlined, size: 40, color: cs.outline),
                    const SizedBox(height: 8),
                    Text(t.sinTurnos, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.outline)),
                  ]),
                ),
              for (final turno in delDia) TarjetaTurno(turno: turno, alPulsar: () => alPulsarTurno(turno), mostrarNombres: true, alSoltar: alSoltar == null ? null : (a) => alSoltar!(turno, a)),
            ],
          ),
        ),
      ),
    ]);
  }
}

/// Cuadrícula semanal de 7 columnas (tablet y escritorio).
class _VistaSemana extends StatelessWidget {
  const _VistaSemana({required this.lunes, required this.turnos, required this.ofrecidas, required this.alPulsarTurno, required this.alPulsarDia, this.alSoltar});

  final DateTime lunes;
  final List<TurnoDto> turnos;
  final List<DiaOfrecido> ofrecidas;
  final ValueChanged<TurnoDto> alPulsarTurno;
  final ValueChanged<DateTime> alPulsarDia;
  final Future<void> Function(TurnoDto, ArrastreProfesional)? alSoltar;

  @override
  Widget build(BuildContext context) {
    final hoy = soloFecha(DateTime.now());
    final cs = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < 7; i++)
          Builder(builder: (context) {
            final dia = lunes.add(Duration(days: i));
            final esHoy = dia == hoy;
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(minHeight: 280),
                decoration: BoxDecoration(
                  color: esHoy ? cs.primary.withValues(alpha: 0.06) : cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: esHoy ? cs.primary.withValues(alpha: 0.4) : Colors.transparent),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  InkWell(
                    onTap: () => alPulsarDia(dia),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(children: [
                        Text(DateFormat('EEE', 'es_ES').format(dia).toUpperCase().replaceAll('.', ''),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 0.8, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(gradient: esHoy ? TemaApp.degradadoMarca : null, shape: BoxShape.circle),
                          child: Text('${dia.day}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: esHoy ? Colors.white : null)),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final o in ofrecidas.where((o) => o.dia == dia)) _TarjetaOfrecida(o, compacta: true),
                  for (final turno in turnos.where((x) => soloFecha(x.dia) == dia))
                    TarjetaTurno(turno: turno, alPulsar: () => alPulsarTurno(turno), compacta: true, alSoltar: alSoltar == null ? null : (a) => alSoltar!(turno, a)),
                ]),
              ),
            );
          }),
      ]),
    );
  }
}

/// Vista mensual: una celda por día con el número de turnos y las plazas sin cubrir.
class _VistaMes extends StatelessWidget {
  const _VistaMes({required this.ancla, required this.rango, required this.turnos, required this.ofrecidas, required this.alPulsarDia});

  final DateTime ancla;
  final (DateTime, DateTime) rango;
  final List<TurnoDto> turnos;
  final List<DiaOfrecido> ofrecidas;
  final ValueChanged<DateTime> alPulsarDia;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final esquema = Theme.of(context).colorScheme;
    final hoy = soloFecha(DateTime.now());
    final semanas = (rango.$2.difference(rango.$1).inDays + 1) ~/ 7;
    final estrecho = MediaQuery.sizeOf(context).width < 600;
    final iniciales = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(children: [
        Row(children: [
          for (final i in iniciales)
            Expanded(
                child: Center(
                    child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(i, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: esquema.onSurfaceVariant))))),
        ]),
        for (var s = 0; s < semanas; s++)
          Row(children: [
            for (var i = 0; i < 7; i++)
              Builder(builder: (context) {
                final dia = rango.$1.add(Duration(days: s * 7 + i));
                final delDia = turnos.where((x) => soloFecha(x.dia) == dia).toList();
                final sinCubrir = delDia.where((x) => x.sinCubrir).length;
                final ofrecidasDia = ofrecidas.where((o) => o.dia == dia).length;
                final delMes = dia.month == ancla.month;
                final semaforo = colorDia(context, delDia);
                return Expanded(
                  child: Semantics(
                    label: '${DateFormat('d MMMM', 'es_ES').format(dia)}: ${t.resumenDia(delDia.length, sinCubrir)}',
                    button: true,
                    child: InkWell(
                      onTap: () => alPulsarDia(dia),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: estrecho ? 62 : 84,
                        margin: EdgeInsets.all(estrecho ? 2 : 3),
                        padding: EdgeInsets.all(estrecho ? 6 : 8),
                        decoration: BoxDecoration(
                          // Mapa de calor: el fondo del día refleja el peor estado de cobertura de sus turnos.
                          color: dia == hoy
                              ? esquema.primary.withValues(alpha: 0.12)
                              : (delMes ? (semaforo?.withValues(alpha: 0.13) ?? esquema.surfaceContainerLow) : Colors.transparent),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: dia == hoy
                                  ? esquema.primary
                                  : (sinCubrir > 0 ? esquema.error.withValues(alpha: 0.6) : Colors.transparent),
                              width: dia == hoy ? 2 : 1),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${dia.day}',
                              style: TextStyle(fontWeight: FontWeight.w700, color: dia == hoy ? esquema.primary : (delMes ? null : esquema.outline))),
                          const Spacer(),
                          if (estrecho)
                            // Móvil: celda estrecha; el semáforo es un punto y el contenido se reduce si no cabe.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                if (delDia.isNotEmpty) Container(width: 9, height: 9, decoration: BoxDecoration(color: semaforo, shape: BoxShape.circle)),
                                if (ofrecidasDia > 0) Padding(padding: const EdgeInsets.only(left: 3), child: Icon(Icons.event_available_outlined, size: 14, color: esquema.tertiary)),
                                if (sinCubrir > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 4),
                                    child: Text('!$sinCubrir', style: TextStyle(color: esquema.error, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ),
                              ]),
                            )
                          else
                          Row(children: [
                            if (delDia.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(color: esquema.primary.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                                child: Text('${delDia.length}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: esquema.primary)),
                              ),
                            if (ofrecidasDia > 0)
                              Padding(
                                padding: const EdgeInsets.only(left: 3),
                                child: Tooltip(message: t.dispDisponible, child: Icon(Icons.event_available_outlined, size: 14, color: esquema.tertiary)),
                              ),
                            const Spacer(),
                            if (sinCubrir > 0)
                              Text('!$sinCubrir', style: TextStyle(color: esquema.error, fontSize: 11, fontWeight: FontWeight.bold)),
                          ]),
                        ]),
                      ),
                    ),
                  ),
                );
              }),
          ]),
      ]),
    );
  }
}

// ── Disponibilidad aprobada (solo «Mi planificación») ──

/// Un día en el que el profesional ofreció disponibilidad y la coordinación la aprobó. No es un turno asignado.
class DiaOfrecido {
  const DiaOfrecido(this.dia, this.centro, this.turno);
  final DateTime dia;
  final String? centro;
  final String? turno;
}

/// Expande las declaraciones APROBADAS de tipo «Disponible» a los días concretos del rango (según su máscara de días semanales).
List<DiaOfrecido> ofrecidasEnRango(List<DisponibilidadDto> declaraciones, DateTime desde, DateTime hasta) {
  final salida = <DiaOfrecido>[];
  for (final d in declaraciones) {
    if (d.estado != EstadoDisponibilidad.aprobada || d.tipo != TipoDisponibilidad.disponible) continue;
    final inicio = soloFecha(DateTime.parse(d.desde));
    final fin = soloFecha(DateTime.parse(d.hasta));
    for (var dia = inicio.isBefore(desde) ? desde : inicio; !dia.isAfter(fin) && !dia.isAfter(hasta); dia = dia.add(const Duration(days: 1))) {
      if (d.dias & (1 << (dia.weekday - 1)) != 0) salida.add(DiaOfrecido(dia, d.centro, d.tipoTurno));
    }
  }
  // Un mismo turno ofrecido en varios servicios del hospital se declara una vez por servicio: se muestra una sola vez.
  final vistos = <String>{};
  salida.removeWhere((o) => !vistos.add('${o.dia}|${o.centro}|${o.turno}'));
  salida.sort((a, b) => a.dia.compareTo(b.dia));
  return salida;
}

class _TarjetaOfrecida extends StatelessWidget {
  const _TarjetaOfrecida(this.o, {this.compacta = false});
  final DiaOfrecido o;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final detalle = [if (o.centro != null) o.centro!, o.turno ?? t.cualquierTurno].join(' · ');
    return Container(
      margin: compacta ? const EdgeInsets.only(top: 6) : const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.symmetric(horizontal: compacta ? 8 : 14, vertical: compacta ? 8 : 12),
      decoration: BoxDecoration(
        color: cs.tertiary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.tertiary.withValues(alpha: 0.35)),
      ),
      child: Row(children: [
        Icon(Icons.event_available_outlined, size: compacta ? 14 : 18, color: cs.tertiary),
        SizedBox(width: compacta ? 4 : 10),
        Expanded(
          child: compacta
              ? Text(detalle, style: Theme.of(context).textTheme.labelSmall, maxLines: 3, overflow: TextOverflow.ellipsis)
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.dispDisponible, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: cs.tertiary, fontWeight: FontWeight.w700)),
                  Text(detalle, style: Theme.of(context).textTheme.bodySmall),
                ]),
        ),
      ]),
    );
  }
}

/// Lista de profesionales para arrastrar sobre los turnos del calendario (escritorio y tablet).
class _PanelProfesionales extends ConsumerStatefulWidget {
  const _PanelProfesionales();

  @override
  ConsumerState<_PanelProfesionales> createState() => _EstadoPanelProfesionales();
}

class _EstadoPanelProfesionales extends ConsumerState<_PanelProfesionales> {
  String _texto = '';
  final _seleccion = <String, String>{}; // id → nombre de los profesionales marcados

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final lista = ref.watch(profesionalesProvider(FiltroProfesionales(texto: _texto)));
    return Container(
      width: 210,
      margin: const EdgeInsets.fromLTRB(0, 0, 16, 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.panelProfesionales, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(t.arrastraAyuda, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(isDense: true, prefixIcon: const Icon(Icons.search), hintText: t.buscar),
          onChanged: (v) => setState(() => _texto = v),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: EstadoAsincrono(
            valor: lista,
            alReintentar: () => ref.invalidate(profesionalesProvider(FiltroProfesionales(texto: _texto))),
            constructor: (ps) => ListView(children: [
              for (final p in ps)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(children: [
                    Checkbox(
                      visualDensity: VisualDensity.compact,
                      value: _seleccion.containsKey(p.id),
                      onChanged: (v) => setState(() => v == true ? _seleccion[p.id] = p.nombreCompleto : _seleccion.remove(p.id)),
                    ),
                    Expanded(
                      child: FichaProfesional(
                        datos: ArrastreProfesional(
                          profesionalId: p.id,
                          nombre: _seleccion.containsKey(p.id) && _seleccion.length > 1 ? '${p.nombreCompleto} +${_seleccion.length - 1}' : p.nombreCompleto,
                          grupo: _seleccion.containsKey(p.id)
                              ? [for (final e in _seleccion.entries.where((e) => e.key != p.id)) ArrastreProfesional(profesionalId: e.key, nombre: e.value)]
                              : const [],
                        ),
                      ),
                    ),
                  ]),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}
