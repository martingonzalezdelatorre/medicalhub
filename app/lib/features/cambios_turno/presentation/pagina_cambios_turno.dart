import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/auth_controlador.dart';
import '../../../core/auth/modelos.dart';
import '../../../core/errores/fallo_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../data/cambios_repositorio.dart';

/// Cambios de turno entre compañeros. El profesional pide, acepta o rechaza; la planificación autoriza (salvo aprobación automática).
class PaginaCambiosTurno extends ConsumerWidget {
  const PaginaCambiosTurno({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final perfil = ref.watch(authProvider).perfil;
    final profesional = perfil?.tieneRol(Rol.profesionalSanitario) ?? false;
    final admin = perfil?.tieneRol(Rol.administradorSociedad) ?? false;
    final gestion = admin || (perfil?.tieneRol(Rol.coordinadorMedico) ?? false);
    final repo = ref.read(cambiosRepositorioProvider);
    final estrecho = MediaQuery.sizeOf(context).width < 600;

    void refrescar() {
      ref.invalidate(misCambiosProvider);
      ref.invalidate(cambiosPorAutorizarProvider);
      ref.invalidate(cambiosHistorialProvider);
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

    Future<void> pedirCambio() async {
      if (await showDialog<bool>(context: context, builder: (_) => const _DialogoPedirCambio()) == true) {
        refrescar();
        if (context.mounted) mostrarMensaje(context, t.cambioEnviado);
      }
    }

    final mios = ref.watch(misCambiosProvider);
    final titulo = Text(t.menuCambiosTurno, style: tema.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3));
    final botonPedir = FilledButton.icon(icon: const Icon(Icons.add), label: Text(t.cambioPedir), onPressed: pedirCambio);

    return ContenidoCentrado(
      anchoMaximo: 900,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
        if (estrecho) ...[
          titulo,
          const SizedBox(height: 4),
          Text(t.cambiosAyuda, style: tema.textTheme.bodySmall),
          if (profesional) ...[const SizedBox(height: 12), SizedBox(width: double.infinity, child: botonPedir)],
        ] else ...[
          Row(children: [Expanded(child: titulo), if (profesional) botonPedir]),
          const SizedBox(height: 4),
          Text(t.cambiosAyuda, style: tema.textTheme.bodySmall),
        ],
        if (admin) const _InterruptorAutomatico(),
        if (gestion) ...[
          const SizedBox(height: 16),
          _BloqueGestion(
            accionesPendiente: (c) => [
              FilledButton(onPressed: () => aprobar(c), child: Text(t.accionAprobar)),
              OutlinedButton(
                onPressed: () async {
                  final m = await pedirMotivo(t.accionDenegar, obligatorio: true);
                  if (m != null) await ejecutar(() => repo.denegar(c.id, m));
                },
                child: Text(t.accionDenegar),
              ),
            ],
          ),
        ],
        if (profesional) ...[
          const SizedBox(height: 24),
          Text(t.cambiosMisSolicitudes, style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          EstadoAsincrono(
            valor: mios,
            alReintentar: () => ref.invalidate(misCambiosProvider),
            constructor: (lista) {
              if (lista.isEmpty) return _Vacio(t.sinCambios);
              // Primero lo que sigue abierto; el resto, en el orden recibido (más recientes primero).
              final orden = [...lista.where((c) => c.abierto), ...lista.where((c) => !c.abierto)];
              return Column(children: [
                for (final c in orden)
                  _TarjetaCambio(c, acciones: [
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
              ]);
            },
          ),
        ],
      ]),
    );
  }
}

String _etiquetaEstado(AppLocalizations t, CambioTurnoDto c) => switch (c.estado) {
      EstadoCambio.pendienteCompanero => t.cambioEstadoPendienteCompanero,
      EstadoCambio.pendienteAutorizacion => t.cambioEstadoPendienteAutorizacion,
      EstadoCambio.aprobado => c.aprobadoAutomaticamente ? t.cambioEstadoAprobadoAuto : t.cambioEstadoAprobado,
      'RechazadoCompanero' => t.cambioEstadoRechazado,
      'Denegado' => t.cambioEstadoDenegado,
      _ => t.cambioEstadoCancelado,
    };

/// Color e icono que resumen el estado de una solicitud.
(Color, IconData) _estilo(BuildContext context, CambioTurnoDto c) {
  final cs = Theme.of(context).colorScheme;
  return switch (c.estado) {
    EstadoCambio.pendienteCompanero => (Colors.amber.shade700, Icons.hourglass_top_rounded),
    EstadoCambio.pendienteAutorizacion => (cs.primary, Icons.fact_check_outlined),
    EstadoCambio.aprobado => (Colors.green.shade600, Icons.check_circle_outline),
    'RechazadoCompanero' || 'Denegado' => (cs.error, Icons.block),
    _ => (cs.outline, Icons.undo),
  };
}

class _Vacio extends StatelessWidget {
  const _Vacio(this.mensaje);
  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.swap_horiz_rounded, size: 40, color: cs.outline),
          const SizedBox(height: 8),
          Text(mensaje, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.outline)),
        ]),
      ),
    );
  }
}

/// Bloque de la planificación: solicitudes pendientes de autorizar e historial con filtro por resultado.
class _BloqueGestion extends ConsumerStatefulWidget {
  const _BloqueGestion({required this.accionesPendiente});
  final List<Widget> Function(CambioTurnoDto) accionesPendiente;

  @override
  ConsumerState<_BloqueGestion> createState() => _EstadoBloqueGestion();
}

class _EstadoBloqueGestion extends ConsumerState<_BloqueGestion> {
  bool _historial = false;
  String _filtro = 'todos';

  static String _grupo(CambioTurnoDto c) => c.abierto
      ? 'abierto'
      : switch (c.estado) {
          EstadoCambio.aprobado => 'aprobado',
          'Denegado' => 'denegado',
          'RechazadoCompanero' => 'rechazado',
          _ => 'retirado',
        };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final porAutorizar = ref.watch(cambiosPorAutorizarProvider);
    final pendientes = porAutorizar.value?.length ?? 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, icon: const Icon(Icons.pending_actions_outlined), label: Text(pendientes > 0 ? '${t.cambiosPendientes} · $pendientes' : t.cambiosPendientes)),
          ButtonSegment(value: true, icon: const Icon(Icons.history), label: Text(t.cambiosHistorial)),
        ],
        selected: {_historial},
        onSelectionChanged: (v) => setState(() => _historial = v.first),
      ),
      const SizedBox(height: 16),
      if (!_historial) ...[
        Text(t.cambiosPorAutorizar, style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        EstadoAsincrono(
          valor: porAutorizar,
          alReintentar: () => ref.invalidate(cambiosPorAutorizarProvider),
          constructor: (lista) => lista.isEmpty
              ? _Vacio(t.sinCambios)
              : Column(children: [for (final c in lista) _TarjetaCambio(c, acciones: widget.accionesPendiente(c))]),
        ),
      ] else
        EstadoAsincrono(
          valor: ref.watch(cambiosHistorialProvider),
          alReintentar: () => ref.invalidate(cambiosHistorialProvider),
          constructor: (todas) {
            final etiquetas = {
              'abierto': t.cambiosPendientes,
              'aprobado': t.cambioEstadoAprobado,
              'denegado': t.cambioEstadoDenegado,
              'rechazado': t.cambioEstadoRechazado,
              'retirado': t.cambioEstadoCancelado,
            };
            final cuenta = <String, int>{};
            for (final c in todas) {
              cuenta.update(_grupo(c), (n) => n + 1, ifAbsent: () => 1);
            }
            final actual = _filtro == 'todos' || (cuenta[_filtro] ?? 0) > 0 ? _filtro : 'todos';
            final visibles = actual == 'todos' ? todas : todas.where((c) => _grupo(c) == actual).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                ChoiceChip(label: Text('${t.todos} · ${todas.length}'), selected: actual == 'todos', onSelected: (_) => setState(() => _filtro = 'todos')),
                for (final e in etiquetas.entries)
                  if ((cuenta[e.key] ?? 0) > 0)
                    ChoiceChip(label: Text('${e.value} · ${cuenta[e.key]}'), selected: actual == e.key, onSelected: (_) => setState(() => _filtro = e.key)),
              ]),
              const SizedBox(height: 14),
              if (visibles.isEmpty) _Vacio(t.sinCambios) else for (final c in visibles) _TarjetaCambio(c),
            ]);
          },
        ),
    ]);
  }
}

/// Tarjeta de una solicitud: quién con quién, los turnos que se mueven, el avance del trámite y los motivos.
class _TarjetaCambio extends StatelessWidget {
  const _TarjetaCambio(this.c, {this.acciones = const []});
  final CambioTurnoDto c;
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final cs = tema.colorScheme;
    final (color, icono) = _estilo(context, c);
    final estrecho = MediaQuery.sizeOf(context).width < 600;
    final fecha = c.fechaSolicitud == null ? null : DateFormat('d MMM yyyy', 'es_ES').format(c.fechaSolicitud!.toLocal());

    Widget bloque(IconData i, String texto) => Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 18, color: cs.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(child: Text(texto, style: tema.textTheme.bodyMedium)),
          ]),
        );
    Widget nota(String texto) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.format_quote_rounded, size: 16, color: cs.outline),
              const SizedBox(width: 6),
              Expanded(child: Text(texto, style: tema.textTheme.bodySmall)),
            ]),
          ),
        );

    final cede = bloque(Icons.call_made, t.cambioCede(c.turnoOrigen));
    final recibe = c.turnoDestino == null ? null : bloque(Icons.call_received, t.cambioRecibe(c.turnoDestino!));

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
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
              child: Icon(icono, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${c.solicitante} → ${c.companero}', style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                    child: Text(_etiquetaEstado(t, c), style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                  if (fecha != null)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.schedule, size: 14, color: cs.outline),
                      const SizedBox(width: 3),
                      Text(fecha, style: tema.textTheme.bodySmall?.copyWith(color: cs.outline)),
                    ]),
                ]),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          if (recibe == null)
            cede
          else if (estrecho)
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              cede,
              Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Icon(Icons.swap_vert, size: 20, color: cs.outline)),
              recibe,
            ])
          else
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(child: cede),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.swap_horiz, color: cs.outline)),
              Expanded(child: recibe),
            ]),
          const SizedBox(height: 14),
          _Pasos(c.estado),
          if (c.motivo != null) nota(t.cambioMotivo(c.motivo!)),
          if (c.motivoRespuesta != null) nota(t.cambioRespuesta(c.motivoRespuesta!)),
          if (c.motivoDecision != null) nota(t.cambioRespuesta(c.motivoDecision!)),
          if (acciones.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: estrecho
                  ? Row(children: [
                      for (var i = 0; i < acciones.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: acciones[i]),
                      ],
                    ])
                  : Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 4, children: acciones),
            ),
        ]),
      ),
    );
  }
}

enum _Paso { pendiente, actual, hecho, fallido }

/// Avance del trámite en tres pasos: compañero → planificación → aplicado.
class _Pasos extends StatelessWidget {
  const _Pasos(this.estado);
  final String estado;

  List<_Paso>? get _pasos => switch (estado) {
        EstadoCambio.pendienteCompanero => [_Paso.actual, _Paso.pendiente, _Paso.pendiente],
        EstadoCambio.pendienteAutorizacion => [_Paso.hecho, _Paso.actual, _Paso.pendiente],
        EstadoCambio.aprobado => [_Paso.hecho, _Paso.hecho, _Paso.hecho],
        'RechazadoCompanero' => [_Paso.fallido, _Paso.pendiente, _Paso.pendiente],
        'Denegado' => [_Paso.hecho, _Paso.fallido, _Paso.pendiente],
        _ => null, // retirada: no se sabe en qué paso se quedó
      };

  @override
  Widget build(BuildContext context) {
    final pasos = _pasos;
    if (pasos == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final etiquetas = [t.cambioPasoCompanero, t.cambioPasoPlanificacion, t.cambioPasoAplicado];
    final verde = Colors.green.shade600;

    Color colorPaso(_Paso p) => switch (p) {
          _Paso.hecho => verde,
          _Paso.actual => Colors.amber.shade700,
          _Paso.fallido => cs.error,
          _Paso.pendiente => cs.outlineVariant,
        };
    Widget circulo(_Paso p) => Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p == _Paso.pendiente ? Colors.transparent : (p == _Paso.actual ? colorPaso(p).withValues(alpha: 0.2) : colorPaso(p)),
            border: Border.all(color: colorPaso(p), width: 2),
          ),
          child: switch (p) {
            _Paso.hecho => const Icon(Icons.check, size: 15, color: Colors.white),
            _Paso.fallido => const Icon(Icons.close, size: 15, color: Colors.white),
            _Paso.actual => Container(width: 8, height: 8, decoration: BoxDecoration(color: colorPaso(p), shape: BoxShape.circle)),
            _Paso.pendiente => null,
          },
        );
    Widget linea(bool activa) => Container(height: 2, color: activa ? verde : cs.outlineVariant);

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < 3; i++)
        Expanded(
          child: Column(children: [
            Row(children: [
              Expanded(child: i == 0 ? const SizedBox.shrink() : linea(pasos[i - 1] == _Paso.hecho)),
              circulo(pasos[i]),
              Expanded(child: i == 2 ? const SizedBox.shrink() : linea(pasos[i] == _Paso.hecho)),
            ]),
            const SizedBox(height: 4),
            Text(etiquetas[i],
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: pasos[i] == _Paso.pendiente ? FontWeight.w500 : FontWeight.w700,
                    color: pasos[i] == _Paso.pendiente ? cs.outline : colorPaso(pasos[i]))),
          ]),
        ),
    ]);
  }
}

class _InterruptorAutomatico extends ConsumerWidget {
  const _InterruptorAutomatico();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final valor = ref.watch(aprobacionAutomaticaProvider);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: const Icon(Icons.bolt_outlined),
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
      ),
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
