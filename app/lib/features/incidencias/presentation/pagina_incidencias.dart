import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/auth/modelos.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/seleccion.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../profesionales/data/profesionales_repositorio.dart';
import '../data/incidencias_repositorio.dart';

String etiquetaTipoIncidencia(AppLocalizations t, String tipo) => switch (tipo) {
      'Retraso' => t.incidenciaRetraso,
      'NoPresentado' => t.incidenciaNoPresentado,
      'SalidaAnticipada' => t.incidenciaSalidaAnticipada,
      'CambioDeUltimaHora' => t.incidenciaCambioUltimaHora,
      _ => t.incidenciaOtra,
    };

/// Incidencias del día a día. El profesional informa de las suyas; la planificación ve todas, las registra y las resuelve.
class PaginaIncidencias extends ConsumerWidget {
  const PaginaIncidencias({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final perfil = ref.watch(authProvider).perfil;
    final gestion = (perfil?.tieneRol(Rol.administradorSociedad) ?? false) || (perfil?.tieneRol(Rol.coordinadorMedico) ?? false);
    final datos = gestion ? ref.watch(incidenciasProvider) : ref.watch(misIncidenciasProvider);
    final repo = ref.read(incidenciasRepositorioProvider);

    void refrescar() {
      ref.invalidate(incidenciasProvider);
      ref.invalidate(misIncidenciasProvider);
    }

    Future<void> resolver(IncidenciaDia i) async {
      final texto = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(t.incidenciaResolver),
          content: TextField(controller: texto, maxLength: 500, maxLines: 3, decoration: InputDecoration(labelText: t.motivoOpcional)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t.botonCancelar)),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(t.incidenciaResolver)),
          ],
        ),
      );
      if (ok != true) return;
      try {
        await repo.resolver(i.id, resolucion: texto.text.trim().isEmpty ? null : texto.text.trim());
        refrescar();
      } catch (e) {
        if (context.mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
      }
    }

    return ContenidoCentrado(
      anchoMaximo: 900,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: Text(t.menuIncidencias, style: Theme.of(context).textTheme.titleLarge)),
          FilledButton.icon(
            icon: const Icon(Icons.add),
            label: Text(t.incidenciaRegistrar),
            onPressed: () async {
              if (await showDialog<bool>(context: context, builder: (_) => _DialogoIncidencia(gestion: gestion)) == true) {
                refrescar();
                if (context.mounted) mostrarMensaje(context, t.incidenciaRegistrada);
              }
            },
          ),
        ]),
        const SizedBox(height: 4),
        Text(t.incidenciasAyuda, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        EstadoAsincrono(
          valor: datos,
          alReintentar: refrescar,
          constructor: (lista) => lista.isEmpty
              ? Text(t.sinIncidenciasDia)
              : Column(children: [
                  for (final i in lista)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Icon(i.abierta ? Icons.report_problem_outlined : Icons.check_circle_outline, color: i.abierta ? Colors.orange.shade800 : Colors.green),
                            const SizedBox(width: 8),
                            Expanded(child: Text('${etiquetaTipoIncidencia(t, i.tipo)} · ${formatearFecha(i.fecha.toIso8601String())}', style: Theme.of(context).textTheme.titleSmall)),
                            Chip(label: Text(i.abierta ? t.incidenciaAbierta : t.incidenciaResuelta)),
                          ]),
                          if (i.profesional != null) Text(i.profesional!),
                          if (i.turno != null) Text(i.turno!, style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 4),
                          Text(i.descripcion),
                          if (i.resolucion != null) Text(t.cambioRespuesta(i.resolucion!), style: Theme.of(context).textTheme.bodySmall),
                          if (gestion && i.abierta)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: OutlinedButton(onPressed: () => resolver(i), child: Text(t.incidenciaResolver)),
                            ),
                        ]),
                      ),
                    ),
                ]),
        ),
      ]),
    );
  }
}

class _DialogoIncidencia extends ConsumerStatefulWidget {
  const _DialogoIncidencia({required this.gestion});
  final bool gestion;

  @override
  ConsumerState<_DialogoIncidencia> createState() => _EstadoDialogoIncidencia();
}

class _EstadoDialogoIncidencia extends ConsumerState<_DialogoIncidencia> {
  final _descripcion = TextEditingController();
  DateTime _fecha = DateTime.now();
  String _tipo = tiposIncidencia.first;
  String? _profesional;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _descripcion.dispose();
    super.dispose();
  }

  String get _fechaIso => '${_fecha.year.toString().padLeft(4, '0')}-${_fecha.month.toString().padLeft(2, '0')}-${_fecha.day.toString().padLeft(2, '0')}';

  Future<void> _enviar() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref.read(incidenciasRepositorioProvider).registrar(fecha: _fechaIso, tipo: _tipo, descripcion: _descripcion.text.trim(), profesionalId: _profesional);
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
    final profesionales = widget.gestion ? ref.watch(profesionalesProvider(const FiltroProfesionales())) : null;
    return AlertDialog(
      title: Text(t.incidenciaRegistrar),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            DropdownButtonFormField<String>(
              initialValue: _tipo,
              decoration: InputDecoration(labelText: t.incidenciaTipo),
              items: [for (final x in tiposIncidencia) DropdownMenuItem(value: x, child: Text(etiquetaTipoIncidencia(t, x)))],
              onChanged: (v) => setState(() => _tipo = v ?? _tipo),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_outlined),
              label: Text(formatearFecha(_fecha.toIso8601String())),
              onPressed: () async {
                final d = await showDatePicker(context: context, initialDate: _fecha, firstDate: DateTime.now().subtract(const Duration(days: 60)), lastDate: DateTime.now().add(const Duration(days: 1)));
                if (d != null) setState(() => _fecha = d);
              },
            ),
            if (profesionales != null) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: _profesional,
                decoration: InputDecoration(labelText: t.incidenciaProfesional),
                items: [
                  DropdownMenuItem<String?>(value: null, child: Text(t.incidenciaSinProfesional)),
                  for (final p in profesionales.value ?? <ProfesionalDto>[]) DropdownMenuItem<String?>(value: p.id, child: Text(p.nombreCompleto)),
                ],
                onChanged: (v) => setState(() => _profesional = v),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _descripcion,
              maxLength: 500,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: t.incidenciaDescripcion, helperText: t.incidenciaSinSalud),
            ),
            if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.botonCancelar)),
        FilledButton(onPressed: _enviando || _descripcion.text.trim().isEmpty ? null : _enviar, child: Text(t.incidenciaRegistrar)),
      ],
    );
  }
}
