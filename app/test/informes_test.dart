import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas_prueba.dart';

Map<String, dynamic> _fila(String nombre, {int turnos = 2, int plan = 1020, int noc = 480, int reg = 1, int reales = 630, int ajustes = -30, int efectivas = 600}) => {
      'profesionalId': 'p1', 'profesional': nombre, 'turnos': turnos, 'guardias': 0, 'planificadasMin': plan, 'nocturnasPlanMin': noc, 'turnosRegistrados': reg,
      'realesMin': reales, 'nocturnasRealMin': 480, 'ajustesMin': ajustes, 'efectivasMin': efectivas,
      // Desglose por clase de horas (valores distintos entre sí para poder identificar cada celda)
      'ordinariasPlanMin': 2400, 'guardiasPlanMin': 600, 'extraordinariasPlanMin': 150,
      'ordinariasEfectivasMin': 1500, 'guardiasEfectivasMin': 180, 'extraordinariasEfectivasMin': 330, 'turnosExtra': 2, 'turnosExtraMin': 270,
    };

Map<String, dynamic> _filaCostes(String servicio, String centro, int profesionales, int minutos, double turnos, double extras, int sinTarifa, double porHora) => {
      'servicioId': servicio == 'Total' ? '00000000-0000-0000-0000-000000000000' : 's-$servicio', 'servicio': servicio, 'centro': centro, 'profesionales': profesionales,
      'minutos': minutos, 'costeTurnos': turnos, 'costeTurnosExtra': extras, 'sinTarifa': sinTarifa, 'costeTotal': turnos + extras, 'costePorHora': porHora,
    };

Map<String, dynamic> _filaRetrib(String nombre, String categoria, int turnos, int minutos, {double? turnosImp, double? extras, double? salario, int sinTarifa = 0, double? total}) => {
      'profesionalId': 'id-$nombre', 'profesional': nombre, 'categoria': categoria, 'turnos': turnos, 'minutos': minutos,
      'importeTurnos': turnosImp, 'importeTurnosExtra': extras, 'salarioMensual': salario, 'sinTarifa': sinTarifa, 'total': total,
    };

Map<String, dynamic> _totRetrib(int profesionales, int turnos, int minutos, double turnosImp, double extras, double salarios, double total, {int sinTarifa = 0, int sinSalario = 0}) => {
      'profesionales': profesionales, 'turnos': turnos, 'minutos': minutos, 'importeTurnos': turnosImp, 'importeTurnosExtra': extras, 'salarios': salarios,
      'sinTarifa': sinTarifa, 'sinSalario': sinSalario, 'total': total,
    };

Map<String, dynamic> _grupoRetrib(String? grupo, String nombre, List<Map<String, dynamic>> filas, Map<String, dynamic> totales) =>
    {'grupo': grupo, 'nombre': nombre, 'filas': filas, 'totales': totales};

/// Autónomos (médicos Ana y Bea, enfermera Rosa), contratados (médicos Luis con salario y Hugo sin él) y una médica sin clasificar.
Map<String, dynamic> _informeRetribuciones() => {
      'desde': '2026-10-01', 'hasta': '2026-10-31',
      'bloques': [
        {
          'regimen': 'Autonomo', 'nombre': 'Autónomos', 'totales': _totRetrib(3, 4, 1620, 1050.02, 80, 0, 1130.02, sinTarifa: 1),
          'grupos': [
            _grupoRetrib('Medico', 'Médicos', [
              _filaRetrib('Ana Pons', 'Adjunto', 2, 840, turnosImp: 600.02, extras: 80, total: 680.02),
              _filaRetrib('Bea Ríos', 'Adjunto', 1, 420, turnosImp: 300, extras: 0, total: 300),
            ], _totRetrib(2, 3, 1260, 900.02, 80, 0, 980.02)),
            _grupoRetrib('Enfermeria', 'Enfermeras', [
              _filaRetrib('Rosa Gil', 'Enfermera', 1, 360, turnosImp: 150, extras: 0, sinTarifa: 1, total: 150),
            ], _totRetrib(1, 1, 360, 150, 0, 0, 150, sinTarifa: 1)),
          ],
        },
        {
          'regimen': 'Contratado', 'nombre': 'Contratados', 'totales': _totRetrib(2, 1, 420, 0, 0, 2500.5, 2500.5, sinSalario: 1),
          'grupos': [
            _grupoRetrib('Medico', 'Médicos', [
              _filaRetrib('Luis Mora', 'Adjunto', 1, 420, extras: 0, salario: 2500.5, total: 2500.5),
              _filaRetrib('Hugo Sanz', 'Adjunto', 0, 0, extras: 0),
            ], _totRetrib(2, 1, 420, 0, 0, 2500.5, 2500.5, sinSalario: 1)),
          ],
        },
        {
          'regimen': null, 'nombre': 'Sin clasificar', 'totales': _totRetrib(1, 1, 480, 0, 0, 0, 0),
          'grupos': [
            _grupoRetrib('Medico', 'Médicos', [_filaRetrib('Sara Vera', 'Adjunto', 1, 480)], _totRetrib(1, 1, 480, 0, 0, 0, 0)),
          ],
        },
      ],
      'total': _totRetrib(6, 6, 2520, 1050.02, 80, 2500.5, 3630.52, sinTarifa: 1, sinSalario: 1),
    };

Map<String, dynamic> _linea({bool registrada = false}) => {
      'asignacionId': 'a1', 'profesionalId': 'p1', 'profesional': 'Marta Gil', 'fecha': '2026-10-05', 'turno': 'Noche 22:00–08:00', 'servicio': 'Quirófano',
      'centro': 'Hospital Norte', 'esGuardia': false, 'inicioUtc': '2026-10-05T20:00:00+00:00', 'finUtc': '2026-10-06T06:00:00+00:00', 'planificadasMin': 600,
      'nocturnasPlanMin': 480, 'registroId': registrada ? 'r1' : null, 'inicioRealUtc': null, 'finRealUtc': null, 'realesMin': registrada ? 630 : null,
      'nocturnasRealMin': registrada ? 480 : null, 'ajustesMin': registrada ? -30 : 0, 'efectivasMin': registrada ? 600 : null,
      'ajustes': registrada ? [{'minutos': -30, 'motivo': 'Retraso de la relevista', 'usuario': 'Admin Sociedad', 'fecha': '2026-10-06T08:00:00+00:00'}] : <dynamic>[],
    };

Map<String, dynamic> _dashGestion({bool pendientes = true}) => {
      'gestion': {
        'desde': '2026-10-23', 'hasta': '2026-11-05', 'plazasTotales': 40, 'plazasCubiertas': 30,
        'proximosSinCubrir': [
          {'turnoId': 't1', 'fecha': '2026-10-25', 'turno': 'Noche 22:00–08:00', 'servicio': 'Quirófano', 'centro': 'Hospital Norte', 'plazasLibres': 1}
        ],
        'pendientes': pendientes
            ? {'vacantesAbiertas': 3, 'ausenciasSolicitadas': 2, 'ofertasPorAprobar': 1, 'disponibilidadesPendientes': 0}
            : null,
        'semaforo': {'verde': 11, 'amarillo': 12, 'rojo': 13},
        'atencion': [
          {
            'turnoId': 't9', 'fecha': '2026-10-27', 'turno': 'Mañana 08:00–15:00', 'servicio': 'Urgencias', 'centro': 'Hospital Sur',
            'estado': 'Rojo', 'detalle': 'Anestesiología 5/4 · Enfermería 3/3',
          },
          {
            'turnoId': 't8', 'fecha': '2026-10-28', 'turno': 'Tarde 15:00–22:00', 'servicio': 'Urgencias', 'centro': 'Hospital Sur',
            'estado': 'Amarillo', 'detalle': 'Anestesiología 3/4 · Enfermería 3/3',
          },
        ],
      },
      'profesional': null,
    };

final _dashProfesional = {
  'gestion': null,
  'profesional': {
    'proximosTurnos': [
      {'asignacionId': 'a1', 'fecha': '2026-10-26', 'turno': 'Mañana 08:00–15:00', 'servicio': 'Quirófano', 'centro': 'Hospital Norte'}
    ],
    'horasPlanificadasMesMin': 1260, 'ofertasPendientes': 1, 'ausenciasSolicitadas': 0,
  },
};

class _Servidor {
  _Servidor({this.roles = const ['AdministradorSociedad'], Map<String, dynamic>? dashboard}) : dashboard = dashboard ?? _dashGestion();
  final List<String> roles;
  final Map<String, dynamic> dashboard;
  final peticiones = <RequestOptions>[];
  bool registrada = false;

  late final ServidorFalso falso = ServidorFalso((p) {
    peticiones.add(p);
    switch ((p.method, p.path)) {
      case (_, '/api/autenticacion/refrescar'):
        return json(sesionJson(roles: roles));
      case ('GET', '/api/dashboard'):
        return json(dashboard);
      case ('GET', '/api/servicios'):
        return json([]);
      case ('GET', '/api/informes/horas'):
        return json({'filas': [_fila('Marta Gil')], 'total': _fila('Total')});
      case ('GET', '/api/informes/cobertura'):
        return json({
          'filas': [
            {'servicioId': 's1', 'servicio': 'Quirófano', 'centro': 'Hospital Norte', 'plazas': 21, 'cubiertas': 19, 'libres': 2, 'porcentajeCobertura': 90.5, 'vacantesAbiertas': 1}
          ],
          'total': {'servicioId': '00000000-0000-0000-0000-000000000000', 'servicio': 'Total', 'centro': '', 'plazas': 21, 'cubiertas': 19, 'libres': 2, 'porcentajeCobertura': 90.5, 'vacantesAbiertas': 1},
        });
      case ('GET', '/api/informes/costes'):
        return json({
          'filas': [
            _filaCostes('Quirófano', 'Hospital Norte', 2, 990, 600.02, 80, 0, 41.20),
            _filaCostes('Urgencias', 'Hospital Sur', 1, 420, 300, 0, 1, 42.86),
          ],
          // Un profesional trabaja en los dos servicios: 2 + 1 filas, pero 2 en el total
          'total': _filaCostes('Total', '', 2, 1410, 900.02, 80, 1, 41.70),
        });
      case ('GET', '/api/informes/retribuciones'):
        return json(_informeRetribuciones());
      case ('GET', '/api/informes/costes.csv'):
        return ResponseBody.fromBytes([0xEF, 0xBB, 0xBF, 0x41], 200, headers: {Headers.contentTypeHeader: ['text/csv']});
      case ('GET', '/api/horas'):
        return json([_linea(registrada: registrada)]);
      case ('PUT', '/api/asignaciones/a1/horas'):
        registrada = true;
        return json(_linea(registrada: true));
      case ('POST', '/api/asignaciones/a1/horas/ajustes'):
        return json(_linea(registrada: true), 201);
      case ('GET', '/api/informes/horas.csv'):
        return ResponseBody.fromBytes([0xEF, 0xBB, 0xBF, 0x41], 200, headers: {Headers.contentTypeHeader: ['text/csv']});
      default:
        return json(problema(404, 'No encontrado'), 404);
    }
  });
}

void main() {
  group('Panel de inicio', () {
    testWidgets('la coordinación ve cobertura, pendientes y turnos sin cubrir', (t) async {
      await montarApp(t, _Servidor().falso);
      expect(find.text('Cobertura de los próximos 14 días'), findsOneWidget);
      expect(find.text('30 de 40 plazas cubiertas'), findsOneWidget);
      expect(find.text('Vacantes abiertas'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Próximos turnos sin cubrir'), findsOneWidget);
      expect(find.textContaining('25/10/2026 · Noche 22:00–08:00'), findsOneWidget);
      expect(find.text('1 libre(s)'), findsOneWidget);
    });

    testWidgets('el semáforo muestra cuántos turnos están en su tope, faltos de gente o pasados, y cuáles revisar', (t) async {
      await t.binding.setSurfaceSize(const Size(1000, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await montarApp(t, _Servidor().falso);
      expect(find.text('Cobertura por turno'), findsOneWidget);
      expect(find.text('En su tope'), findsOneWidget);
      expect(find.text('Faltan profesionales'), findsOneWidget);
      expect(find.text('Pasados del tope'), findsOneWidget);
      expect(find.text('Turnos que requieren atención'), findsOneWidget);
      expect(find.textContaining('Anestesiología 5/4'), findsOneWidget);
      expect(find.textContaining('Anestesiología 3/4'), findsOneWidget);
    });

    testWidgets('el responsable de centro ve la cobertura pero no los pendientes de gestión', (t) async {
      await montarApp(t, _Servidor(roles: ['ResponsableCentro'], dashboard: _dashGestion(pendientes: false)).falso);
      expect(find.text('Cobertura de los próximos 14 días'), findsOneWidget);
      expect(find.text('Vacantes abiertas'), findsNothing);
    });

    testWidgets('el profesional ve sus próximos turnos y sus horas del mes', (t) async {
      await montarApp(t, _Servidor(roles: ['ProfesionalSanitario'], dashboard: _dashProfesional).falso);
      expect(find.text('Mis próximos turnos'), findsOneWidget);
      expect(find.textContaining('26/10/2026 · Mañana 08:00–15:00'), findsOneWidget);
      expect(find.text('21 h'), findsOneWidget);     // 1260 min
      expect(find.text('Cobertura de los próximos 14 días'), findsNothing);
    });

    testWidgets('si el panel falla la pantalla de inicio sigue mostrando el perfil', (t) async {
      final s = ServidorFalso((p) => p.path == '/api/autenticacion/refrescar' ? json(sesionJson()) : json(problema(500, 'Error'), 500));
      await montarApp(t, s);
      expect(find.textContaining('Ana García'), findsWidgets);
      expect(find.text('Cobertura de los próximos 14 días'), findsNothing);
    });
  });

  group('Informes', () {
    Future<void> abrir(WidgetTester t, _Servidor s) async {
      await montarApp(t, s.falso);
      await t.tap(find.text('Informes').first);
      await t.pumpAndSettle();
    }

    testWidgets('el informe de horas muestra planificadas, registradas, ajustes y total, y envía el periodo', (t) async {
      final s = _Servidor();
      await abrir(t, s);
      expect(find.text('Marta Gil'), findsNWidgets(2));  // en la tabla de horas y en la de desglose
      expect(find.text('17 h'), findsWidgets);          // planificadas 1020 min
      expect(find.text('8 h'), findsWidgets);           // nocturnas 480 min
      expect(find.text('10 h'), findsWidgets);          // efectivas 600 min
      expect(find.text('Total'), findsNWidgets(2));
      final peticion = s.peticiones.firstWhere((p) => p.path == '/api/informes/horas');
      expect(peticion.queryParameters['desde'], matches(RegExp(r'^\d{4}-\d{2}-01$')));
      expect(peticion.queryParameters.containsKey('servicioId'), isFalse);
    });

    testWidgets('el informe de horas desglosa ordinarias, guardias y extraordinarias (incluidos los turnos extra aprobados)', (t) async {
      await t.binding.setSurfaceSize(const Size(1600, 1200));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await abrir(t, _Servidor());
      expect(find.text('Ordinarias, guardias y extraordinarias'), findsOneWidget);
      for (final columna in ['Ordinarias plan.', 'Guardias plan.', 'Extraord. plan.', 'Ordinarias efect.', 'Guardias efect.', 'Extraord. efect.', 'Turnos extra aprobados']) {
        expect(find.text(columna), findsOneWidget);
      }
      // Fila de Marta y fila de total (mismos valores en el servidor falso): cada importe aparece una vez por fila
      expect(find.text('40 h'), findsNWidgets(2));           // ordinarias planificadas 2400 min
      expect(find.text('2 h 30 min'), findsNWidgets(2));     // extraordinarias planificadas 150 min
      expect(find.text('25 h'), findsNWidgets(2));           // ordinarias efectivas 1500 min
      expect(find.text('3 h'), findsNWidgets(2));            // guardias efectivas 180 min
      expect(find.text('5 h 30 min'), findsNWidgets(2));     // extraordinarias efectivas 330 min = 60 de turnos + 270 de turnos extra
      expect(find.text('2 (4 h 30 min)'), findsNWidgets(2)); // turnos extra aprobados y sus horas
    });

    testWidgets('el informe de cobertura muestra el porcentaje con coma decimal', (t) async {
      await abrir(t, _Servidor());
      // La pestaña del informe (el menú lateral también tiene una entrada «Cobertura»).
      await t.tap(find.descendant(of: find.byType(TabBar), matching: find.text('Cobertura')));
      await t.pumpAndSettle();
      expect(find.text('Quirófano'), findsOneWidget);
      expect(find.text('90,5 %'), findsWidgets);
    });

    testWidgets('el administrador general ve la pestaña de costes por servicio con importes en euros y puede exportarla', (t) async {
      await t.binding.setSurfaceSize(const Size(1400, 900));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final s = _Servidor();
      await abrir(t, s);
      await t.tap(find.descendant(of: find.byType(TabBar), matching: find.text('Costes')));
      await t.pumpAndSettle();
      expect(find.text('Quirófano'), findsOneWidget);
      expect(find.text('Hospital Norte'), findsOneWidget);
      expect(find.text('Urgencias'), findsOneWidget);
      expect(find.text('Hospital Sur'), findsOneWidget);
      expect(find.text('16 h 30 min'), findsOneWidget);          // 990 min
      expect(find.textContaining('600,02'), findsOneWidget);      // coste de turnos de Quirófano
      expect(find.textContaining('680,02'), findsOneWidget);      // total de Quirófano = turnos + extras
      expect(find.textContaining('980,02'), findsOneWidget);      // total general
      expect(find.textContaining('41,20'), findsOneWidget);       // €/hora de Quirófano
      expect(find.textContaining('una sola vez en el total'), findsOneWidget);
      expect(s.peticiones.firstWhere((p) => p.path == '/api/informes/costes').queryParameters['desde'], matches(RegExp(r'^\d{4}-\d{2}-01$')));

      await t.tap(find.text('Exportar CSV'));
      await t.pumpAndSettle();
      expect(s.peticiones.any((p) => p.path == '/api/informes/costes.csv'), isTrue);
    });

    testWidgets('la coordinación y el responsable de centro no ven la pestaña de costes ni la piden al servidor', (t) async {
      for (final rol in ['CoordinadorMedico', 'ResponsableCentro']) {
        final s = _Servidor(roles: [rol]);
        await abrir(t, s);
        expect(find.descendant(of: find.byType(TabBar), matching: find.text('Costes')), findsNothing, reason: rol);
        expect(s.peticiones.any((p) => p.path.startsWith('/api/informes/costes')), isFalse, reason: rol);
        expect(find.descendant(of: find.byType(TabBar), matching: find.text('Retribuciones')), findsNothing, reason: rol);
        expect(s.peticiones.any((p) => p.path.startsWith('/api/informes/retribuciones')), isFalse, reason: rol);
      }
    });

    testWidgets('las retribuciones salen con los autónomos primero y después los contratados, y en cada bloque médicos, enfermeras y celadores', (t) async {
      await t.binding.setSurfaceSize(const Size(1400, 3000)); // alto: la lista es perezosa y hay que construirla entera para medir posiciones
      addTearDown(() => t.binding.setSurfaceSize(null));
      final s = _Servidor();
      await abrir(t, s);
      await t.tap(find.descendant(of: find.byType(TabBar), matching: find.text('Retribuciones')));
      await t.pumpAndSettle();

      // Orden de los títulos de bloque y de grupo, de arriba abajo
      const titulos = ['Autónomos · 3', 'Médicos (2)', 'Enfermeras (1)', 'Contratados · 2', 'Sin clasificar · 1', 'Médicos (1)'];
      final encontrados = <(double, String)>[];
      for (final e in find.byType(Text).evaluate()) {
        final texto = (e.widget as Text).data;
        if (texto != null && titulos.contains(texto)) encontrados.add((t.getTopLeft(find.byWidget(e.widget)).dy, texto));
      }
      encontrados.sort((a, b) => a.$1.compareTo(b.$1));
      expect(encontrados.map((e) => e.$2).toList(),
          ['Autónomos · 3', 'Médicos (2)', 'Enfermeras (1)', 'Contratados · 2', 'Médicos (2)', 'Sin clasificar · 1', 'Médicos (1)']);

      expect(s.peticiones.firstWhere((p) => p.path == '/api/informes/retribuciones').queryParameters['desde'], matches(RegExp(r'^\d{4}-\d{2}-01$')));
    });

    testWidgets('los autónomos se muestran con el importe de sus turnos y los contratados con su salario mensual', (t) async {
      await t.binding.setSurfaceSize(const Size(1400, 3000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await abrir(t, _Servidor());
      await t.tap(find.descendant(of: find.byType(TabBar), matching: find.text('Retribuciones')));
      await t.pumpAndSettle();

      expect(find.text('Importe turnos'), findsNWidgets(2));            // una tabla por grupo de autónomos
      expect(find.text('Salario bruto mensual'), findsOneWidget);       // solo los contratados
      expect(find.textContaining('600,02'), findsWidgets);               // turnos de Ana
      expect(find.textContaining('680,02'), findsOneWidget);             // total de Ana: turnos + extras
      expect(find.textContaining('500,50'), findsWidgets);               // salario de Luis (con o sin separador de millares)
      expect(find.text('14 h'), findsOneWidget);                         // 840 min de Ana
      expect(find.textContaining('630,52'), findsOneWidget);             // total general
    });

    testWidgets('avisa de los contratados sin salario, de los turnos sin tarifa y de los profesionales sin clasificar', (t) async {
      await t.binding.setSurfaceSize(const Size(1400, 3000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await abrir(t, _Servidor());
      await t.tap(find.descendant(of: find.byType(TabBar), matching: find.text('Retribuciones')));
      await t.pumpAndSettle();

      expect(find.text('1 contratado sin salario informado'), findsOneWidget);
      expect(find.text('1 turno sin tarifa (cuenta 0 €)'), findsOneWidget);
      expect(find.textContaining('no tienen régimen'), findsOneWidget);
      expect(find.text('Sara Vera'), findsOneWidget);
      expect(find.text('Hugo Sanz'), findsOneWidget);                    // un contratado sin salario sigue apareciendo
      expect(find.textContaining('no depende del filtro de servicio'), findsOneWidget);
    });

    testWidgets('el gestor registra horas desde el registro y la API recibe instantes UTC', (t) async {
      final s = _Servidor();
      await abrir(t, s);
      await t.tap(find.text('Registro de horas'));
      await t.pumpAndSettle();
      expect(find.text('Sin registrar'), findsOneWidget);

      await t.tap(find.text('Registrar horas').first);
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await t.pumpAndSettle();
      final put = s.peticiones.singleWhere((p) => p.method == 'PUT' && p.path == '/api/asignaciones/a1/horas');
      expect((put.data as Map)['inicioUtc'], '2026-10-05T20:00:00.000Z');
      expect((put.data as Map)['finUtc'], '2026-10-06T06:00:00.000Z');
    });

    testWidgets('el ajuste exige minutos y un motivo de al menos 10 caracteres', (t) async {
      final s = _Servidor()..registrada = true;
      await abrir(t, s);
      await t.tap(find.text('Registro de horas'));
      await t.pumpAndSettle();
      expect(find.textContaining('Retraso de la relevista'), findsOneWidget);

      await t.tap(find.text('Ajustar').first);
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextField, 'Minutos (+/−)'), '-30');
      await t.enterText(find.widgetWithText(TextField, 'Motivo (mínimo 10 caracteres)'), 'corto');
      await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await t.pumpAndSettle();
      expect(find.textContaining('un motivo de al menos 10 caracteres'), findsOneWidget);
      expect(s.peticiones.any((p) => p.path.endsWith('/ajustes')), isFalse);

      await t.enterText(find.widgetWithText(TextField, 'Motivo (mínimo 10 caracteres)'), 'Se descuenta el retraso de la relevista');
      await t.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await t.pumpAndSettle();
      final post = s.peticiones.singleWhere((p) => p.path == '/api/asignaciones/a1/horas/ajustes');
      expect((post.data as Map)['minutos'], -30);
    });

    testWidgets('el responsable de centro consulta pero no exporta ni registra; el profesional no ve la sección', (t) async {
      final s = _Servidor(roles: ['ResponsableCentro']);
      await abrir(t, s);
      expect(find.text('Exportar CSV'), findsNothing);
      await t.tap(find.text('Registro de horas'));
      await t.pumpAndSettle();
      expect(find.text('Registrar horas'), findsNothing);
    });

    testWidgets('el profesional no ve el menú de informes', (t) async {
      await montarApp(t, _Servidor(roles: ['ProfesionalSanitario'], dashboard: _dashProfesional).falso);
      expect(find.text('Informes'), findsNothing);
    });

    testWidgets('el gestor exporta el CSV de horas', (t) async {
      final s = _Servidor();
      await abrir(t, s);
      await t.tap(find.text('Exportar CSV'));
      await t.pumpAndSettle();
      expect(s.peticiones.any((p) => p.path == '/api/informes/horas.csv'), isTrue);
    });
  });
}
