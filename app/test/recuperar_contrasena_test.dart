import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicalhub_app/core/auth/almacen_tokens.dart';
import 'package:medicalhub_app/core/auth/auth_controlador.dart';
import 'package:medicalhub_app/core/auth/modelos.dart';
import 'package:medicalhub_app/core/router/enrutador.dart';
import 'package:medicalhub_app/main.dart';

import 'ayudas_prueba.dart';

const _olvide = '/api/autenticacion/olvide-contrasena';
const _restablecer = '/api/autenticacion/restablecer-contrasena';

/// Monta la app SIN sesión (la pantalla pública de recuperación no la necesita).
Future<void> _montar(WidgetTester t, ServidorFalso servidor, {Size tamano = const Size(1200, 900)}) async {
  t.view.physicalSize = tamano;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  // El fondo del login se anima sin fin salvo que se pidan menos animaciones
  t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await t.pumpWidget(ProviderScope(overrides: servidor.sobrescrituras(almacen: AlmacenTokensMemoria()), child: const MedicalHubApp()));
  await t.pumpAndSettle();
}

Future<void> _ir(WidgetTester t, String ruta) async {
  ProviderScope.containerOf(t.element(find.byType(MedicalHubApp))).read(enrutadorProvider).go(ruta);
  await t.pumpAndSettle();
}

void main() {
  group('redireccionar', () {
    test('las pantallas de recuperación son públicas, también mientras se restaura la sesión', () {
      for (final ruta in ['/olvide-contrasena', '/restablecer']) {
        expect(redireccionar(const EstadoAuth(iniciando: true), ruta), isNull);
        expect(redireccionar(const EstadoAuth(), ruta), isNull);
      }
    });

    test('con sesión iniciada no tienen sentido y se vuelve al inicio', () {
      final e = EstadoAuth(sesion: RespuestaSesion.fromJson(sesionJson()));
      expect(redireccionar(e, '/olvide-contrasena'), '/');
      expect(redireccionar(e, '/restablecer'), '/');
    });
  });

  group('Pedir el enlace', () {
    testWidgets('desde el login se llega a la pantalla y se envía el correo; el aviso no revela si la cuenta existe', (t) async {
      final servidor = ServidorFalso((_) => sinContenido());
      await _montar(t, servidor);

      await t.tap(find.text('¿Ha olvidado su contraseña?'));
      await t.pumpAndSettle();
      expect(find.text('Recuperar contraseña'), findsOneWidget);

      await t.tap(find.text('Enviar enlace'));
      await t.pumpAndSettle();
      expect(find.text('Campo obligatorio'), findsOneWidget);
      expect(servidor.contar('POST', _olvide), 0);

      await t.enterText(find.byType(TextFormField), 'ana@sociedad.es');
      await t.tap(find.text('Enviar enlace'));
      await t.pumpAndSettle();

      expect(servidor.peticiones.single.data, {'email': 'ana@sociedad.es'});
      expect(find.textContaining('Si existe una cuenta con ese correo'), findsOneWidget);
      expect(find.text('Enviar enlace'), findsNothing);
    });

    testWidgets('si el servidor no responde se muestra el error de conexión y se puede reintentar', (t) async {
      var llamadas = 0;
      final servidor = ServidorFalso((_) => ++llamadas == 1 ? json(problema(500, 'Fallo del servidor'), 500) : sinContenido());
      await _montar(t, servidor);
      await _ir(t, '/olvide-contrasena');

      await t.enterText(find.byType(TextFormField), 'ana@sociedad.es');
      await t.tap(find.text('Enviar enlace'));
      await t.pumpAndSettle();
      expect(find.text('Fallo del servidor'), findsOneWidget);

      await t.tap(find.text('Enviar enlace'));
      await t.pumpAndSettle();
      expect(find.textContaining('Si existe una cuenta con ese correo'), findsOneWidget);
    });
  });

  group('Elegir la contraseña nueva', () {
    testWidgets('con el token del enlace solo pide la contraseña, la envía y vuelve al login', (t) async {
      final servidor = ServidorFalso((_) => sinContenido());
      await _montar(t, servidor);
      await _ir(t, '/restablecer?token=TOKEN-DEL-CORREO');

      expect(find.byType(TextFormField), findsNWidgets(2)); // sin campo de código
      await t.enterText(find.byType(TextFormField).at(0), 'Una-Contrasena-Larga-1');
      await t.enterText(find.byType(TextFormField).at(1), 'Una-Contrasena-Larga-1');
      await t.tap(find.text('Restablecer contraseña').last);
      await t.pumpAndSettle();

      expect(servidor.peticiones.single.path, _restablecer);
      expect(servidor.peticiones.single.data, {'token': 'TOKEN-DEL-CORREO', 'contrasenaNueva': 'Una-Contrasena-Larga-1'});
      expect(find.text('Contraseña cambiada. Ya puede iniciar sesión.'), findsOneWidget);
      expect(find.text('Entrar'), findsOneWidget); // de vuelta en el login
    });

    testWidgets('sin token en la dirección se puede pegar el código del correo', (t) async {
      final servidor = ServidorFalso((_) => sinContenido());
      await _montar(t, servidor);
      await _ir(t, '/restablecer');

      expect(find.byType(TextFormField), findsNWidgets(3));
      await t.enterText(find.byType(TextFormField).at(0), 'CODIGO-PEGADO');
      await t.enterText(find.byType(TextFormField).at(1), 'Una-Contrasena-Larga-1');
      await t.enterText(find.byType(TextFormField).at(2), 'Una-Contrasena-Larga-1');
      await t.tap(find.text('Restablecer contraseña').last);
      await t.pumpAndSettle();

      expect((servidor.peticiones.single.data as Map)['token'], 'CODIGO-PEGADO');
    });

    testWidgets('valida longitud y coincidencia antes de llamar a la API', (t) async {
      final servidor = ServidorFalso((_) => sinContenido());
      await _montar(t, servidor);
      await _ir(t, '/restablecer?token=T');

      await t.enterText(find.byType(TextFormField).at(0), 'corta');
      await t.enterText(find.byType(TextFormField).at(1), 'otra');
      await t.tap(find.text('Restablecer contraseña').last);
      await t.pumpAndSettle();

      expect(find.text('Mínimo 12 caracteres'), findsOneWidget);
      expect(find.text('Las contraseñas no coinciden'), findsOneWidget);
      expect(servidor.contar('POST', _restablecer), 0);
    });

    testWidgets('un enlace caducado muestra el motivo y ofrece pedir uno nuevo', (t) async {
      final servidor = ServidorFalso((_) => json({
            'status': 400,
            'title': 'Error de validación',
            'errores': {'Token': ['El enlace no es válido o ha caducado. Solicite uno nuevo.']},
          }, 400));
      await _montar(t, servidor);
      await _ir(t, '/restablecer?token=VIEJO');

      await t.enterText(find.byType(TextFormField).at(0), 'Una-Contrasena-Larga-1');
      await t.enterText(find.byType(TextFormField).at(1), 'Una-Contrasena-Larga-1');
      await t.tap(find.text('Restablecer contraseña').last);
      await t.pumpAndSettle();

      expect(find.text('El enlace no es válido o ha caducado. Solicite uno nuevo.'), findsOneWidget);
      await t.tap(find.text('¿El enlace ha caducado? Pida uno nuevo'));
      await t.pumpAndSettle();
      expect(find.text('Recuperar contraseña'), findsOneWidget);
    });
  });
}

/// Respuesta 204 sin cuerpo, como la de la API.
ResponseBody sinContenido() => ResponseBody.fromString("", 204);
