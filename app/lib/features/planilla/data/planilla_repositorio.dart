import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';
import '../../planificacion/data/planificacion_repositorio.dart' show fechaParaApi;

/// Quirófano o consulta de un servicio.
class PuestoDto {
  const PuestoDto({required this.id, required this.nombre, required this.tipo, required this.activo});

  factory PuestoDto.fromJson(Map<String, dynamic> j) =>
      PuestoDto(id: j['id'] as String, nombre: j['nombre'] as String, tipo: j['tipo'] as String, activo: j['activo'] as bool);

  final String id;
  final String nombre;

  /// Quirofano o Consulta.
  final String tipo;
  final bool activo;
}

/// Casilla de la semana tipo.
class LineaPlanillaDto {
  const LineaPlanillaDto({required this.diaSemana, required this.tipoTurnoId, this.especialidadId, this.puestoId});

  factory LineaPlanillaDto.fromJson(Map<String, dynamic> j) => LineaPlanillaDto(
      diaSemana: j['diaSemana'] as int,
      tipoTurnoId: j['tipoTurnoId'] as String,
      especialidadId: j['especialidadId'] as String?,
      puestoId: j['puestoId'] as String?);

  /// 1 = lunes … 7 = domingo.
  final int diaSemana;
  final String tipoTurnoId;
  final String? especialidadId;
  final String? puestoId;

  Map<String, dynamic> toJson() =>
      {'diaSemana': diaSemana, 'tipoTurnoId': tipoTurnoId, 'especialidadId': especialidadId, 'puestoId': puestoId};
}

class PlanillaRepositorio {
  PlanillaRepositorio(this._dio);
  final Dio _dio;

  Future<List<PuestoDto>> puestos(String servicioId) => protegerApi(() async {
        final r = await _dio.get<List<dynamic>>('/api/servicios/$servicioId/puestos', queryParameters: {'incluirInactivos': true});
        return [for (final j in r.data!) PuestoDto.fromJson(j as Map<String, dynamic>)];
      });

  Future<void> crearPuesto(String servicioId, {required String nombre, required String tipo}) =>
      protegerApi(() => _dio.post<void>('/api/servicios/$servicioId/puestos', data: {'nombre': nombre, 'tipo': tipo}));

  Future<void> estadoPuesto(String servicioId, String puestoId, {required bool activo}) =>
      protegerApi(() => _dio.post<void>('/api/servicios/$servicioId/puestos/$puestoId/${activo ? 'activar' : 'desactivar'}'));

  Future<List<LineaPlanillaDto>> semanaTipo(String servicioId) => protegerApi(() async {
        final r = await _dio.get<List<dynamic>>('/api/servicios/$servicioId/planilla-semanal');
        return [for (final j in r.data!) LineaPlanillaDto.fromJson(j as Map<String, dynamic>)];
      });

  Future<void> guardarSemanaTipo(String servicioId, List<LineaPlanillaDto> lineas) => protegerApi(() =>
      _dio.put<void>('/api/servicios/$servicioId/planilla-semanal', data: {'lineas': [for (final l in lineas) l.toJson()]}));

  Future<({int creados, int omitidos})> generar(String servicioId, DateTime desde) => protegerApi(() async {
        final r = await _dio.post<Map<String, dynamic>>('/api/servicios/$servicioId/planilla-semanal/generar',
            data: {'desde': fechaParaApi(desde), 'semanas': 1});
        return (creados: r.data!['creados'] as int, omitidos: r.data!['omitidos'] as int);
      });
}

final planillaRepositorioProvider = Provider((ref) => PlanillaRepositorio(ref.watch(clienteApiProvider)));

final puestosProvider = FutureProvider.autoDispose.family<List<PuestoDto>, String>(
  (ref, servicioId) => ref.watch(planillaRepositorioProvider).puestos(servicioId),
);

final semanaTipoProvider = FutureProvider.autoDispose.family<List<LineaPlanillaDto>, String>(
  (ref, servicioId) => ref.watch(planillaRepositorioProvider).semanaTipo(servicioId),
);
