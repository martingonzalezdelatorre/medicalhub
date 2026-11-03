import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../data/turnos_extra_repositorio.dart';

String _euros(double v) => NumberFormat.currency(locale: 'es_ES', symbol: '€').format(v);

/// Turnos extra pendientes de aprobar (administración, RR. HH. y responsables de hospital, estos solo en sus centros).
class PaginaTurnosExtra extends ConsumerWidget {
  const PaginaTurnosExtra({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendientes = ref.watch(turnosExtraPendientesProvider);
    return ContenidoCentrado(
      child: EstadoAsincrono(
        valor: pendientes,
        alReintentar: () => ref.invalidate(turnosExtraPendientesProvider),
        constructor: (lista) => lista.isEmpty
            ? const EstadoVacio(mensaje: 'No hay turnos extra pendientes de aprobar.', icono: Icons.fact_check_outlined)
            : ListView(padding: const EdgeInsets.all(16), children: [
                Text('Turnos extra pendientes', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                for (final t in lista) _TarjetaExtra(turno: t),
              ]),
      ),
    );
  }
}

class _TarjetaExtra extends ConsumerStatefulWidget {
  const _TarjetaExtra({required this.turno});

  final TurnoExtraDto turno;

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
    final fecha = toBeginningOfSentenceCase(DateFormat('EEEE d MMMM yyyy', 'es_ES').format(t.fecha));
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${t.profesional} · ${t.categoria}', style: tema.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('$fecha · ${t.inicio} – ${t.fin}${t.cruzaMedianoche ? ' (+1)' : ''}'),
          Text('${t.servicio} · ${t.centro}', style: tema.textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            Chip(label: Text(t.esMedioTurno ? 'Medio turno' : 'Turno completo')),
            Chip(label: Text('${t.horas.toStringAsFixed(t.horas == t.horas.roundToDouble() ? 0 : 1)} h')),
            Chip(label: Text(t.origenFichaje ? 'Generado por fichaje' : 'Añadido por el profesional')),
            Chip(label: Text(t.importe == null ? 'Sin precio por hora' : '${_euros(t.importe!)} (${_euros(t.importePorHora!)}/h)')),
          ]),
          if (t.motivo != null) ...[const SizedBox(height: 8), Text('Motivo: ${t.motivo}')],
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: _ocupado ? null : _rechazar, child: const Text('Rechazar')),
            const SizedBox(width: 8),
            FilledButton(onPressed: _ocupado ? null : () => _resolver((r) => r.aprobar(t.id)), child: const Text('Aprobar')),
          ]),
        ]),
      ),
    );
  }
}
