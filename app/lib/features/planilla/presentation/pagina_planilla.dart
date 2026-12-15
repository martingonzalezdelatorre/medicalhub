import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/auth/modelos.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../catalogos/data/catalogos_repositorio.dart';
import '../../estructura/data/estructura_repositorio.dart';
import '../../planificacion/data/planificacion_repositorio.dart';
import '../../planificacion/presentation/hoja_turno.dart';
import '../../planificacion/presentation/pagina_planificacion.dart' show lunesDe;
import '../../planificacion/presentation/tarjeta_turno.dart' show colorCobertura;
import '../data/planilla_repositorio.dart';
import 'dialogos_planilla.dart';

/// Planilla semanal de un servicio: días en filas, franjas (tipos de turno) en columnas y, en cada casilla,
/// especialidad, quirófano o consulta y equipo. En modo «semana tipo» se edita lo que se repite cada semana.
class PaginaPlanilla extends ConsumerStatefulWidget {
  const PaginaPlanilla({super.key});

  @override
  ConsumerState<PaginaPlanilla> createState() => _EstadoPaginaPlanilla();
}

class _EstadoPaginaPlanilla extends ConsumerState<PaginaPlanilla> {
  String? _servicioId;
  late DateTime _lunes = lunesDe(DateTime.now());
  bool _semanaTipo = false;
  bool _generando = false;

  static const _anchoDia = 110.0;
  static const _anchoFranja = 230.0;

  DateTime _dia(int i) => DateTime(_lunes.year, _lunes.month, _lunes.day + i);

  void _moverSemana(int semanas) => setState(() => _lunes = DateTime(_lunes.year, _lunes.month, _lunes.day + 7 * semanas));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final perfil = ref.watch(authProvider).perfil!;
    final gestiona = perfil.tieneRol(Rol.administradorSociedad) || perfil.tieneRol(Rol.coordinadorMedico);
    return EstadoAsincrono(
      valor: ref.watch(serviciosActivosProvider),
      alReintentar: () => ref.invalidate(serviciosActivosProvider),
      constructor: (servicios) {
        if (servicios.isEmpty) return EstadoVacio(mensaje: t.planillaSinServicios);
        final servicio = servicios.firstWhere((s) => s.id == _servicioId, orElse: () => servicios.first);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _barra(t, servicios, servicio, gestiona),
          Expanded(child: _contenido(t, servicio, gestiona)),
        ]);
      },
    );
  }

  Widget _barra(AppLocalizations t, List<ServicioDto> servicios, ServicioDto servicio, bool gestiona) {
    final formato = DateFormat('d MMM', 'es');
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        SizedBox(
          width: 300,
          child: DropdownButtonFormField<String>(
            key: ValueKey(servicio.id),
            initialValue: servicio.id,
            isExpanded: true,
            decoration: InputDecoration(labelText: t.filtroServicio, isDense: true),
            items: [
              for (final s in servicios)
                DropdownMenuItem(value: s.id, child: Text('${s.nombre} · ${s.centroNombre}', overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _servicioId = v),
          ),
        ),
        if (gestiona)
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(t.planillaSemana)),
              ButtonSegment(value: true, label: Text(t.planillaSemanaTipo)),
            ],
            selected: {_semanaTipo},
            onSelectionChanged: (v) => setState(() => _semanaTipo = v.first),
          ),
        if (!_semanaTipo)
          Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(tooltip: t.planillaSemanaAnterior, icon: const Icon(Icons.chevron_left), onPressed: () => _moverSemana(-1)),
            Text('${formato.format(_lunes)} – ${formato.format(_dia(6))}', style: Theme.of(context).textTheme.titleSmall),
            IconButton(tooltip: t.planillaSemanaSiguiente, icon: const Icon(Icons.chevron_right), onPressed: () => _moverSemana(1)),
          ]),
        if (gestiona)
          OutlinedButton.icon(
            icon: const Icon(Icons.meeting_room_outlined),
            label: Text(t.planillaPuestos),
            onPressed: () => showDialog<void>(context: context, builder: (_) => DialogoPuestos(servicioId: servicio.id)),
          ),
        if (gestiona && !_semanaTipo)
          FilledButton.icon(
            icon: const Icon(Icons.auto_awesome_motion_outlined),
            label: Text(t.planillaGenerar),
            onPressed: _generando ? null : () => _generar(servicio.id),
          ),
      ]),
    );
  }

  Future<void> _generar(String servicioId) async {
    final t = AppLocalizations.of(context);
    setState(() => _generando = true);
    try {
      final r = await ref.read(planillaRepositorioProvider).generar(servicioId, _lunes);
      ref.invalidate(turnosProvider);
      if (mounted) mostrarMensaje(context, t.planillaGenerado(r.creados, r.omitidos));
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  Widget _contenido(AppLocalizations t, ServicioDto servicio, bool gestiona) {
    final franjas = servicio.tiposTurno.where((x) => x.activo).toList();
    if (franjas.isEmpty) return EstadoVacio(mensaje: t.planillaSinFranjas);

    if (_semanaTipo && gestiona) {
      final especialidades = {
        for (final e in ref.watch(catalogoCompletoEspecialidades).value ?? const <CatalogoDto>[]) e.id: e.nombre,
      };
      final puestos = {for (final p in ref.watch(puestosProvider(servicio.id)).value ?? const <PuestoDto>[]) p.id: p.nombre};
      return EstadoAsincrono(
        valor: ref.watch(semanaTipoProvider(servicio.id)),
        alReintentar: () => ref.invalidate(semanaTipoProvider(servicio.id)),
        constructor: (lineas) => _rejilla(
          franjas,
          aviso: t.planillaAyudaSemanaTipo,
          dia: (i) => DateFormat('EEEE', 'es').format(DateTime(2024, 1, 1 + i)), // 1-ene-2024 fue lunes
          casilla: (i, franja) => [
            for (final l in lineas.where((l) => l.diaSemana == i + 1 && l.tipoTurnoId == franja.id))
              _Casilla(
                titulo: especialidades[l.especialidadId] ?? t.planillaSinEspecialidad,
                detalle: puestos[l.puestoId] ?? t.planillaSinSala,
                urgencia: franja.esUrgencia,
                alQuitar: () => _guardarSemanaTipo(servicio.id, [...lineas]..remove(l)),
              ),
          ],
          alAnadir: (i, franja) => showDialog<bool>(
            context: context,
            builder: (_) => DialogoCasilla(
              titulo: t.planillaAnadir,
              servicioId: servicio.id,
              alGuardar: (especialidadId, puestoId) async {
                await ref.read(planillaRepositorioProvider).guardarSemanaTipo(servicio.id,
                    [...lineas, LineaPlanillaDto(diaSemana: i + 1, tipoTurnoId: franja.id, especialidadId: especialidadId, puestoId: puestoId)]);
                ref.invalidate(semanaTipoProvider(servicio.id));
              },
            ),
          ),
        ),
      );
    }

    final filtro = FiltroCalendario(desde: _lunes, hasta: _dia(6), servicioId: servicio.id);
    return EstadoAsincrono(
      valor: ref.watch(turnosProvider(filtro)),
      alReintentar: () => ref.invalidate(turnosProvider(filtro)),
      constructor: (turnos) => _rejilla(
        franjas,
        dia: (i) => DateFormat('EEEE d', 'es').format(_dia(i)),
        casilla: (i, franja) => [
          for (final turno in turnos.where((x) => x.dia == _dia(i) && x.tipoTurnoId == franja.id))
            _Casilla(
              titulo: turno.especialidad ?? turno.tipoTurno,
              detalle: '${turno.puesto ?? t.planillaSinSala} · ${turno.asignados}/${turno.plazasTotales}',
              equipo: [for (final n in turno.necesidades) ...n.asignaciones.map((a) => a.profesional)],
              color: colorCobertura(context, turno),
              urgencia: turno.esUrgencia,
              alPulsar: () => showDialog<void>(
                  context: context, builder: (_) => HojaTurno(turnoId: turno.id, filtro: filtro, puedeGestionar: gestiona)),
            ),
        ],
        alAnadir: !gestiona
            ? null
            : (i, franja) => showDialog<bool>(
                  context: context,
                  builder: (_) => DialogoCasilla(
                    titulo: t.planillaAnadir,
                    servicioId: servicio.id,
                    alGuardar: (especialidadId, puestoId) async {
                      await ref.read(planificacionRepositorioProvider).crearTurno(
                          servicioId: servicio.id, fecha: _dia(i), tipoTurnoId: franja.id, puestoId: puestoId, especialidadId: especialidadId);
                      ref.invalidate(turnosProvider(filtro));
                    },
                  ),
                ),
      ),
    );
  }

  Future<void> _guardarSemanaTipo(String servicioId, List<LineaPlanillaDto> lineas) async {
    final t = AppLocalizations.of(context);
    try {
      await ref.read(planillaRepositorioProvider).guardarSemanaTipo(servicioId, lineas);
      ref.invalidate(semanaTipoProvider(servicioId));
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
    }
  }

  Widget _rejilla(
    List<TipoTurnoDto> franjas, {
    required String Function(int dia) dia,
    required List<Widget> Function(int dia, TipoTurnoDto franja) casilla,
    required void Function(int dia, TipoTurnoDto franja)? alAnadir,
    String? aviso,
  }) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final borde = tema.colorScheme.outlineVariant;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (aviso != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(aviso, style: tema.textTheme.bodySmall)),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            border: TableBorder.all(color: borde, borderRadius: BorderRadius.circular(8)),
            columnWidths: const {0: FixedColumnWidth(_anchoDia)},
            defaultColumnWidth: const FixedColumnWidth(_anchoFranja),
            children: [
              TableRow(decoration: BoxDecoration(color: tema.colorScheme.surfaceContainerHigh), children: [
                const SizedBox.shrink(),
                for (final f in franjas)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text('${f.nombre}\n${f.franja}', style: tema.textTheme.titleSmall),
                  ),
              ]),
              for (var i = 0; i < 7; i++)
                TableRow(children: [
                  Padding(padding: const EdgeInsets.all(8), child: Text(toBeginningOfSentenceCase(dia(i)), style: tema.textTheme.titleSmall)),
                  for (final f in franjas)
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        ...casilla(i, f),
                        if (alAnadir != null)
                          IconButton(
                            key: ValueKey('anadir-$i-${f.id}'),
                            tooltip: t.planillaAnadir,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add),
                            onPressed: () => alAnadir(i, f),
                          ),
                      ]),
                    ),
                ]),
            ],
          ),
        ),
      ]),
    );
  }
}

/// Catálogo de especialidades incluidas las inactivas: una semana tipo antigua puede referirse a ellas.
final catalogoCompletoEspecialidades = catalogoCompletoProvider(TipoCatalogo.especialidades);

class _Casilla extends StatelessWidget {
  const _Casilla({
    required this.titulo,
    required this.detalle,
    this.equipo,
    this.color,
    this.urgencia = false,
    this.alPulsar,
    this.alQuitar,
  });

  final String titulo;
  final String detalle;
  final List<String>? equipo;
  final Color? color;
  final bool urgencia;
  final VoidCallback? alPulsar;
  final VoidCallback? alQuitar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final marca = urgencia ? tema.colorScheme.error : (color ?? tema.colorScheme.primary);
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(marca.withValues(alpha: 0.07), tema.colorScheme.surface),
      child: InkWell(
        onTap: alPulsar,
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: marca, width: 4))),
          padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (urgencia)
                  Text(t.planillaUrgencia.toUpperCase(),
                      style: tema.textTheme.labelSmall?.copyWith(color: tema.colorScheme.error, fontWeight: FontWeight.w800)),
                Text(titulo, style: tema.textTheme.titleSmall),
                Text(detalle, style: tema.textTheme.bodySmall),
                for (final nombre in equipo ?? const <String>[]) Text(nombre, style: tema.textTheme.bodySmall),
              ]),
            ),
            if (alQuitar != null)
              IconButton(tooltip: t.quitar, visualDensity: VisualDensity.compact, icon: const Icon(Icons.close, size: 16), onPressed: alQuitar),
          ]),
        ),
      ),
    );
  }
}
