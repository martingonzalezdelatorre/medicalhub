import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/estado_asincrono.dart';
import '../../../shared/widgets/utilidades_ui.dart';
import '../../ausencias/presentation/etiquetas_ausencias.dart';
import '../../informes/data/informes_repositorio.dart' show formatearMinutos, misHorasProvider;
import '../data/fichaje_repositorio.dart';
import '../data/servicio_ubicacion.dart';

/// Fichaje del propio profesional: entrada, pausas y salida con la ubicación del dispositivo.
class PaginaFichaje extends ConsumerStatefulWidget {
  const PaginaFichaje({super.key});

  @override
  ConsumerState<PaginaFichaje> createState() => _PaginaFichajeState();
}

class _PaginaFichajeState extends ConsumerState<PaginaFichaje> {
  Timer? _reloj;
  bool _ocupado = false;
  FichajeDto? _ultimo;

  @override
  void initState() {
    super.initState();
    // El tiempo trabajado y el de pausa avanzan en pantalla cada segundo sin consultar a la API.
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  void _refrescar() {
    ref.invalidate(estadoFichajeProvider);
    ref.invalidate(misFichajesProvider);
    ref.invalidate(misHorasProvider);
  }

  Future<void> _ejecutar(Future<FichajeDto> Function() accion) async {
    final t = AppLocalizations.of(context);
    setState(() => _ocupado = true);
    try {
      final f = await accion();
      if (!mounted) return;
      setState(() => _ultimo = f);
      _refrescar();
    } catch (e) {
      if (mounted) mostrarMensaje(context, mensajeDeFallo(t, e));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  /// Pide la ubicación; si no se puede obtener, deja elegir entre fichar sin ella o cancelar.
  Future<({bool continuar, UbicacionDispositivo? ubicacion})> _ubicar() async {
    final t = AppLocalizations.of(context);
    final r = await ref.read(servicioUbicacionProvider).obtener();
    if (r.ubicacion != null || !mounted) return (continuar: r.ubicacion != null, ubicacion: r.ubicacion);
    final seguir = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.location_off_outlined),
        content: Text(t.fichajeUbicacionNoDisponible),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text(t.botonCancelar)),
          FilledButton(onPressed: () => Navigator.of(c).pop(true), child: Text(t.fichajeFicharSinUbicacion)),
        ],
      ),
    );
    return (continuar: seguir == true, ubicacion: null);
  }

  Future<void> _conUbicacion(Future<FichajeDto> Function(FichajeRepositorio repo, UbicacionDispositivo? u) accion) async {
    setState(() => _ocupado = true);
    final u = await _ubicar();
    if (!mounted) return;
    if (!u.continuar) {
      setState(() => _ocupado = false);
      return;
    }
    await _ejecutar(() => accion(ref.read(fichajeRepositorioProvider), u.ubicacion));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final estado = ref.watch(estadoFichajeProvider);
    final historial = ref.watch(misFichajesProvider);
    final repo = ref.read(fichajeRepositorioProvider);

    return ContenidoCentrado(
      child: ListView(padding: const EdgeInsets.all(12), children: [
        EstadoAsincrono(
          valor: estado,
          alReintentar: () => ref.invalidate(estadoFichajeProvider),
          constructor: (e) => _TarjetaFichaje(
            estado: e,
            ocupado: _ocupado,
            onEntrada: () => _conUbicacion((r, u) => r.entrada(u)),
            onEntradaExtra: () => _conUbicacion((r, u) => r.entrada(u, turnoExtra: true)),
            onPausa: () => _ejecutar(repo.pausa),
            onReanudar: () => _ejecutar(repo.reanudar),
            onSalida: () => _conUbicacion((r, u) => r.salida(u)),
          ),
        ),
        if (_ultimo case final u?) _AvisoResultado(fichaje: u),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(t.fichajeUbicacionAviso, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
        const SizedBox(height: 16),
        Text(t.fichajeHistorial, style: Theme.of(context).textTheme.titleLarge),
        EstadoAsincrono(
          valor: historial,
          alReintentar: () => ref.invalidate(misFichajesProvider),
          constructor: (lista) => lista.isEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: Text(t.fichajeSinHistorial))
              : Column(children: [for (final f in lista) _FilaHistorial(f)]),
        ),
      ]),
    );
  }
}

/// Formato HH:MM:SS del contador en vivo.
String _cronometro(int segundos) {
  final h = segundos ~/ 3600;
  final m = (segundos % 3600) ~/ 60;
  final s = segundos % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

String _hora(DateTime d) {
  final l = d.toLocal();
  return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
}

class _TarjetaFichaje extends StatelessWidget {
  const _TarjetaFichaje({
    required this.estado,
    required this.ocupado,
    required this.onEntrada,
    required this.onEntradaExtra,
    required this.onPausa,
    required this.onReanudar,
    required this.onSalida,
  });

  final EstadoFichajeDto estado;
  final bool ocupado;
  final VoidCallback onEntrada;
  final VoidCallback onEntradaExtra;
  final VoidCallback onPausa;
  final VoidCallback onReanudar;
  final VoidCallback onSalida;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tema = Theme.of(context);
    final cs = tema.colorScheme;
    final actual = estado.actual;
    final ahora = DateTime.now();

    final Color acento;
    final Widget contenido;
    if (actual != null) {
      final enPausa = actual.estado == EstadoFichaje.enPausa;
      acento = enPausa ? Colors.orange.shade700 : Colors.green.shade600;
      contenido = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _InsigniaEstado(
          color: acento,
          icono: enPausa ? Icons.pause_circle_filled : Icons.play_circle_filled,
          texto: enPausa ? t.fichajeEstadoEnPausa : t.fichajeEstadoEnCurso,
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            _cronometro(actual.trabajadosSegundosA(ahora)),
            style: tema.textTheme.displayMedium?.copyWith(fontWeight: FontWeight.w700, color: acento, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
        Center(child: Text(t.fichajeTrabajado('').replaceAll(':', '').trim(), style: tema.textTheme.labelLarge?.copyWith(color: cs.onSurfaceVariant))),
        const SizedBox(height: 20),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _DatoChip(icono: Icons.badge_outlined, texto: t.fichajeTurnoActual(actual.turno)),
          _DatoChip(icono: Icons.apartment_outlined, texto: t.fichajeCentro(actual.centro)),
          _DatoChip(icono: Icons.schedule, texto: t.fichajeDesde(_hora(actual.inicioUtc))),
          _DatoChip(icono: Icons.free_breakfast_outlined, texto: t.fichajePausas(_cronometro(actual.pausaSegundosA(ahora)))),
        ]),
        _UbicacionesFichaje(fichaje: actual),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(
            child: enPausa
                ? FilledButton.icon(style: _estiloBoton, icon: const Icon(Icons.play_arrow_rounded), label: Text(t.fichajeReanudar), onPressed: ocupado ? null : onReanudar)
                : FilledButton.tonalIcon(style: _estiloBoton, icon: const Icon(Icons.pause_rounded), label: Text(t.fichajePausa), onPressed: ocupado ? null : onPausa),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              style: _estiloBoton.copyWith(backgroundColor: WidgetStatePropertyAll(cs.error), foregroundColor: WidgetStatePropertyAll(cs.onError)),
              icon: const Icon(Icons.logout_rounded),
              label: Text(t.fichajeSalida),
              onPressed: ocupado ? null : onSalida,
            ),
          ),
        ]),
      ]);
    } else if (estado.fichable case final f?) {
      acento = cs.primary;
      contenido = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Icon(Icons.fingerprint, size: 72, color: acento)),
        const SizedBox(height: 12),
        Center(child: Text(t.fichajeTurnoActual(f.turno), style: tema.textTheme.titleLarge, textAlign: TextAlign.center)),
        const SizedBox(height: 12),
        Center(child: _DatoChip(icono: Icons.apartment_outlined, texto: t.fichajeCentro(f.centro))),
        const SizedBox(height: 24),
        FilledButton.icon(style: _estiloBoton, icon: const Icon(Icons.login_rounded), label: Text(t.fichajeEntrada), onPressed: ocupado ? null : onEntrada),
      ]);
    } else {
      acento = cs.outline;
      contenido = Column(children: [
        Icon(Icons.event_busy_outlined, size: 56, color: acento),
        const SizedBox(height: 12),
        Text(t.fichajeSinTurno, textAlign: TextAlign.center, style: tema.textTheme.bodyLarge),
        const SizedBox(height: 12),
        Text(t.fichajeSinTurnoExtra, textAlign: TextAlign.center, style: tema.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(style: _estiloBoton, icon: const Icon(Icons.more_time_rounded), label: Text(t.fichajeEntradaExtra), onPressed: ocupado ? null : onEntradaExtra),
      ]);
    }
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: acento.withValues(alpha: 0.35))),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [acento.withValues(alpha: 0.12), acento.withValues(alpha: 0.02)]),
        ),
        padding: const EdgeInsets.all(20),
        child: contenido,
      ),
    );
  }
}

final ButtonStyle _estiloBoton = FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)));

class _InsigniaEstado extends StatelessWidget {
  const _InsigniaEstado({required this.color, required this.icono, required this.texto});
  final Color color;
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icono, size: 18, color: color),
        const SizedBox(width: 6),
        Text(texto, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _DatoChip extends StatelessWidget {
  const _DatoChip({required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: cs.outlineVariant)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icono, size: 16, color: cs.onSurfaceVariant),
        const SizedBox(width: 6),
        Flexible(child: Text(texto, style: Theme.of(context).textTheme.bodyMedium)),
      ]),
    );
  }
}

/// Coordenadas registradas en la entrada y la salida; al tocarlas se copian al portapapeles.
class _UbicacionesFichaje extends StatelessWidget {
  const _UbicacionesFichaje({required this.fichaje});
  final FichajeDto fichaje;

  String _formato(double lat, double lon) => '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final entrada = fichaje.entradaLatitud != null && fichaje.entradaLongitud != null ? _formato(fichaje.entradaLatitud!, fichaje.entradaLongitud!) : null;
    final salida = fichaje.salidaLatitud != null && fichaje.salidaLongitud != null ? _formato(fichaje.salidaLatitud!, fichaje.salidaLongitud!) : null;
    final filas = <(String, String)>[
      if (entrada != null) (t.fichajeUbicacionEntrada(entrada), entrada),
      if (salida != null) (t.fichajeUbicacionSalida(salida), salida),
    ];
    if (filas.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (texto, coordenadas) in filas)
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: coordenadas));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.fichajeCoordenadasCopiadas)));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.location_on_outlined, size: 16),
                const SizedBox(width: 6),
                Flexible(child: Text(texto, style: Theme.of(context).textTheme.bodySmall)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _AvisoResultado extends StatelessWidget {
  const _AvisoResultado({required this.fichaje});
  final FichajeDto fichaje;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sinUbicacion = fichaje.entradaSinUbicacion || fichaje.salidaSinUbicacion == true;
    if (!fichaje.fueraDeZona && !sinUbicacion) return const SizedBox.shrink();
    return Card(
      elevation: 0,
      color: Colors.orange.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.orange.shade200)),
      child: ListTile(
        leading: Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800),
        title: Text(t.fichajeRegistrado),
        subtitle: Text(fichaje.fueraDeZona ? t.fichajeFueraDeZona : t.fichajeSinUbicacion),
      ),
    );
  }
}

class _FilaHistorial extends StatelessWidget {
  const _FilaHistorial(this.f);
  final FichajeDto f;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final fin = f.finUtc == null ? '' : '–${_hora(f.finUtc!)}';
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(top: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: cs.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          CircleAvatar(backgroundColor: cs.primaryContainer, foregroundColor: cs.onPrimaryContainer, child: const Icon(Icons.access_time_rounded)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${fechaHoraLocal(f.inicioUtc)}$fin', style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(f.turno, style: TextStyle(color: cs.onSurfaceVariant)),
              const SizedBox(height: 4),
              Text('${t.fichajeTrabajado(formatearMinutos(f.minutosTrabajados))} · ${t.fichajePausas(formatearMinutos(f.minutosPausa))}', style: Theme.of(context).textTheme.bodySmall),
              _UbicacionesFichaje(fichaje: f),
            ]),
          ),
          if (f.fueraDeZona) Icon(Icons.location_off_outlined, color: Colors.orange.shade800, semanticLabel: t.fichajeFueraDeZonaEtiqueta),
        ]),
      ),
    );
  }
}
