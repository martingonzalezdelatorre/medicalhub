import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_prueba.dart';

final _hoy = DateTime.now();
final _lunes = DateTime(_hoy.year, _hoy.month, _hoy.day - (_hoy.weekday - 1));
String _iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, dynamic> _tipo(String id, String nombre, String inicio, String fin, {bool urgencia = false}) => {
      'id': id, 'nombre': nombre, 'horaInicio': inicio, 'horaFin': fin, 'esGuardia': false, 'activo': true,
      'cruzaMedianoche': false, 'duracionHoras': 7.0, 'esUrgencia': urgencia,
    };

final _servicio = {
  'id': 's1', 'centroId': 'cen1', 'centroNombre': 'Hospital Norte', 'nombre': 'Quirófano', 'descripcion': null,
  'coordinadorUsuarioId': null, 'activo': true, 'categoriasAdmitidasIds': <String>[], 'competenciasRequeridasIds': <String>[],
  'tiposTurno': [_tipo('tm', 'Mañana', '08:00:00', '15:00:00'), _tipo('tu', 'Urgencias', '15:00:00', '22:00:00', urgencia: true)],
  'requisitos': <dynamic>[],
};

Map<String, dynamic> _turno(String id, String especialidad, String puesto, List<String> equipo) => {
      'id': id, 'fecha': _iso(_lunes), 'inicioLocal': '08:00', 'finLocal': '15:00', 'cruzaMedianoche': false, 'duracionHoras': 7.0,
      'centroId': 'cen1', 'centro': 'Hospital Norte', 'servicioId': 's1', 'servicio': 'Quirófano',
      'tipoTurnoId': 'tm', 'tipoTurno': 'Mañana', 'esGuardia': false,
      'necesidades': [
        {
          'id': 'n-$id', 'numeroPlazas': 3, 'categoriaProfesionalId': null, 'categoria': null,
          'asignaciones': [for (final n in equipo) {'id': '$id-$n', 'profesionalId': n, 'profesional': n, 'estado': 'Confirmada'}],
        },
      ],
      'plazasTotales': 3, 'plazasCubiertas': equipo.length,
      'puestoId': 'q-$id', 'puesto': puesto, 'especialidadId': 'e-$id', 'especialidad': especialidad, 'esUrgencia': false,
    };

ServidorFalso _servidor({List<String> roles = const ['AdministradorSociedad']}) => ServidorFalso((p) => switch ((p.method, p.path)) {
      (_, '/api/autenticacion/refrescar') => json(sesionJson(roles: roles)),
      ('GET', '/api/servicios') => json([_servicio]),
      ('GET', '/api/turnos') => json([
          _turno('t1', 'Traumatología', 'Quirófano 1', ['Ana García', 'Luis Pérez']),
          _turno('t2', 'Espalda', 'Quirófano 2', ['Eva Sanz', 'Juan Gil', 'Marta Ruiz']),
          _turno('t3', 'Mano', 'Quirófano 3', []),
        ]),
      ('GET', '/api/especialidades') => json([{'id': 'e1', 'nombre': 'Espalda', 'descripcion': null, 'activa': true}]),
      ('GET', '/api/servicios/s1/puestos') => json([{'id': 'q1', 'servicioId': 's1', 'nombre': 'Quirófano 1', 'tipo': 'Quirofano', 'activo': true}]),
      ('GET', '/api/servicios/s1/planilla-semanal') =>
        json([{'diaSemana': 1, 'tipoTurnoId': 'tm', 'especialidadId': 'e1', 'puestoId': 'q1'}]),
      ('PUT', '/api/servicios/s1/planilla-semanal') => json(<dynamic>[]),
      ('POST', '/api/servicios/s1/planilla-semanal/generar') => json({'creados': 3, 'omitidos': 1}),
      _ => json(problema(404, 'No encontrado'), 404),
    });

Future<ServidorFalso> _abrir(WidgetTester t, {List<String> roles = const ['AdministradorSociedad']}) async {
  final s = _servidor(roles: roles);
  await montarApp(t, s, tamano: const Size(1400, 900));
  await t.tap(find.text('Planilla').first);
  await t.pumpAndSettle();
  return s;
}

void main() {
  testWidgets('La planilla muestra especialidad, sala y equipo, y rellena la semana', (t) async {
    final s = await _abrir(t);
    for (final texto in ['Traumatología', 'Espalda', 'Mano', 'Quirófano 1 · 2/3', 'Marta Ruiz']) {
      expect(find.text(texto), findsOneWidget);
    }
    await t.tap(find.text('Rellenar desde la semana tipo'));
    await t.pumpAndSettle();
    expect(s.contar('POST', '/api/servicios/s1/planilla-semanal/generar'), 1);
    expect(find.textContaining('Turnos creados: 3'), findsOneWidget);
  });

  testWidgets('La semana tipo permite quitar y añadir casillas', (t) async {
    final s = await _abrir(t);
    await t.tap(find.text('Semana tipo'));
    await t.pumpAndSettle();
    expect(find.text('Espalda'), findsOneWidget);

    await t.tap(find.byIcon(Icons.close));
    await t.pumpAndSettle();
    final quitar = s.peticiones.lastWhere((p) => p.method == 'PUT');
    expect((quitar.data as Map)['lineas'], isEmpty);

    await t.tap(find.byKey(const ValueKey('anadir-1-tm')));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    final anadir = s.peticiones.lastWhere((p) => p.method == 'PUT');
    expect(((anadir.data as Map)['lineas'] as List).length, 2);
  });

  testWidgets('Quien solo consulta no puede editar', (t) async {
    await _abrir(t, roles: ['ResponsableCentro']);
    expect(find.text('Traumatología'), findsOneWidget);
    expect(find.text('Semana tipo'), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
  });
}
