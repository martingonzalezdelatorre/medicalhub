import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_prueba.dart';

Map<String, dynamic> _extra(String id, String estado, {String profesional = 'Elena Ruiz', String? motivoResolucion}) => {
      'id': id, 'profesionalId': 'p1', 'profesional': profesional, 'categoria': 'Enfermería', 'servicioId': 's1', 'servicio': 'Urgencias',
      'centro': 'Hospital Norte', 'fecha': '2026-12-08', 'inicioLocal': '15:00', 'finLocal': '21:00', 'cruzaMedianoche': false, 'horas': 6.0,
      'esMedioTurno': true, 'origen': 'Fichaje', 'estado': estado, 'motivo': 'Cubrir baja', 'motivoResolucion': motivoResolucion,
      'importePorHora': null, 'importe': null, 'fechaSolicitud': '2026-12-08T22:00:00+00:00',
    };

Map<String, dynamic> _fichaje(String id, String profesional, String centro, {String estado = 'EnCurso', bool? entradaFuera, bool? salidaFuera}) => {
      'id': id, 'profesionalId': 'p-$id', 'profesional': profesional, 'servicio': 'Urgencias', 'centro': centro, 'esTurnoExtra': false, 'estado': estado,
      'inicioUtc': DateTime.now().toUtc().subtract(const Duration(hours: 2)).toIso8601String(),
      'finUtc': estado == 'Cerrado' ? DateTime.now().toUtc().toIso8601String() : null,
      'entradaFueraDeZona': entradaFuera, 'salidaFueraDeZona': salidaFuera,
      'entradaLatitud': 40.4168, 'entradaLongitud': -3.7038, 'entradaPrecisionMetros': 8,
      'salidaLatitud': null, 'salidaLongitud': null, 'salidaPrecisionMetros': null,
      'centroLatitud': 40.4168, 'centroLongitud': -3.7038, 'centroRadioMetros': 200,
    };

void main() {
  group('Turnos extra', () {
    testWidgets('se aprueban los pendientes y el listado de solicitados muestra el estado de cada uno', (t) async {
      final llamadas = <String>[];
      final s = ServidorFalso((p) {
        llamadas.add('${p.method} ${p.path}');
        switch ((p.method, p.path)) {
          case (_, '/api/autenticacion/refrescar'):
            return json(sesionJson(roles: ['AdministradorSociedad']));
          case ('GET', '/api/turnos-extra'):
            final estado = p.queryParameters['estado'];
            if (estado == null || estado == 'Pendiente') return json([_extra('e1', 'Pendiente')]);
            if (estado == 'Aprobado') return json([_extra('e2', 'Aprobado', profesional: 'Luis Pérez')]);
            return json([_extra('e3', 'Rechazado', profesional: 'Ana Gil', motivoResolucion: 'Sin autorización previa')]);
          case ('POST', '/api/turnos-extra/e1/aprobar'):
            return json(_extra('e1', 'Aprobado'));
          default:
            return json(<dynamic>[]);
        }
      });
      await montarApp(t, s);
      await t.tap(find.text('Turnos extra').first);
      await t.pumpAndSettle();

      expect(find.text('Por aprobar · 1'), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Aprobar'));
      await t.pumpAndSettle();
      expect(llamadas, contains('POST /api/turnos-extra/e1/aprobar'));

      await t.tap(find.text('Solicitados'));
      await t.pumpAndSettle();
      expect(find.textContaining('Elena Ruiz'), findsOneWidget);
      expect(find.textContaining('Luis Pérez'), findsOneWidget);
      expect(find.textContaining('Sin autorización previa'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Aprobar'), findsNothing); // en el listado no hay acciones

      await t.tap(find.text('Rechazado').first); // el contador filtra
      await t.pumpAndSettle();
      expect(find.textContaining('Ana Gil'), findsOneWidget);
      expect(find.textContaining('Luis Pérez'), findsNothing);
    });

    testWidgets('en móvil no desborda', (t) async {
      final s = ServidorFalso((p) {
        switch ((p.method, p.path)) {
          case (_, '/api/autenticacion/refrescar'):
            return json(sesionJson(roles: ['AdministradorSociedad']));
          case ('GET', '/api/turnos-extra'):
            return json([_extra('e1', 'Pendiente')]);
          default:
            return json(<dynamic>[]);
        }
      });
      await montarApp(t, s, tamano: const Size(375, 812));
      await t.tap(find.byIcon(Icons.menu));
      await t.pumpAndSettle();
      await t.tap(find.text('Turnos extra').last);
      await t.pumpAndSettle();
      expect(find.textContaining('Elena Ruiz'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.text('Solicitados'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });

  group('Control horario', () {
    ServidorFalso servidor({List<String>? llamadas}) => ServidorFalso((p) {
          llamadas?.add('${p.method} ${p.path} ${p.queryParameters}');
          switch ((p.method, p.path)) {
            case (_, '/api/autenticacion/refrescar'):
              return json(sesionJson(roles: ['AdministradorSociedad']));
            case ('GET', '/api/fichajes'):
              return json([
                _fichaje('f1', 'Elena Ruiz', 'Hospital Norte', entradaFuera: false),
                _fichaje('f2', 'Luis Pérez', 'Hospital Norte', entradaFuera: true),
                _fichaje('f3', 'Ana Gil', 'Hospital Sur', estado: 'Cerrado', entradaFuera: false, salidaFuera: false),
              ]);
            default:
              return json(<dynamic>[]);
          }
        });

    testWidgets('verde para quien trabaja en el hospital y naranja para quien ficha fuera, agrupado por hospital', (t) async {
      await montarApp(t, servidor());
      await t.tap(find.text('Control horario').first);
      await t.pumpAndSettle();

      expect(find.text('Hospital Norte'), findsOneWidget); // cabecera de grupo
      expect(find.text('Hospital Sur'), findsOneWidget);
      expect(find.text('Trabajando'), findsNWidgets(2)); // resumen + tarjeta de Elena
      expect(find.text('Fuera de jornada'), findsNWidgets(2)); // resumen + tarjeta de Luis
      expect(find.text('Jornada completada'), findsOneWidget);

      // el filtro del resumen deja solo los de fuera de jornada
      await t.tap(find.widgetWithText(InkWell, 'Fuera de jornada').first);
      await t.pumpAndSettle();
      expect(find.text('Luis Pérez'), findsOneWidget);
      expect(find.text('Elena Ruiz'), findsNothing);
    });

    testWidgets('elegir un hospital lo envía a la API y en móvil no desborda', (t) async {
      final llamadas = <String>[];
      await montarApp(t, servidor(llamadas: llamadas), tamano: const Size(375, 812));
      await t.tap(find.byIcon(Icons.menu));
      await t.pumpAndSettle();
      await t.tap(find.text('Control horario').last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(llamadas.where((l) => l.contains('/api/fichajes ')).last, isNot(contains('centroId')));
    });
  });
}
