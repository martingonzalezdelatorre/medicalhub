import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_prueba.dart';

Map<String, dynamic> _cambio(String estado, {bool soySolicitante = false, bool soyCompanero = false}) => {
      'id': 'c1', 'estado': estado, 'solicitanteId': 'p1', 'solicitante': 'Elena Ruiz', 'companeroId': 'p2', 'companero': 'Luis Pérez',
      'asignacionOrigenId': 'a1', 'fechaOrigen': '2026-12-15', 'turnoOrigen': '15/12/2026 · Mañana 08:00–15:00 · Quirófano (Hospital Norte)',
      'asignacionDestinoId': null, 'fechaDestino': null, 'turnoDestino': null, 'motivo': 'Cita médica', 'fechaSolicitud': '2026-12-09T10:00:00+00:00',
      'motivoRespuesta': null, 'motivoDecision': null, 'aprobadoAutomaticamente': false, 'soySolicitante': soySolicitante, 'soyCompanero': soyCompanero,
    };

void main() {
  testWidgets('el compañero ve la propuesta y la acepta', (t) async {
    final llamadas = <String>[];
    final s = ServidorFalso((p) {
      llamadas.add('${p.method} ${p.path}');
      switch ((p.method, p.path)) {
        case (_, '/api/autenticacion/refrescar'):
          return json(sesionJson(roles: ['ProfesionalSanitario']));
        case ('GET', '/api/mis-cambios-turno'):
          return json([_cambio('PendienteCompanero', soyCompanero: true)]);
        case ('POST', '/api/cambios-turno/c1/aceptar'):
          return json(_cambio('PendienteAutorizacion', soyCompanero: true));
        default:
          return json(<dynamic>[]);
      }
    });
    await montarApp(t, s);
    await t.tap(find.text('Cambios de turno').first);
    await t.pumpAndSettle();

    expect(find.textContaining('Elena Ruiz → Luis Pérez'), findsOneWidget);
    expect(find.text('Espera al compañero'), findsOneWidget);
    await t.tap(find.text('Aceptar'));
    await t.pumpAndSettle();
    expect(llamadas, contains('POST /api/cambios-turno/c1/aceptar'));
  });

  testWidgets('la planificación ve lo pendiente de autorizar y puede aprobarlo', (t) async {
    final llamadas = <String>[];
    final s = ServidorFalso((p) {
      llamadas.add('${p.method} ${p.path}');
      switch ((p.method, p.path)) {
        case (_, '/api/autenticacion/refrescar'):
          return json(sesionJson(roles: ['CoordinadorMedico']));
        case ('GET', '/api/cambios-turno'):
          return json([_cambio('PendienteAutorizacion')]);
        case ('POST', '/api/cambios-turno/c1/aprobar'):
          return json(_cambio('Aprobado'));
        default:
          return json(<dynamic>[]);
      }
    });
    await montarApp(t, s);
    await t.tap(find.text('Cambios de turno').first);
    await t.pumpAndSettle();

    expect(find.text('Pendientes de autorizar'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Aprobar'));
    await t.pumpAndSettle();
    expect(llamadas, contains('POST /api/cambios-turno/c1/aprobar'));
  });
}
