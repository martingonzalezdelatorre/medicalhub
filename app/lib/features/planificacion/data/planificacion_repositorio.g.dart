// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'planificacion_repositorio.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AsignacionDto _$AsignacionDtoFromJson(Map<String, dynamic> json) =>
    AsignacionDto(
      id: json['id'] as String,
      profesionalId: json['profesionalId'] as String,
      profesional: json['profesional'] as String,
      estado: json['estado'] as String,
    );

NecesidadDto _$NecesidadDtoFromJson(Map<String, dynamic> json) => NecesidadDto(
  id: json['id'] as String,
  numeroPlazas: (json['numeroPlazas'] as num).toInt(),
  categoriaProfesionalId: json['categoriaProfesionalId'] as String?,
  categoria: json['categoria'] as String?,
  asignaciones: (json['asignaciones'] as List<dynamic>)
      .map((e) => AsignacionDto.fromJson(e as Map<String, dynamic>))
      .toList(),
);

TurnoDto _$TurnoDtoFromJson(Map<String, dynamic> json) => TurnoDto(
  id: json['id'] as String,
  fecha: json['fecha'] as String,
  inicioLocal: json['inicioLocal'] as String,
  finLocal: json['finLocal'] as String,
  cruzaMedianoche: json['cruzaMedianoche'] as bool,
  duracionHoras: (json['duracionHoras'] as num).toDouble(),
  centroId: json['centroId'] as String,
  centro: json['centro'] as String,
  servicioId: json['servicioId'] as String,
  servicio: json['servicio'] as String,
  tipoTurnoId: json['tipoTurnoId'] as String,
  tipoTurno: json['tipoTurno'] as String,
  esGuardia: json['esGuardia'] as bool,
  necesidades: (json['necesidades'] as List<dynamic>)
      .map((e) => NecesidadDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  plazasTotales: (json['plazasTotales'] as num).toInt(),
  plazasCubiertas: (json['plazasCubiertas'] as num).toInt(),
  plazasExcedidas: (json['plazasExcedidas'] as num?)?.toInt() ?? 0,
  puestoId: json['puestoId'] as String?,
  puesto: json['puesto'] as String?,
  especialidadId: json['especialidadId'] as String?,
  especialidad: json['especialidad'] as String?,
  esUrgencia: json['esUrgencia'] as bool? ?? false,
);

ResultadoAsignacionDto _$ResultadoAsignacionDtoFromJson(
  Map<String, dynamic> json,
) => ResultadoAsignacionDto(id: json['id'] as String);

CandidatoDto _$CandidatoDtoFromJson(Map<String, dynamic> json) => CandidatoDto(
  profesionalId: json['profesionalId'] as String,
  nombreCompleto: json['nombreCompleto'] as String,
  elegible: json['elegible'] as bool,
  libre: json['libre'] as bool,
  motivos: (json['motivos'] as List<dynamic>).map((e) => e as String).toList(),
);
