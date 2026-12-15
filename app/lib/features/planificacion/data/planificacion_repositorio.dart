import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';

part 'planificacion_repositorio.g.dart';

/// Fecha «yyyy-MM-dd» de la API → fecha de calendario (sin hora ni zona).
DateTime fechaDeApi(String iso) => DateTime.parse(iso);

String fechaParaApi(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

@JsonSerializable(createToJson: false)
class AsignacionDto {
  const AsignacionDto({required this.id, required this.profesionalId, required this.profesional, required this.estado});

  factory AsignacionDto.fromJson(Map<String, dynamic> json) => _$AsignacionDtoFromJson(json);

  final String id;
  final String profesionalId;
  final String profesional;
  final String estado;
}

@JsonSerializable(createToJson: false)
class NecesidadDto {
  const NecesidadDto({
    required this.id,
    required this.numeroPlazas,
    this.categoriaProfesionalId,
    this.categoria,
    required this.asignaciones,
  });

  factory NecesidadDto.fromJson(Map<String, dynamic> json) => _$NecesidadDtoFromJson(json);

  final String id;
  final int numeroPlazas;
  final String? categoriaProfesionalId;
  final String? categoria;
  final List<AsignacionDto> asignaciones;

  int get plazasLibres => numeroPlazas - asignaciones.length;
}

@JsonSerializable(createToJson: false)
class TurnoDto {
  const TurnoDto({
    required this.id,
    required this.fecha,
    required this.inicioLocal,
    required this.finLocal,
    required this.cruzaMedianoche,
    required this.duracionHoras,
    required this.centroId,
    required this.centro,
    required this.servicioId,
    required this.servicio,
    required this.tipoTurnoId,
    required this.tipoTurno,
    required this.esGuardia,
    required this.necesidades,
    required this.plazasTotales,
    required this.plazasCubiertas,
    this.plazasExcedidas = 0,
    this.puestoId,
    this.puesto,
    this.especialidadId,
    this.especialidad,
    this.esUrgencia = false,
  });

  factory TurnoDto.fromJson(Map<String, dynamic> json) => _$TurnoDtoFromJson(json);

  final String id;
  final String fecha;
  final String inicioLocal;
  final String finLocal;
  final bool cruzaMedianoche;
  final double duracionHoras;
  final String centroId;
  final String centro;
  final String servicioId;
  final String servicio;
  final String tipoTurnoId;
  final String tipoTurno;
  final bool esGuardia;
  final List<NecesidadDto> necesidades;
  final int plazasTotales;
  final int plazasCubiertas;

  /// Quirófano o consulta (null si el turno no ocupa sala).
  final String? puestoId;
  final String? puesto;
  final String? especialidadId;
  final String? especialidad;
  @JsonKey(defaultValue: false)
  final bool esUrgencia;

  /// Asignados por encima de las plazas previstas (el turno está en rojo hasta que la administración lo resuelva).
  @JsonKey(defaultValue: 0)
  final int plazasExcedidas;

  bool get excedido => plazasExcedidas > 0;

  /// «Traumatología · Quirófano 1», o null si el turno no tiene ninguna de las dos cosas.
  String? get especialidadYPuesto => especialidad == null && puesto == null ? null : [?especialidad, ?puesto].join(' · ');

  /// Profesionales realmente asignados (puede superar las plazas).
  int get asignados => plazasCubiertas + plazasExcedidas;
  DateTime get dia => fechaDeApi(fecha);
  bool get sinCubrir => plazasCubiertas < plazasTotales;
}

/// Resultado de asignar a un profesional a una plaza.
@JsonSerializable(createToJson: false)
class ResultadoAsignacionDto {
  const ResultadoAsignacionDto({required this.id});

  factory ResultadoAsignacionDto.fromJson(Map<String, dynamic> json) => _$ResultadoAsignacionDtoFromJson(json);

  final String id;
}

@JsonSerializable(createToJson: false)
class CandidatoDto {
  const CandidatoDto({
    required this.profesionalId,
    required this.nombreCompleto,
    required this.elegible,
    required this.libre,
    required this.motivos,
  });

  factory CandidatoDto.fromJson(Map<String, dynamic> json) => _$CandidatoDtoFromJson(json);

  final String profesionalId;
  final String nombreCompleto;
  final bool elegible;
  final bool libre;

  /// Por qué no puede asignarse (ya está en el turno, no es de la categoría…). Vacío si es elegible.
  final List<String> motivos;
}

/// Filtros de la consulta de calendario (comparables para usarlos como clave de proveedor).
class FiltroCalendario {
  const FiltroCalendario({
    required this.desde,
    required this.hasta,
    this.centroId,
    this.servicioId,
    this.soloSinCubrir = false,
    this.propia = false,
  });

  final DateTime desde;
  final DateTime hasta;
  final String? centroId;
  final String? servicioId;
  final bool soloSinCubrir;

  /// true = «mi planificación» (profesional conectado).
  final bool propia;

  @override
  bool operator ==(Object other) =>
      other is FiltroCalendario &&
      other.desde == desde &&
      other.hasta == hasta &&
      other.centroId == centroId &&
      other.servicioId == servicioId &&
      other.soloSinCubrir == soloSinCubrir &&
      other.propia == propia;

  @override
  int get hashCode => Object.hash(desde, hasta, centroId, servicioId, soloSinCubrir, propia);
}

class PlanificacionRepositorio {
  PlanificacionRepositorio(this._dio);
  final Dio _dio;

  // ── Turnos y asignaciones ──
  Future<List<TurnoDto>> turnos(FiltroCalendario f) => protegerApi(() async {
        final r = await _dio.get<List<dynamic>>(f.propia ? '/api/mi-planificacion' : '/api/turnos', queryParameters: {
          'desde': fechaParaApi(f.desde),
          'hasta': fechaParaApi(f.hasta),
          if (!f.propia) ...{
            'centroId': ?f.centroId,
            'servicioId': ?f.servicioId,
            'soloSinCubrir': f.soloSinCubrir,
          },
        });
        return [for (final j in r.data!) TurnoDto.fromJson(j as Map<String, dynamic>)];
      });

  /// Crea un turno de un servicio en una fecha (sus plazas salen de la configuración del servicio).
  Future<void> crearTurno(
          {required String servicioId, required DateTime fecha, required String tipoTurnoId, String? puestoId, String? especialidadId}) =>
      protegerApi(() => _dio.post<void>('/api/turnos', data: {
            'servicioId': servicioId,
            'fecha': fechaParaApi(fecha),
            'tipoTurnoId': tipoTurnoId,
            'puestoId': ?puestoId,
            'especialidadId': ?especialidadId,
          }));

  Future<void> eliminarTurno(String id) => protegerApi(() => _dio.delete<void>('/api/turnos/$id'));

  Future<List<CandidatoDto>> candidatos(String necesidadId) => protegerApi(() async {
        final r = await _dio.get<List<dynamic>>('/api/necesidades/$necesidadId/candidatos');
        return [for (final j in r.data!) CandidatoDto.fromJson(j as Map<String, dynamic>)];
      });

  Future<ResultadoAsignacionDto> asignar(String necesidadId, String profesionalId) => protegerApi(() async {
        final r = await _dio.post<Map<String, dynamic>>('/api/necesidades/$necesidadId/asignaciones', data: {'profesionalId': profesionalId});
        return ResultadoAsignacionDto.fromJson(r.data!);
      });

  Future<void> quitarAsignacion(String id) => protegerApi(() => _dio.delete<void>('/api/asignaciones/$id'));
}

final planificacionRepositorioProvider = Provider((ref) => PlanificacionRepositorio(ref.watch(clienteApiProvider)));

final turnosProvider = FutureProvider.autoDispose.family<List<TurnoDto>, FiltroCalendario>(
  (ref, f) => ref.watch(planificacionRepositorioProvider).turnos(f),
);
