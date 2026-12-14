import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../catalogos/data/catalogos_repositorio.dart';
import '../data/planilla_repositorio.dart';

/// Elige especialidad y sala de una casilla. `alGuardar` hace la petición; si falla, el error se muestra aquí.
class DialogoCasilla extends ConsumerStatefulWidget {
  const DialogoCasilla({super.key, required this.titulo, required this.servicioId, required this.alGuardar});

  final String titulo;
  final String servicioId;
  final Future<void> Function(String? especialidadId, String? puestoId) alGuardar;

  @override
  ConsumerState<DialogoCasilla> createState() => _EstadoDialogoCasilla();
}

class _EstadoDialogoCasilla extends ConsumerState<DialogoCasilla> {
  String? _especialidad;
  String? _puesto;
  bool _enviando = false;
  String? _error;

  Future<void> _guardar() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await widget.alGuardar(_especialidad, _puesto);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeFallo(t, e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final especialidades = ref.watch(catalogoActivoProvider(TipoCatalogo.especialidades)).value ?? const <CatalogoDto>[];
    final puestos = (ref.watch(puestosProvider(widget.servicioId)).value ?? const <PuestoDto>[]).where((p) => p.activo).toList();
    return AlertDialog(
      title: Text(widget.titulo),
      content: SizedBox(
        width: 400,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String?>(
            initialValue: _especialidad,
            isExpanded: true,
            decoration: InputDecoration(labelText: t.planillaEspecialidad),
            items: [
              DropdownMenuItem(value: null, child: Text(t.planillaSinEspecialidad)),
              for (final e in especialidades) DropdownMenuItem(value: e.id, child: Text(e.nombre, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => _especialidad = v,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _puesto,
            isExpanded: true,
            decoration: InputDecoration(labelText: t.planillaSala),
            items: [
              DropdownMenuItem(value: null, child: Text(t.planillaSinSala)),
              for (final p in puestos) DropdownMenuItem(value: p.id, child: Text(p.nombre, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => _puesto = v,
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ]),
      ),
      actions: [
        TextButton(onPressed: _enviando ? null : () => Navigator.pop(context), child: Text(t.botonCancelar)),
        FilledButton(onPressed: _enviando ? null : _guardar, child: Text(t.botonGuardar)),
      ],
    );
  }
}

/// Alta y activación de los quirófanos y consultas de un servicio.
class DialogoPuestos extends ConsumerStatefulWidget {
  const DialogoPuestos({super.key, required this.servicioId});

  final String servicioId;

  @override
  ConsumerState<DialogoPuestos> createState() => _EstadoDialogoPuestos();
}

class _EstadoDialogoPuestos extends ConsumerState<DialogoPuestos> {
  final _nombre = TextEditingController();
  String _tipo = 'Quirofano';
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    final t = AppLocalizations.of(context);
    try {
      await accion();
      ref.invalidate(puestosProvider(widget.servicioId));
      if (mounted) setState(() => _error = null);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeFallo(t, e));
    }
  }

  void _crear() {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) return;
    _ejecutar(() async {
      await ref.read(planillaRepositorioProvider).crearPuesto(widget.servicioId, nombre: nombre, tipo: _tipo);
      _nombre.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final puestos = ref.watch(puestosProvider(widget.servicioId));
    return AlertDialog(
      title: Text(t.planillaPuestos),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            EstadoAsincrono(
              valor: puestos,
              constructor: (lista) => Column(children: [
                for (final p in lista)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(p.nombre),
                    subtitle: Text(p.tipo == 'Consulta' ? t.planillaConsulta : t.planillaQuirofano),
                    value: p.activo,
                    onChanged: (v) => _ejecutar(() => ref.read(planillaRepositorioProvider).estadoPuesto(widget.servicioId, p.id, activo: v)),
                  ),
              ]),
            ),
            const Divider(height: 24),
            TextField(controller: _nombre, decoration: InputDecoration(labelText: t.planillaNuevoPuesto), onSubmitted: (_) => _crear()),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _tipo,
              decoration: InputDecoration(labelText: t.planillaTipoPuesto),
              items: [
                DropdownMenuItem(value: 'Quirofano', child: Text(t.planillaQuirofano)),
                DropdownMenuItem(value: 'Consulta', child: Text(t.planillaConsulta)),
              ],
              onChanged: (v) => _tipo = v ?? 'Quirofano',
            ),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerRight, child: FilledButton.tonal(onPressed: _crear, child: Text(t.botonGuardar))),
            if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ]),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).closeButtonLabel))],
    );
  }
}
