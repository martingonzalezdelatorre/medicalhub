import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';

/// Tipos de incidencia (valores que entiende la API).
const tiposIncidencia = ['Retraso', 'NoPresentado', 'SalidaAnticipada', 'CambioDeUltimaHora', 'Otra'];

class IncidenciaDia {
  const IncidenciaDia({
    required this.id,
    required this.fecha,
    required this.tipo,
    required this.estado,
    this.profesional,
    this.turno,
    required this.descripcion,
    required this.registradaPor,
    this.resolucion,
  });

  factory IncidenciaDia.fromJson(Map<String, dynamic> j) => IncidenciaDia(
        id: j['id'] as String,
        fecha: DateTime.parse(j['fecha'] as String),
        tipo: j['tipo'] as String,
        estado: j['estado'] as String,
        profesional: j['profesional'] as String?,
        turno: j['turno'] as String?,
        descripcion: j['descripcion'] as String,
        registradaPor: j['registradaPor'] as String,
        resolucion: j['resolucion'] as String?,
      );

  final String id;
  final DateTime fecha;
  final String tipo;
  final String estado;
  final String? profesional;
  final String? turno;
  final String descripcion;
  final String registradaPor;
  final String? resolucion;

  bool get abierta => estado == 'Abierta';
}

class IncidenciasRepositorio {
  IncidenciasRepositorio(this._dio);
  final Dio _dio;

  List<IncidenciaDia> _lista(List<dynamic> d) => [for (final j in d) IncidenciaDia.fromJson(j as Map<String, dynamic>)];

  Future<List<IncidenciaDia>> todas() => protegerApi(() async => _lista((await _dio.get<List<dynamic>>('/api/incidencias')).data!));
  Future<List<IncidenciaDia>> mias() => protegerApi(() async => _lista((await _dio.get<List<dynamic>>('/api/mis-incidencias')).data!));

  Future<void> registrar({required String fecha, required String tipo, required String descripcion, String? profesionalId}) => protegerApi(
      () => _dio.post<void>('/api/incidencias', data: {'fecha': fecha, 'tipo': tipo, 'descripcion': descripcion, 'profesionalId': profesionalId}));

  Future<void> resolver(String id, {String? resolucion}) => protegerApi(() => _dio.post<void>('/api/incidencias/$id/resolver', data: {'resolucion': resolucion}));
}

final incidenciasRepositorioProvider = Provider((ref) => IncidenciasRepositorio(ref.watch(clienteApiProvider)));
final incidenciasProvider = FutureProvider.autoDispose<List<IncidenciaDia>>((ref) => ref.watch(incidenciasRepositorioProvider).todas());
final misIncidenciasProvider = FutureProvider.autoDispose<List<IncidenciaDia>>((ref) => ref.watch(incidenciasRepositorioProvider).mias());
