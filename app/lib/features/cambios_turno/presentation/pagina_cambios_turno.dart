import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/auth/modelos.dart';
import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/justificacion.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../data/cambios_repositorio.dart';

/// Cambios de turno entre compañeros. El profesional pide, acepta o rechaza; la planificación autoriza (salvo aprobación automática).
class PaginaCambiosTurno extends ConsumerWidget {
  const PaginaCambiosTurno({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final perfil = ref.watch(authProvider).perfil;
    final profesional = perfil?.tieneRol(Rol.profesionalSanitario) ?? false;
    final admin = perfil?.tieneRol(Rol.administradorSociedad) ?? false;
    final gestion = admin || (perfil?.tieneRol(Rol.coordinadorMedico) ?? false);
    final repo = ref.read(cambiosRepositorioProvider);

    void refrescar() {
      ref.invalidate(misCambiosProvider);
      ref.invalidate(cambiosPorAutorizarProvider);
    }

    Future<void> ejecutar(Future<void> Function() accion, {String? exito}) async {
      try {
        await accion();
        refrescar();
        if (exito != null && context.mounted) mostrarMensaje(context, exito);
      } catch (e) {
        if (context.mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
      }
    }

    Future<void> aprobar(CambioTurnoDto c) async {
      try {
        await repo.aprobar(c.id);
      } on FalloApi catch (f) {
        // Con infracciones que admiten excepción se pide la justificación y se reintenta (la planificación decide).
        final infracciones = [for (final v in f.violaciones.where((v) => v['severidad'] == 'Bloqueante')) '${v['mensaje']}'];
        final admiten = f.violaciones.isNotEmpty && f.violaciones.every((v) => v['permiteExcepcion'] == true);
        if (admiten && context.mounted) {
          final j = await pedirJustificacion(context, titulo: t.cambioAprobarConExcepcion, infracciones: infracciones);
          if (j != null) await ejecutar(() => repo.aprobar(c.id, justificacion: j), exito: t.cambioAprobado);
          return;
        }
        if (context.mounted) mostrarMensaje(context, mensajeDeFallo(t, f));
        return;
      }
      refrescar();
      if (context.mounted) mostrarMensaje(context, t.cambioAprobado);
    }

    Future<String?> pedirMotivo(String titulo, {required bool obligatorio}) => showDialog<String>(
          context: context,
          builder: (_) => _DialogoMotivo(titulo: titulo, obligatorio: obligatorio),
        );

    final mios = ref.watch(misCambiosProvider);
    final porAutorizar = gestion ? ref.watch(cambiosPorAutorizarProvider) : null;

    Widget tarjeta(CambioTurnoDto c, {required List<Widget> acciones}) => Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.swap_horiz_outlined),
                const SizedBox(width: 8),
                Expanded(child: Text('${c.solicitante} → ${c.companero}', style: Theme.of(context).textTheme.titleSmall)),
                Chip(label: Text(_etiquetaEstado(t, c))),
              ]),
              const SizedBox(height: 6),
              Text(t.cambioCede(c.turnoOrigen)),
              if (c.turnoDestino != null) Text(t.cambioRecibe(c.turnoDestino!)),
              if (c.motivo != null) Text(t.cambioMotivo(c.motivo!), style: Theme.of(context).textTheme.bodySmall),
              if (c.motivoRespuesta != null) Text(t.cambioRespuesta(c.motivoRespuesta!), style: Theme.of(context).textTheme.bodySmall),
              if (c.motivoDecision != null) Text(t.cambioRespuesta(c.motivoDecision!), style: Theme.of(context).textTheme.bodySmall),
              if (acciones.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 8, runSpacing: 4, children: acciones)),
            ]),
          ),
        );

    return ContenidoCentrado(
      anchoMaximo: 900,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: Text(t.menuCambiosTurno, style: Theme.of(context).textTheme.titleLarge)),
          if (profesional)
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(t.cambioPedir),
              onPressed: () async {
                if (await showDialog<bool>(context: context, builder: (_) => const _DialogoPedirCambio()) == true) {
                  refrescar();
                  if (context.mounted) mostrarMensaje(context, t.cambioEnviado);
                }
              },
            ),
        ]),
        const SizedBox(height: 4),
        Text(t.cambiosAyuda, style: Theme.of(context).textTheme.bodySmall),
        if (admin) _InterruptorAutomatico(),
        if (gestion) ...[
          const SizedBox(height: 16),
          Text(t.cambiosPorAutorizar, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          EstadoAsincrono(
            valor: porAutorizar!,
            alReintentar: () => ref.invalidate(cambiosPorAutorizarProvider),
            constructor: (lista) => lista.isEmpty
                ? Text(t.sinCambios)
                : Column(children: [
                    for (final c in lista)
                      tarjeta(c, acciones: [
                        FilledButton(onPressed: () => aprobar(c), child: Text(t.accionAprobar)),
                        OutlinedButton(
                          onPressed: () async {
                            final m = await pedirMotivo(t.accionDenegar, obligatorio: true);
                            if (m != null) await ejecutar(() => repo.denegar(c.id, m));
                          },
                          child: Text(t.accionDenegar),
                        ),
                      ]),
                  ]),
          ),
        ],
        if (profesional) ...[
          const SizedBox(height: 16),
          Text(t.cambiosMisSolicitudes, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          EstadoAsincrono(
            valor: mios,
            alReintentar: () => ref.invalidate(misCambiosProvider),
            constructor: (lista) => lista.isEmpty
                ? Text(t.sinCambios)
                : Column(children: [
                    for (final c in lista)
                      tarjeta(c, acciones: [
                        // Quien recibe la propuesta responde; quien la hizo puede retirarla.
                        if (c.estado == EstadoCambio.pendienteCompanero && c.soyCompanero) ...[
                          FilledButton(onPressed: () => ejecutar(() => repo.aceptar(c.id), exito: t.cambioAceptado), child: Text(t.cambioAceptar)),
                          OutlinedButton(
                            onPressed: () async {
                              final m = await pedirMotivo(t.accionRechazar, obligatorio: false);
                              if (m != null) await ejecutar(() => repo.rechazar(c.id, motivo: m.isEmpty ? null : m));
                            },
                            child: Text(t.accionRechazar),
                          ),
                        ] else if (c.abierto && c.soySolicitante)
                          TextButton(onPressed: () => ejecutar(() => repo.cancelar(c.id)), child: Text(t.cambioCancelar)),
                      ]),
                  ]),
          ),
        ],
      ]),
    );
  }

  static String _etiquetaEstado(AppLocalizations t, CambioTurnoDto c) => switch (c.estado) {
        EstadoCambio.pendienteCompanero => t.cambioEstadoPendienteCompanero,
        EstadoCambio.pendienteAutorizacion => t.cambioEstadoPendienteAutorizacion,
        EstadoCambio.aprobado => c.aprobadoAutomaticamente ? t.cambioEstadoAprobadoAuto : t.cambioEstadoAprobado,
        'RechazadoCompanero' => t.cambioEstadoRechazado,
        'Denegado' => t.cambioEstadoDenegado,
        _ => t.cambioEstadoCancelado,
      };
}

class _InterruptorAutomatico extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final valor = ref.watch(aprobacionAutomaticaProvider);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(t.cambiosAprobacionAuto),
      subtitle: Text(t.cambiosAprobacionAutoAyuda),
      value: valor.value ?? false,
      onChanged: valor.isLoading
          ? null
          : (v) async {
              try {
                await ref.read(cambiosRepositorioProvider).establecerAprobacionAutomatica(v);
                ref.invalidate(aprobacionAutomaticaProvider);
              } catch (e) {
                if (context.mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
              }
            },
    );
  }
}

class _DialogoMotivo extends StatefulWidget {
  const _DialogoMotivo({required this.titulo, required this.obligatorio});
  final String titulo;
  final bool obligatorio;

  @override
  State<_DialogoMotivo> createState() => _EstadoDialogoMotivo();
}

class _EstadoDialogoMotivo extends State<_DialogoMotivo> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        controller: _c,
        maxLength: 300,
        maxLines: 2,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: widget.obligatorio ? t.motivoObligatorio : t.motivoOpcional),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t.botonCancelar)),
        FilledButton(
          onPressed: widget.obligatorio && _c.text.trim().isEmpty ? null : () => Navigator.pop(context, _c.text.trim()),
          child: Text(widget.titulo),
        ),
      ],
    );
  }
}

/// Pide un cambio: se elige el turno propio, el compañero y, si se quiere intercambio, el turno de este.
class _DialogoPedirCambio extends ConsumerStatefulWidget {
  const _DialogoPedirCambio();

  @override
  ConsumerState<_DialogoPedirCambio> createState() => _EstadoDialogoPedirCambio();
}

class _EstadoDialogoPedirCambio extends ConsumerState<_DialogoPedirCambio> {
  String? _turno;
  String? _companero;
  String? _destino;
  final _motivo = TextEditingController();
  List<CompaneroCambio>? _companeros;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _elegirTurno(String? id) async {
    setState(() {
      _turno = id;
      _companero = null;
      _destino = null;
      _companeros = null;
    });
    if (id == null) return;
    try {
      final lista = await ref.read(cambiosRepositorioProvider).companeros(id);
      if (mounted) setState(() => _companeros = lista);
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeFallo(AppLocalizations.of(context), e));
    }
  }

  Future<void> _enviar() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await ref.read(cambiosRepositorioProvider).solicitar(
            asignacionId: _turno!,
            companeroId: _companero!,
            asignacionDestinoId: _destino,
            motivo: _motivo.text.trim().isEmpty ? null : _motivo.text.trim(),
          );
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
    final turnos = ref.watch(_misTurnosProvider);
    final companero = _companeros?.where((c) => c.id == _companero).firstOrNull;
    return AlertDialog(
      title: Text(t.cambioPedir),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            EstadoAsincrono(
              valor: turnos,
              alReintentar: () => ref.invalidate(_misTurnosProvider),
              constructor: (lista) => lista.isEmpty
                  ? Text(t.cambioSinTurnos)
                  : DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: InputDecoration(labelText: t.cambioTurnoACeder),
                      initialValue: _turno,
                      items: [for (final x in lista) DropdownMenuItem(value: x.asignacionId, child: Text(x.texto, overflow: TextOverflow.ellipsis))],
                      onChanged: _elegirTurno,
                    ),
            ),
            if (_turno != null) ...[
              const SizedBox(height: 12),
              if (_companeros == null)
                const LinearProgressIndicator()
              else
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t.cambioCompanero),
                  initialValue: _companero,
                  items: [for (final c in _companeros!) DropdownMenuItem(value: c.id, child: Text(c.nombre))],
                  onChanged: (v) => setState(() {
                    _companero = v;
                    _destino = null;
                  }),
                ),
            ],
            if (companero != null) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                decoration: InputDecoration(labelText: t.cambioATroqueDe),
                initialValue: _destino,
                items: [
                  DropdownMenuItem<String?>(value: null, child: Text(t.cambioSoloCeder)),
                  for (final x in companero.turnos) DropdownMenuItem<String?>(value: x.asignacionId, child: Text(x.texto, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _destino = v),
              ),
            ],
            const SizedBox(height: 12),
            TextField(controller: _motivo, maxLength: 300, maxLines: 2, decoration: InputDecoration(labelText: t.motivoOpcional)),
            if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.botonCancelar)),
        FilledButton(onPressed: _enviando || _turno == null || _companero == null ? null : _enviar, child: Text(t.cambioEnviar)),
      ],
    );
  }
}

final _misTurnosProvider = FutureProvider.autoDispose<List<TurnoCambiable>>((ref) => ref.watch(cambiosRepositorioProvider).misTurnos());
