import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';

/// Estados de una solicitud de cambio de turno, tal como los envía la API.
class EstadoCambio {
  static const pendienteCompanero = 'PendienteCompanero';
  static const pendienteAutorizacion = 'PendienteAutorizacion';
  static const aprobado = 'Aprobado';
}

class CambioTurnoDto {
  const CambioTurnoDto({
    required this.id,
    required this.estado,
    required this.solicitanteId,
    required this.solicitante,
    required this.companeroId,
    required this.companero,
    required this.turnoOrigen,
    this.turnoDestino,
    this.motivo,
    this.motivoRespuesta,
    this.motivoDecision,
    this.fechaSolicitud,
    this.aprobadoAutomaticamente = false,
    this.soySolicitante = false,
    this.soyCompanero = false,
  });

  factory CambioTurnoDto.fromJson(Map<String, dynamic> j) => CambioTurnoDto(
        id: j['id'] as String,
        estado: j['estado'] as String,
        solicitanteId: j['solicitanteId'] as String,
        solicitante: j['solicitante'] as String,
        companeroId: j['companeroId'] as String,
        companero: j['companero'] as String,
        turnoOrigen: j['turnoOrigen'] as String,
        turnoDestino: j['turnoDestino'] as String?,
        motivo: j['motivo'] as String?,
        motivoRespuesta: j['motivoRespuesta'] as String?,
        motivoDecision: j['motivoDecision'] as String?,
        fechaSolicitud: j['fechaSolicitud'] == null ? null : DateTime.tryParse(j['fechaSolicitud'] as String),
        aprobadoAutomaticamente: j['aprobadoAutomaticamente'] as bool? ?? false,
        soySolicitante: j['soySolicitante'] as bool? ?? false,
        soyCompanero: j['soyCompanero'] as bool? ?? false,
      );

  final String id;
  final String estado;
  final String solicitanteId;
  final String solicitante;
  final String companeroId;
  final String companero;
  final String turnoOrigen;
  final String? turnoDestino;
  final String? motivo;
  final String? motivoRespuesta;
  final String? motivoDecision;
  final DateTime? fechaSolicitud;
  final bool aprobadoAutomaticamente;
  final bool soySolicitante;
  final bool soyCompanero;

  bool get abierto => estado == EstadoCambio.pendienteCompanero || estado == EstadoCambio.pendienteAutorizacion;
}

class TurnoCambiable {
  const TurnoCambiable({required this.asignacionId, required this.texto});
  factory TurnoCambiable.fromJson(Map<String, dynamic> j) => TurnoCambiable(asignacionId: j['asignacionId'] as String, texto: j['turno'] as String);
  final String asignacionId;
  final String texto;
}

class CompaneroCambio {
  const CompaneroCambio({required this.id, required this.nombre, required this.turnos});
  factory CompaneroCambio.fromJson(Map<String, dynamic> j) => CompaneroCambio(
        id: j['profesionalId'] as String,
        nombre: j['nombre'] as String,
        turnos: [for (final t in j['turnos'] as List<dynamic>) TurnoCambiable.fromJson(t as Map<String, dynamic>)],
      );
  final String id;
  final String nombre;
  final List<TurnoCambiable> turnos;
}

class CambiosRepositorio {
  CambiosRepositorio(this._dio);
  final Dio _dio;

  List<T> _lista<T>(Response<List<dynamic>> r, T Function(Map<String, dynamic>) f) => [for (final j in r.data!) f(j as Map<String, dynamic>)];

  Future<List<CambioTurnoDto>> mios() => protegerApi(() async => _lista(await _dio.get<List<dynamic>>('/api/mis-cambios-turno'), CambioTurnoDto.fromJson));

  Future<List<CambioTurnoDto>> porAutorizar() => protegerApi(() async =>
      _lista(await _dio.get<List<dynamic>>('/api/cambios-turno', queryParameters: {'estado': EstadoCambio.pendienteAutorizacion}), CambioTurnoDto.fromJson));

  /// Todas las solicitudes visibles para la planificación (más recientes primero, hasta 200), en cualquier estado.
  Future<List<CambioTurnoDto>> historial() => protegerApi(() async => _lista(await _dio.get<List<dynamic>>('/api/cambios-turno'), CambioTurnoDto.fromJson));

  Future<List<TurnoCambiable>> misTurnos() => protegerApi(() async => _lista(await _dio.get<List<dynamic>>('/api/mis-turnos-cambiables'), TurnoCambiable.fromJson));

  Future<List<CompaneroCambio>> companeros(String asignacionId) =>
      protegerApi(() async => _lista(await _dio.get<List<dynamic>>('/api/asignaciones/$asignacionId/companeros-cambio'), CompaneroCambio.fromJson));

  Future<void> solicitar({required String asignacionId, required String companeroId, String? asignacionDestinoId, String? motivo}) => protegerApi(() => _dio.post<void>(
      '/api/cambios-turno', data: {'asignacionOrigenId': asignacionId, 'companeroId': companeroId, 'asignacionDestinoId': asignacionDestinoId, 'motivo': motivo}));

  Future<void> aceptar(String id, {String? motivo}) => protegerApi(() => _dio.post<void>('/api/cambios-turno/$id/aceptar', data: {'motivo': motivo}));
  Future<void> rechazar(String id, {String? motivo}) => protegerApi(() => _dio.post<void>('/api/cambios-turno/$id/rechazar', data: {'motivo': motivo}));
  Future<void> cancelar(String id) => protegerApi(() => _dio.post<void>('/api/cambios-turno/$id/cancelar'));

  Future<void> aprobar(String id) => protegerApi(() => _dio.post<void>('/api/cambios-turno/$id/aprobar'));

  Future<void> denegar(String id, String motivo) => protegerApi(() => _dio.post<void>('/api/cambios-turno/$id/denegar', data: {'motivo': motivo}));

  Future<bool> aprobacionAutomatica() => protegerApi(() async {
        final r = await _dio.get<Map<String, dynamic>>('/api/configuracion/cambios-turno');
        return r.data!['aprobacionAutomatica'] as bool;
      });

  Future<void> establecerAprobacionAutomatica(bool valor) =>
      protegerApi(() => _dio.put<void>('/api/configuracion/cambios-turno', data: {'aprobacionAutomatica': valor}));
}

final cambiosRepositorioProvider = Provider((ref) => CambiosRepositorio(ref.watch(clienteApiProvider)));
final misCambiosProvider = FutureProvider.autoDispose<List<CambioTurnoDto>>((ref) => ref.watch(cambiosRepositorioProvider).mios());
final cambiosPorAutorizarProvider = FutureProvider.autoDispose<List<CambioTurnoDto>>((ref) => ref.watch(cambiosRepositorioProvider).porAutorizar());
final aprobacionAutomaticaProvider = FutureProvider.autoDispose<bool>((ref) => ref.watch(cambiosRepositorioProvider).aprobacionAutomatica());
final cambiosHistorialProvider = FutureProvider.autoDispose<List<CambioTurnoDto>>((ref) => ref.watch(cambiosRepositorioProvider).historial());
