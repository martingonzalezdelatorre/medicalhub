import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/seleccion.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../estructura/data/estructura_repositorio.dart';
import '../data/planificacion_repositorio.dart';

/// Crea un turno nuevo en un día: se elige el servicio, la fecha y el tipo de turno. Devuelve true si se creó.
class DialogoNuevoTurno extends ConsumerStatefulWidget {
  const DialogoNuevoTurno({super.key, required this.fechaInicial, this.centroId, this.servicioId});

  final DateTime fechaInicial;

  /// Filtros activos del calendario: acotan los servicios ofrecidos y preseleccionan el servicio.
  final String? centroId;
  final String? servicioId;

  @override
  ConsumerState<DialogoNuevoTurno> createState() => _EstadoDialogoNuevoTurno();
}

class _EstadoDialogoNuevoTurno extends ConsumerState<DialogoNuevoTurno> {
  late DateTime _fecha = widget.fechaInicial;
  late String? _servicio = widget.servicioId;
  String? _tipo;
  bool _enviando = false;
  String? _error;

  Future<void> _crear() async {
    final t = AppLocalizations.of(context);
    if (_servicio == null || _tipo == null) {
      setState(() => _error = '${_servicio == null ? t.filtroServicio : t.campoTipoTurno}: ${t.validaObligatorio}');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref.read(planificacionRepositorioProvider).crearTurno(servicioId: _servicio!, fecha: _fecha, tipoTurnoId: _tipo!);
      if (mounted) Navigator.pop(context, true);
    } on FalloApi catch (f) {
      if (mounted) setState(() => _error = f.errores.isEmpty ? mensajeDeFallo(t, f) : f.errores.values.expand((e) => e).join(' '));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final servicios = (ref.watch(serviciosActivosProvider).value ?? const <ServicioDto>[]).where((s) => widget.centroId == null || s.centroId == widget.centroId).toList();
    final servicio = _servicio == null ? null : ref.watch(servicioProvider(_servicio!));
    return AlertDialog(
      title: Text(t.anadirTurno),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DropdownButtonFormField<String>(
              initialValue: servicios.any((s) => s.id == _servicio) ? _servicio : null,
              isExpanded: true,
              decoration: InputDecoration(labelText: t.filtroServicio),
              items: [for (final s in servicios) DropdownMenuItem(value: s.id, child: Text('${s.nombre} · ${s.centroNombre}', overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() {
                _servicio = v;
                _tipo = null;
              }),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today_outlined),
              onPressed: () async {
                final f = await showDatePicker(
                  context: context,
                  initialDate: _fecha,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now().add(const Duration(days: 730)),
                );
                if (f != null) setState(() => _fecha = f);
              },
              label: Text(formatearFecha(fechaParaApi(_fecha))),
            ),
            const SizedBox(height: 12),
            if (servicio != null)
              servicio.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
                data: (s) => DropdownButtonFormField<String>(
                  initialValue: s.tiposTurno.any((x) => x.id == _tipo) ? _tipo : null,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t.campoTipoTurno),
                  items: [for (final x in s.tiposTurno.where((x) => x.activo)) DropdownMenuItem(value: x.id, child: Text('${x.nombre} (${x.franja})'))],
                  onChanged: (v) => setState(() => _tipo = v),
                ),
              ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: _enviando ? null : () => Navigator.pop(context), child: Text(t.botonCancelar)),
        FilledButton(onPressed: _enviando ? null : _crear, child: Text(t.crear)),
      ],
    );
  }
}
