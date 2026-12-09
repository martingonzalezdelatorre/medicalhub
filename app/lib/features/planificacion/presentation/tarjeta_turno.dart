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

String franjaTurno(TurnoDto t) => '${t.inicioLocal}–${t.finLocal}${t.cruzaMedianoche ? ' (+1)' : ''}';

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

  /// Si se indica, la tarjeta acepta profesionales arrastrados (solo cuadrantes en borrador).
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
    final acepta = alSoltar != null && turno.editable;

    final tarjeta = _tarjeta(context, t, color, nombres, acepta);
    if (!acepta) return tarjeta;
    return DragTarget<ArrastreProfesional>(
      onWillAcceptWithDetails: (d) => d.data.turnoOrigenId != turno.id,
      onAcceptWithDetails: (d) => alSoltar!(d.data),
      builder: (context, candidatos, _) => DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: candidatos.isEmpty ? null : Border.all(color: Theme.of(context).colorScheme.primary, width: 2.5),
        ),
        child: tarjeta,
      ),
    );
  }

  Widget _tarjeta(BuildContext context, AppLocalizations t, Color color, List<String> nombres, bool acepta) {
    final insignia = Semantics(
      label: t.plazasCubiertasSemantica(turno.asignados, turno.plazasTotales),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
        child: Text('${turno.asignados}/${turno.plazasTotales}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
      ),
    );
    return Card(
      margin: EdgeInsets.only(top: compacta ? 6 : 0, bottom: compacta ? 0 : 10),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(color.withValues(alpha: 0.06), Theme.of(context).colorScheme.surface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: color.withValues(alpha: 0.22))),
      child: InkWell(
        onTap: alPulsar,
        child: Container(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: color, width: 4))),
          padding: EdgeInsets.fromLTRB(compacta ? 10 : 16, compacta ? 10 : 14, compacta ? 10 : 16, compacta ? 10 : 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (compacta)
              Wrap(spacing: 6, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(turno.tipoTurno, style: Theme.of(context).textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                insignia,
              ])
            else
              Row(children: [
                if (turno.esGuardia) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.nightlight_outlined, size: 16)),
                Expanded(
                  child: Text('${turno.tipoTurno} · ${franjaTurno(turno)}',
                      style: Theme.of(context).textTheme.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 4),
                insignia,
              ]),
            SizedBox(height: compacta ? 4 : 6),
            if (compacta) Text(franjaTurno(turno), style: Theme.of(context).textTheme.bodySmall),
            Text(compacta ? turno.servicio : '${turno.servicio} · ${turno.centro}', style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (mostrarNombres && acepta)
              Padding(
                padding: const EdgeInsets.only(top: 6),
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
            else if (mostrarNombres && nombres.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(nombres.join(', '), style: Theme.of(context).textTheme.bodySmall, maxLines: 3, overflow: TextOverflow.ellipsis),
              ),
            if (turno.sinCubrir && turno.plazasTotales > 0)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(t.faltanProfesionales(turno.plazasTotales - turno.plazasCubiertas),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color)),
              ),
            if (turno.excedido)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(t.sobranProfesionales(turno.plazasExcedidas),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600)),
              ),
          ]),
        ),
      ),
    );
  }
}
