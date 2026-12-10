import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../planificacion/presentation/tarjeta_turno.dart' show inicialesDe;
import '../data/turnos_extra_repositorio.dart';

String _euros(double v) => NumberFormat.currency(locale: 'es_ES', symbol: '€').format(v);
String _horas(double h) => '${h.toStringAsFixed(h == h.roundToDouble() ? 0 : 1)} h';

/// Color, icono y etiqueta de cada estado de un turno extra.
(Color, IconData, String) _estilo(BuildContext context, String estado) {
  final cs = Theme.of(context).colorScheme;
  return switch (estado) {
    'Aprobado' => (Colors.green.shade600, Icons.check_circle_outline, 'Aprobado'),
    'Rechazado' => (cs.error, Icons.block, 'Rechazado'),
    _ => (Colors.amber.shade700, Icons.hourglass_top_rounded, 'Pendiente'),
  };
}

/// Turnos extra: aprobación de los pendientes (administración, RR. HH. y responsables de hospital, estos solo en sus centros)
/// y listado de los solicitados con su estado.
class PaginaTurnosExtra extends ConsumerStatefulWidget {
  const PaginaTurnosExtra({super.key});

  @override
  ConsumerState<PaginaTurnosExtra> createState() => _EstadoPaginaTurnosExtra();
}

class _EstadoPaginaTurnosExtra extends ConsumerState<PaginaTurnosExtra> {
  bool _solicitados = false;
  String _filtro = 'Todos';
  late DateTimeRange _rango = _ultimosTreintaDias();

  static DateTimeRange _ultimosTreintaDias() {
    final hoy = DateTime.now();
    final d = DateTime(hoy.year, hoy.month, hoy.day);
    return DateTimeRange(start: d.subtract(const Duration(days: 29)), end: d);
  }

  Future<void> _elegirRango() async {
    final r = await showDateRangePicker(
      context: context,
      initialDateRange: _rango,
      firstDate: DateTime.now().subtract(const Duration(days: 730)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (r != null) setState(() => _rango = r);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final pendientes = ref.watch(turnosExtraPendientesProvider);
    final n = pendientes.value?.length ?? 0;
    return ContenidoCentrado(
      anchoMaximo: 900,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
        Text('Turnos extra', style: tema.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3)),
        const SizedBox(height: 4),
        Text('El profesional registra un turno extra y lo aprueba la administración, RR. HH. o el responsable del hospital.', style: tema.textTheme.bodySmall),
        const SizedBox(height: 14),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: false, icon: const Icon(Icons.fact_check_outlined), label: Text(n > 0 ? 'Por aprobar · $n' : 'Por aprobar')),
            const ButtonSegment(value: true, icon: Icon(Icons.list_alt_outlined), label: Text('Solicitados')),
          ],
          selected: {_solicitados},
          onSelectionChanged: (v) => setState(() => _solicitados = v.first),
        ),
        const SizedBox(height: 16),
        if (!_solicitados)
          EstadoAsincrono(
            valor: pendientes,
            alReintentar: () => ref.invalidate(turnosExtraPendientesProvider),
            constructor: (lista) => lista.isEmpty
                ? const EstadoVacio(mensaje: 'No hay turnos extra pendientes de aprobar.', icono: Icons.fact_check_outlined)
                : Column(children: [for (final t in lista) _TarjetaExtra(turno: t, conAcciones: true)]),
          )
        else
          _Solicitados(rango: _rango, alElegirRango: _elegirRango, filtro: _filtro, alFiltrar: (f) => setState(() => _filtro = f)),
      ]),
    );
  }
}

/// Listado de los turnos extra solicitados en un periodo, con resumen por estado que sirve de filtro.
class _Solicitados extends ConsumerWidget {
  const _Solicitados({required this.rango, required this.alElegirRango, required this.filtro, required this.alFiltrar});

  final DateTimeRange rango;
  final VoidCallback alElegirRango;
  final String filtro;
  final ValueChanged<String> alFiltrar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fecha = DateFormat('dd/MM/yyyy');
    final datos = ref.watch(turnosExtraSolicitadosProvider((rango.start, rango.end)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: alElegirRango,
          icon: const Icon(Icons.date_range_outlined),
          label: Text('${fecha.format(rango.start)} – ${fecha.format(rango.end)}'),
        ),
      ),
      const SizedBox(height: 14),
      EstadoAsincrono(
        valor: datos,
        alReintentar: () => ref.invalidate(turnosExtraSolicitadosProvider),
        constructor: (lista) {
          double horasDe(String e) => lista.where((t) => t.estado == e).fold(0.0, (a, t) => a + t.horas);
          int cuenta(String e) => lista.where((t) => t.estado == e).length;
          final visibles = filtro == 'Todos' ? lista : lista.where((t) => t.estado == filtro).toList();
          final importe = lista.where((t) => t.estado == 'Aprobado' && t.importe != null).fold(0.0, (a, t) => a + t.importe!);
          final hayImporte = lista.any((t) => t.estado == 'Aprobado' && t.importe != null);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              for (final e in const ['Pendiente', 'Aprobado', 'Rechazado']) ...[
                if (e != 'Pendiente') const SizedBox(width: 8),
                Expanded(
                  child: _Contador(
                    estado: e,
                    numero: cuenta(e),
                    horas: horasDe(e),
                    seleccionado: filtro == e,
                    alPulsar: () => alFiltrar(filtro == e ? 'Todos' : e),
                  ),
                ),
              ],
            ]),
            if (hayImporte)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('Importe de los turnos aprobados: ${_euros(importe)}', style: Theme.of(context).textTheme.bodySmall),
              ),
            const SizedBox(height: 14),
            if (visibles.isEmpty)
              const EstadoVacio(mensaje: 'No hay turnos extra en el periodo seleccionado.', icono: Icons.more_time_outlined)
            else
              for (final t in visibles) _TarjetaExtra(turno: t, conAcciones: false),
          ]);
        },
      ),
    ]);
  }
}

class _Contador extends StatelessWidget {
  const _Contador({required this.estado, required this.numero, required this.horas, required this.seleccionado, required this.alPulsar});

  final String estado;
  final int numero;
  final double horas;
  final bool seleccionado;
  final VoidCallback alPulsar;

  @override
  Widget build(BuildContext context) {
    final (color, icono, etiqueta) = _estilo(context, estado);
    final tema = Theme.of(context);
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
            Row(children: [
              Icon(icono, size: 18, color: color),
              const SizedBox(width: 6),
              Flexible(child: Text(etiqueta, style: tema.textTheme.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 6),
            Text('$numero', style: tema.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            Text(_horas(horas), style: tema.textTheme.bodySmall),
          ]),
        ),
      ),
    );
  }
}

class _TarjetaExtra extends ConsumerStatefulWidget {
  const _TarjetaExtra({required this.turno, required this.conAcciones});

  final TurnoExtraDto turno;
  final bool conAcciones;

  @override
  ConsumerState<_TarjetaExtra> createState() => _EstadoTarjetaExtra();
}

class _EstadoTarjetaExtra extends ConsumerState<_TarjetaExtra> {
  bool _ocupado = false;

  Future<void> _resolver(Future<void> Function(TurnosExtraRepositorio repo) accion) async {
    final t = AppLocalizations.of(context);
    setState(() => _ocupado = true);
    try {
      await accion(ref.read(turnosExtraRepositorioProvider));
      ref.invalidate(turnosExtraPendientesProvider);
      ref.invalidate(turnosExtraSolicitadosProvider);
    } on FalloApi catch (f) {
      if (mounted) mostrarMensaje(context, mensajeDeFallo(t, f));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _rechazar() async {
    final controlador = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Rechazar turno extra'),
        content: TextField(
          controller: controlador,
          maxLength: 300,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Motivo del rechazo (mínimo 10 caracteres)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(AppLocalizations.of(c).botonCancelar)),
          FilledButton(
            onPressed: () => controlador.text.trim().length >= 10 ? Navigator.pop(c, controlador.text.trim()) : null,
            child: const Text('Rechazar'),
          ),
        ],
      ),
    );
    controlador.dispose();
    if (motivo != null) await _resolver((r) => r.rechazar(widget.turno.id, motivo));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.turno;
    final tema = Theme.of(context);
    final cs = tema.colorScheme;
    final (color, icono, etiqueta) = _estilo(context, t.estado);
    final fecha = toBeginningOfSentenceCase(DateFormat('EEEE d MMMM yyyy', 'es_ES').format(t.fecha));

    Widget dato(IconData i, String texto) => Row(children: [
          Icon(i, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(child: Text(texto, style: tema.textTheme.bodyMedium)),
        ]);
    Widget nota(String texto) => Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.format_quote_rounded, size: 16, color: cs.outline),
            const SizedBox(width: 6),
            Expanded(child: Text(texto, style: tema.textTheme.bodySmall)),
          ]),
        );
    Widget etiquetaChip(IconData i, String texto) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 14, color: cs.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(texto, style: tema.textTheme.labelMedium),
          ]),
        );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(color.withValues(alpha: 0.04), cs.surface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: color.withValues(alpha: 0.25))),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withValues(alpha: 0.16),
              child: Text(inicialesDe(t.profesional), style: TextStyle(color: color, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${t.profesional} · ${t.categoria}', style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icono, size: 14, color: color),
                    const SizedBox(width: 4),
                    Text(etiqueta, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
                  ]),
                ),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
              child: Text(_horas(t.horas), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 12),
          dato(Icons.calendar_today_outlined, fecha),
          const SizedBox(height: 4),
          dato(Icons.schedule, '${t.inicio} – ${t.fin}${t.cruzaMedianoche ? ' (+1)' : ''}'),
          const SizedBox(height: 4),
          dato(Icons.local_hospital_outlined, '${t.servicio} · ${t.centro}'),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 6, children: [
            etiquetaChip(Icons.timelapse, t.esMedioTurno ? 'Medio turno' : 'Turno completo'),
            etiquetaChip(t.origenFichaje ? Icons.fingerprint : Icons.edit_outlined, t.origenFichaje ? 'Generado por fichaje' : 'Añadido por el profesional'),
            if (t.importe != null) etiquetaChip(Icons.euro, '${_euros(t.importe!)} (${_euros(t.importePorHora!)}/h)'),
          ]),
          if (t.motivo != null) nota('Motivo: ${t.motivo}'),
          if (t.motivoResolucion != null) nota('Rechazado: ${t.motivoResolucion}'),
          if (widget.conAcciones && t.estado == 'Pendiente')
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(children: [
                Expanded(child: OutlinedButton(onPressed: _ocupado ? null : _rechazar, child: const Text('Rechazar'))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(onPressed: _ocupado ? null : () => _resolver((r) => r.aprobar(t.id)), child: const Text('Aprobar'))),
              ]),
            ),
        ]),
      ),
    );
  }
}
