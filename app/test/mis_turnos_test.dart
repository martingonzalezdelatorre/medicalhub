import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:medicalhub_app/features/mis_turnos/presentation/pagina_mis_turnos.dart';
import 'package:medicalhub_app/l10n/app_localizations.dart';

import 'ayudas_prueba.dart';

String _iso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, dynamic> _fila(DateTime dia,
        {String id = 't1', String ini = '08:00', String fin = '15:00', double horas = 7, bool extra = false, String clase = 'Completo', bool realizado = true}) =>
    {
      'turnoId': id, 'fecha': _iso(dia), 'inicioLocal': ini, 'finLocal': fin, 'cruzaMedianoche': false, 'duracionHoras': horas,
      'centro': 'Hospital Norte', 'servicio': 'Quirófano', 'tipoTurno': extra ? 'Turno extra' : 'Mañana', 'esGuardia': false, 'clase': clase,
      'realizado': realizado, 'esExtra': extra, 'estadoExtra': extra ? 'Aprobado' : null, 'importe': extra ? 80.0 : null, 'origenExtra': extra ? 'Manual' : null,
    };

Future<void> _montar(WidgetTester t, Size tamano) async {
  await initializeDateFormatting('es_ES');
  t.view.physicalSize = tamano;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final hoy = DateTime.now();
  final dia = DateTime(hoy.year, hoy.month, hoy.day);
  final servidor = ServidorFalso((p) => json([_fila(dia), _fila(dia, id: 't2', ini: '15:00', fin: '19:00', horas: 4, extra: true, clase: 'Doble')]));
  await t.pumpWidget(ProviderScope(
    overrides: servidor.sobrescrituras(),
    child: const MaterialApp(
      locale: Locale('es', 'ES'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: PaginaMisTurnos()),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  for (final tamano in [const Size(1200, 900), const Size(400, 800), const Size(360, 640)]) {
    testWidgets('Mis turnos: Mes, Semana y Día sin errores (${tamano.width.toInt()} px)', (t) async {
      await _montar(t, tamano);
      expect(t.takeException(), isNull);

      await t.tap(find.text('Día'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.textContaining('08:00 – 15:00'), findsOneWidget);
      expect(find.textContaining('15:00 – 19:00'), findsOneWidget);

      await t.tap(find.text('Semana'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);

      await t.tap(find.text('Mes'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Mis turnos: pulsar un día mantiene el calendario y muestra sus turnos bajo el resumen', (t) async {
    await _montar(t, const Size(1200, 2000));
    final hoy = DateTime.now();
    // La celda de hoy es la que contiene las marcas de sus dos turnos.
    final celda = find.ancestor(of: find.byType(Tooltip).last, matching: find.byType(InkWell)).first;
    expect(find.text('Turnos del mes'), findsOneWidget);
    expect(find.textContaining('08:00 – 15:00'), findsOneWidget); // listado sin pulsar ningún día

    await t.tap(celda);
    await t.pumpAndSettle();
    expect(find.text('Planificado hecho'), findsOneWidget); // la leyenda: el calendario sigue visible
    expect(find.text('Turnos del día'), findsOneWidget);
    expect(find.textContaining('Resumen · '), findsOneWidget);
    expect(find.textContaining(' ${hoy.day} '), findsWidgets);
    expect(t.getTopLeft(find.textContaining('08:00 – 15:00')).dy, greaterThan(t.getTopLeft(find.textContaining('Resumen · ')).dy));

    await t.tap(celda);
    await t.pumpAndSettle();
    expect(find.text('Turnos del día'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
