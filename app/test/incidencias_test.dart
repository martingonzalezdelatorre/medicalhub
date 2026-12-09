import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_prueba.dart';

Map<String, dynamic> _incidencia({String estado = 'Abierta'}) => {
      'id': 'i1', 'fecha': '2026-12-09', 'tipo': 'Retraso', 'estado': estado, 'profesionalId': 'p1', 'profesional': 'Elena Ruiz',
      'turnoId': null, 'turno': 'Mañana · Quirófano', 'descripcion': 'Llega 20 minutos tarde', 'registradaPor': 'Ana García',
      'fechaRegistro': '2026-12-09T08:00:00+00:00', 'resolucion': null, 'fechaResolucion': null,
    };

void main() {
  testWidgets('la planificación ve las incidencias abiertas y puede resolverlas', (t) async {
    final llamadas = <String>[];
    final s = ServidorFalso((p) {
      llamadas.add('${p.method} ${p.path}');
      switch ((p.method, p.path)) {
        case (_, '/api/autenticacion/refrescar'):
          return json(sesionJson(roles: ['CoordinadorMedico']));
        case ('GET', '/api/incidencias'):
          return json([_incidencia()]);
        case ('POST', '/api/incidencias/i1/resolver'):
          return json(_incidencia(estado: 'Resuelta'));
        default:
          return json(<dynamic>[]);
      }
    });
    await montarApp(t, s);
    await t.tap(find.text('Incidencias').first);
    await t.pumpAndSettle();

    expect(find.textContaining('Retraso'), findsWidgets);
    expect(find.text('Llega 20 minutos tarde'), findsOneWidget);
    await t.tap(find.widgetWithText(OutlinedButton, 'Resolver'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Resolver'));
    await t.pumpAndSettle();
    expect(llamadas, contains('POST /api/incidencias/i1/resolver'));
  });

  testWidgets('el profesional registra una incidencia propia', (t) async {
    final cuerpos = <Object?>[];
    final s = ServidorFalso((p) {
      switch ((p.method, p.path)) {
        case (_, '/api/autenticacion/refrescar'):
          return json(sesionJson(roles: ['ProfesionalSanitario']));
        case ('POST', '/api/incidencias'):
          cuerpos.add(p.data);
          return json(_incidencia(), 201);
        default:
          return json(<dynamic>[]);
      }
    });
    await montarApp(t, s);
    await t.tap(find.text('Incidencias').first);
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Registrar incidencia'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'Tráfico');
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Registrar incidencia').last);
    await t.pumpAndSettle();

    expect(cuerpos, hasLength(1));
    expect((cuerpos.single as Map)['descripcion'], 'Tráfico');
    expect((cuerpos.single as Map)['tipo'], 'Retraso');
  });
}
