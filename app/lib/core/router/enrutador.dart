import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/autenticacion/presentation/pagina_login.dart';
import '../../features/autenticacion/presentation/pagina_mfa.dart';
import '../../features/autenticacion/presentation/pagina_olvide_contrasena.dart';
import '../../features/autenticacion/presentation/pagina_restablecer_contrasena.dart';
import '../../features/inicio/presentation/pagina_inicio.dart';
import '../../features/organizaciones/presentation/pagina_organizaciones.dart';
import '../../features/usuarios/presentation/pagina_usuarios.dart';
import '../../features/catalogos/presentation/pagina_catalogos.dart';
import '../../features/estructura/presentation/pagina_centros.dart';
import '../../features/estructura/presentation/pagina_servicio.dart';
import '../../features/profesionales/presentation/pagina_profesional.dart';
import '../../features/planificacion/data/planificacion_repositorio.dart' show fechaDeApi;
import '../../features/reglas/presentation/pagina_reglas.dart';
import '../../features/ausencias/presentation/pagina_ausencias.dart';
import '../../features/mis_turnos/presentation/pagina_mis_turnos.dart';
import '../../features/turnos_extra/presentation/pagina_turnos_extra.dart';
import '../../features/informes/presentation/pagina_informes.dart';
import '../../features/portal/presentation/pagina_auditoria.dart';
import '../../features/ausencias/presentation/pagina_declarar_disponibilidad.dart';
import '../../features/ausencias/presentation/pagina_mi_disponibilidad.dart';
import '../../features/ausencias/presentation/pagina_notificaciones.dart';
import '../../features/cambios_turno/presentation/pagina_cambios_turno.dart';
import '../../features/incidencias/presentation/pagina_incidencias.dart';
import '../../features/ausencias/presentation/pagina_solicitar_ausencia.dart';
import '../../features/planificacion/presentation/pagina_cobertura.dart';
import '../../features/planificacion/presentation/pagina_cuadrante.dart';
import '../../features/planificacion/presentation/pagina_cuadrantes.dart';
import '../../features/planificacion/presentation/pagina_planificacion.dart';
import '../../features/profesionales/presentation/pagina_profesionales.dart';
import '../../shared/widgets/shell_navegacion.dart';
import '../auth/auth_controlador.dart';
import '../auth/modelos.dart';

/// Decide la ruta según la sesión. La API repite siempre estas comprobaciones: aquí solo se evita mostrar pantallas inútiles.
String? redireccionar(EstadoAuth auth, String ubicacion) {
  // Recuperar la contraseña no necesita sesión: se atiende también mientras se restaura la sesión (no se pierde el enlace del correo).
  final publica = const ['/olvide-contrasena', '/restablecer'].contains(ubicacion);
  if (auth.iniciando) return ubicacion == '/cargando' || publica ? null : '/cargando';
  if (!auth.autenticado) return ubicacion == '/login' || publica ? null : '/login';
  if (auth.mfaPendiente) return ubicacion == '/mfa' ? null : '/mfa';

  if (publica || const ['/login', '/mfa', '/cargando'].contains(ubicacion)) return '/';
  final perfil = auth.perfil!;
  final admin = perfil.tieneRol(Rol.administradorSociedad);
  final lectura = admin || perfil.tieneRol(Rol.coordinadorMedico) || perfil.tieneRol(Rol.responsableCentro) || perfil.tieneRol(Rol.soloLectura);
  final rrhh = perfil.tieneRol(Rol.recursosHumanos);
  bool en(String base) => ubicacion == base || ubicacion.startsWith('$base/');

  if (en('/usuarios') && !admin) return '/';
  if (en('/auditoria') && !admin) return '/';
  if (en('/catalogos') && !(admin || rrhh)) return '/';
  if (ubicacion == '/profesionales/nuevo' && !admin) return '/';
  if ((en('/centros') || en('/servicios')) && !(lectura || rrhh)) return '/';
  if ((en('/profesionales') || en('/cuadrantes') || en('/planificacion') || en('/informes')) && !lectura) return '/';
  if (en('/cobertura') && !(admin || perfil.tieneRol(Rol.coordinadorMedico))) return '/';
  if (en('/reglas') &&!(admin || perfil.tieneRol(Rol.coordinadorMedico))) return '/';
  if (en('/ausencias') && !(admin || perfil.tieneRol(Rol.coordinadorMedico))) return '/';
  if (en('/mi-disponibilidad') && !perfil.tieneRol(Rol.profesionalSanitario)) return '/';
  if (en('/incidencias') && !(admin || perfil.tieneRol(Rol.coordinadorMedico) || perfil.tieneRol(Rol.profesionalSanitario))) return '/';
  if (en('/cambios-turno') && !(admin || perfil.tieneRol(Rol.coordinadorMedico) || perfil.tieneRol(Rol.profesionalSanitario))) return '/';
  if (en('/mis-turnos') && !perfil.tieneRol(Rol.profesionalSanitario)) return '/';
  if (en('/turnos-extra') && !(admin || rrhh || perfil.tieneRol(Rol.responsableHospital))) return '/';
  if (en('/organizaciones') && !perfil.tieneRol(Rol.administradorPlataforma)) return '/';
  return null;
}

final enrutadorProvider = Provider<GoRouter>((ref) {
  final cambios = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => cambios.value++);
  ref.onDispose(cambios.dispose);

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: cambios,
    redirect: (context, estado) => redireccionar(ref.read(authProvider), estado.uri.path),
    routes: [
      GoRoute(path: '/cargando', builder: (_, _) => const Scaffold(body: Center(child: CircularProgressIndicator()))),
      GoRoute(path: '/login', builder: (_, _) => const PaginaLogin()),
      GoRoute(path: '/mfa', builder: (_, _) => const PaginaMfa()),
      GoRoute(path: '/olvide-contrasena', builder: (_, _) => const PaginaOlvideContrasena()),
      GoRoute(path: '/restablecer', builder: (_, e) => PaginaRestablecerContrasena(token: e.uri.queryParameters['token'])),
      ShellRoute(
        builder: (context, estado, child) => ShellNavegacion(ubicacion: estado.uri.path, child: child),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const PaginaInicio()),
          GoRoute(path: '/usuarios', builder: (_, _) => const PaginaUsuarios()),
          GoRoute(path: '/auditoria', builder: (_, _) => const PaginaAuditoria()),
          GoRoute(path: '/organizaciones', builder: (_, _) => const PaginaOrganizaciones()),
          GoRoute(path: '/catalogos', builder: (_, _) => const PaginaCatalogos()),
          GoRoute(path: '/centros', builder: (_, _) => const PaginaCentros()),
          GoRoute(path: '/centros/:id', builder: (_, e) => PaginaCentroDetalle(id: e.pathParameters['id']!)),
          GoRoute(path: '/servicios/:id', builder: (_, e) => PaginaServicio(id: e.pathParameters['id']!)),
          GoRoute(path: '/planificacion', builder: (_, e) => PaginaPlanificacion(
                key: ValueKey(e.uri.toString()),
                cuadranteId: e.uri.queryParameters['cuadrante'],
                fechaInicial: e.uri.queryParameters['fecha'] == null ? null : fechaDeApi(e.uri.queryParameters['fecha']!),
              )),
          GoRoute(path: '/cobertura', builder: (_, _) => const PaginaCobertura()),
          GoRoute(path: '/mi-planificacion', builder: (_, _) => const PaginaPlanificacion(propia: true)),
          GoRoute(path: '/reglas', builder: (_, _) => const PaginaReglas()),
          GoRoute(
            path: '/mi-disponibilidad',
            builder: (_, _) => const PaginaMiDisponibilidad(),
            routes: [
              GoRoute(path: 'nueva', builder: (_, _) => const PaginaDeclararDisponibilidad()),
              GoRoute(path: 'ausencia', builder: (_, _) => const PaginaSolicitarAusencia()),
            ],
          ),
          GoRoute(path: '/mis-turnos', builder: (_, _) => const PaginaMisTurnos()),
          GoRoute(path: '/incidencias', builder: (_, _) => const PaginaIncidencias()),
          GoRoute(path: '/cambios-turno', builder: (_, _) => const PaginaCambiosTurno()),
          GoRoute(path: '/turnos-extra', builder: (_, _) => const PaginaTurnosExtra()),
          GoRoute(path: '/notificaciones', builder: (_, _) => const PaginaNotificaciones()),
          GoRoute(path: '/informes', builder: (_, _) => const PaginaInformes()),
          GoRoute(
            path: '/ausencias',
            builder: (_, e) => PaginaAusencias(pestana: e.uri.queryParameters['tab'] == 'disponibilidad' ? 2 : 0),
            routes: [GoRoute(path: 'nueva', builder: (_, _) => const PaginaSolicitarAusencia(coordinador: true))],
          ),
          GoRoute(path: '/cuadrantes', builder: (_, _) => const PaginaCuadrantes()),
          GoRoute(path: '/cuadrantes/:id', builder: (_, e) => PaginaCuadrante(id: e.pathParameters['id']!)),
          GoRoute(path: '/profesionales', builder: (_, _) => const PaginaProfesionales()),
          GoRoute(path: '/profesionales/nuevo', builder: (_, _) => const PaginaProfesional()),
          GoRoute(path: '/profesionales/:id', builder: (_, e) => PaginaProfesional(id: e.pathParameters['id'])),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
