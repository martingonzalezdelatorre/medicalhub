import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../data/planificacion_repositorio.dart';

/// Semáforo de cobertura: verde = justo las plazas previstas, amarillo = faltan profesionales, rojo = hay más de los permitidos.
Color colorCobertura(BuildContext context, TurnoDto t) {
  final esquema = Theme.of(context).colorScheme;
  if (t.plazasTotales == 0) return esquema.outline;
  if (t.excedido) return esquema.error;
  if (t.plazasCubiertas >= t.plazasTotales) return Colors.green.shade600;
  return Colors.amber.shade700;
}

/// Semáforo de un día completo: el peor estado de sus turnos. Null si el día no tiene turnos.
Color? colorDia(BuildContext context, List<TurnoDto> delDia) {
  if (delDia.isEmpty) return null;
  final esquema = Theme.of(context).colorScheme;
  if (delDia.any((t) => t.excedido)) return esquema.error;
  if (delDia.any((t) => t.sinCubrir)) return Colors.amber.shade700;
  return Colors.green.shade600;
}

String franjaTurno(TurnoDto t) => '${t.inicioLocal}–${t.finLocal}${t.cruzaMedianoche ? ' (+1)' : ''}';

/// Iniciales (máximo dos) de un nombre completo para los avatares.
String inicialesDe(String nombre) {
  final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty) return '?';
  return partes.take(2).map((p) => p[0].toUpperCase()).join();
}

/// Lo que se arrastra en el calendario: un profesional (desde el panel) o una asignación existente (para cambiarla de turno).
class ArrastreProfesional {
  const ArrastreProfesional({required this.profesionalId, required this.nombre, this.asignacionOrigenId, this.necesidadOrigenId, this.turnoOrigenId, this.grupo = const []});

  /// Resto de profesionales seleccionados que se arrastran a la vez (asignación a varias personas).
  final List<ArrastreProfesional> grupo;
  final String profesionalId;
  final String nombre;
  final String? asignacionOrigenId;
  final String? necesidadOrigenId;
  final String? turnoOrigenId;
}

/// Ficha arrastrable con el nombre de un profesional.
class FichaProfesional extends StatelessWidget {
  const FichaProfesional({super.key, required this.datos, this.largaPulsacion = false, this.dense = false});
  final ArrastreProfesional datos;
  final bool largaPulsacion;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget ficha({bool fantasma = false}) => Material(
          color: Colors.transparent,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: dense ? 3 : 8),
            decoration: BoxDecoration(
              color: fantasma ? cs.primaryContainer : cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.drag_indicator, size: 14, color: cs.onSurfaceVariant),
              const SizedBox(width: 4),
              Flexible(child: Text(datos.nombre, style: Theme.of(context).textTheme.bodySmall, overflow: TextOverflow.ellipsis)),
            ]),
          ),
        );
    final feedback = Opacity(opacity: 0.9, child: ficha(fantasma: true));
    return largaPulsacion
        ? LongPressDraggable<ArrastreProfesional>(data: datos, feedback: feedback, childWhenDragging: Opacity(opacity: 0.4, child: ficha()), child: ficha())
        : Draggable<ArrastreProfesional>(data: datos, feedback: feedback, childWhenDragging: Opacity(opacity: 0.4, child: ficha()), child: ficha());
  }
}

class TarjetaTurno extends StatelessWidget {
  const TarjetaTurno({super.key, required this.turno, required this.alPulsar, this.mostrarNombres = false, this.compacta = false, this.alSoltar});

  /// Si se indica, la tarjeta acepta profesionales arrastrados.
  final Future<void> Function(ArrastreProfesional)? alSoltar;

  final TurnoDto turno;
  final VoidCallback alPulsar;
  final bool mostrarNombres;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final color = colorCobertura(context, turno);
    final nombres = [for (final n in turno.necesidades) ...n.asignaciones.map((a) => a.profesional)];
    final acepta = alSoltar != null;

    final tarjeta = compacta ? _compacta(context, t, color) : _completa(context, t, color, nombres, acepta);
    if (!acepta) return tarjeta;
    return DragTarget<ArrastreProfesional>(
      onWillAcceptWithDetails: (d) => d.data.turnoOrigenId != turno.id,
      onAcceptWithDetails: (d) => alSoltar!(d.data),
      builder: (context, candidatos, _) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: candidatos.isEmpty ? null : Border.all(color: Theme.of(context).colorScheme.primary, width: 2.5),
        ),
        child: tarjeta,
      ),
    );
  }

  Widget _insignia(AppLocalizations t, Color color) => Semantics(
        label: t.plazasCubiertasSemantica(turno.asignados, turno.plazasTotales),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
          child: Text('${turno.asignados}/${turno.plazasTotales}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
        ),
      );

  IconData get _icono => turno.esGuardia
      ? Icons.local_hospital_outlined
      : (turno.cruzaMedianoche ? Icons.nightlight_outlined : Icons.wb_sunny_outlined);

  /// Versión estrecha para las columnas de la cuadrícula semanal.
  Widget _compacta(BuildContext context, AppLocalizations t, Color color) {
    final tema = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 6),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(color.withValues(alpha: 0.06), tema.colorScheme.surface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: color.withValues(alpha: 0.22))),
      child: InkWell(
        onTap: alPulsar,
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 4))),
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 6, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(turno.tipoTurno, style: tema.textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              _insignia(t, color),
            ]),
            const SizedBox(height: 4),
            Text(franjaTurno(turno), style: tema.textTheme.bodySmall),
            Text(turno.servicio, style: tema.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (turno.especialidadYPuesto case final texto?)
              Text(texto, style: tema.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
            if (turno.sinCubrir && turno.plazasTotales > 0)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(t.faltanProfesionales(turno.plazasTotales - turno.plazasCubiertas), style: tema.textTheme.bodySmall?.copyWith(color: color)),
              ),
            if (turno.excedido)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(t.sobranProfesionales(turno.plazasExcedidas), style: tema.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600)),
              ),
          ]),
        ),
      ),
    );
  }

  /// Tarjeta visual para móvil, agenda y día: icono del tipo de turno, barra de cobertura y avatares de las plazas.
  Widget _completa(BuildContext context, AppLocalizations t, Color color, List<String> nombres, bool acepta) {
    final tema = Theme.of(context);
    final cs = tema.colorScheme;
    final progreso = turno.plazasTotales == 0 ? 0.0 : (turno.plazasCubiertas / turno.plazasTotales).clamp(0.0, 1.0);
    final arrastrables = mostrarNombres && acepta;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(color.withValues(alpha: 0.05), cs.surface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: color.withValues(alpha: 0.25))),
      child: InkWell(
        onTap: alPulsar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                child: Icon(_icono, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(turno.tipoTurno, style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(franjaTurno(turno), style: tema.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
                ]),
              ),
              const SizedBox(width: 8),
              _insignia(t, color),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Icon(Icons.place_outlined, size: 15, color: cs.onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(child: Text('${turno.especialidadYPuesto == null ? '' : '${turno.especialidadYPuesto} · '}${turno.servicio} · ${turno.centro}', style: tema.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
            if (turno.plazasTotales > 0) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: progreso, minHeight: 6, color: color, backgroundColor: color.withValues(alpha: 0.16)),
              ),
            ],
            if (arrastrables)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Wrap(spacing: 6, runSpacing: 4, children: [
                  for (final n in turno.necesidades)
                    for (final a in n.asignaciones)
                      FichaProfesional(
                        dense: true,
                        largaPulsacion: true,
                        datos: ArrastreProfesional(
                            profesionalId: a.profesionalId, nombre: a.profesional, asignacionOrigenId: a.id, necesidadOrigenId: n.id, turnoOrigenId: turno.id),
                      ),
                ]),
              )
            else if (turno.plazasTotales > 0 || nombres.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _Plazas(nombres: nombres, total: turno.plazasTotales, color: color, mostrarNombres: mostrarNombres),
              ),
            if (turno.sinCubrir && turno.plazasTotales > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  Icon(Icons.error_outline, size: 15, color: color),
                  const SizedBox(width: 4),
                  Expanded(child: Text(t.faltanProfesionales(turno.plazasTotales - turno.plazasCubiertas), style: tema.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600))),
                ]),
              ),
            if (turno.excedido)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  Icon(Icons.warning_amber_rounded, size: 15, color: color),
                  const SizedBox(width: 4),
                  Expanded(child: Text(t.sobranProfesionales(turno.plazasExcedidas), style: tema.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w700))),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Fila de plazas del turno: un avatar con iniciales por profesional asignado y un círculo vacío por cada plaza libre.
class _Plazas extends StatelessWidget {
  const _Plazas({required this.nombres, required this.total, required this.color, required this.mostrarNombres});

  final List<String> nombres;
  final int total;
  final Color color;
  final bool mostrarNombres;

  static const _maxAvatares = 5;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cs = tema.colorScheme;
    final visibles = nombres.take(_maxAvatares).toList();
    final restantes = nombres.length - visibles.length;
    final libres = (total - nombres.length).clamp(0, _maxAvatares - visibles.length);

    Widget circulo({required Widget hijo, required bool relleno}) => Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: relleno ? color.withValues(alpha: 0.18) : Colors.transparent,
            border: Border.all(color: relleno ? color.withValues(alpha: 0.5) : cs.outlineVariant, width: 1.4),
          ),
          child: hijo,
        );

    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Wrap(spacing: 5, runSpacing: 5, children: [
        for (final n in visibles)
          Tooltip(
            message: n,
            child: circulo(relleno: true, hijo: Text(inicialesDe(n), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color))),
          ),
        if (restantes > 0) circulo(relleno: true, hijo: Text('+$restantes', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color))),
        for (var i = 0; i < libres; i++) circulo(relleno: false, hijo: Icon(Icons.person_add_alt_outlined, size: 14, color: cs.outline)),
      ]),
      if (mostrarNombres && nombres.isNotEmpty) ...[
        const SizedBox(width: 10),
        Expanded(child: Text(nombres.join(', '), style: tema.textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis)),
      ],
    ]);
  }
}
