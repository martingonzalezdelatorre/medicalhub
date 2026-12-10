import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';
import '../../planificacion/data/planificacion_repositorio.dart' show fechaDeApi, fechaParaApi;

/// Turno extra pendiente de resolver (visto por quien aprueba).
class TurnoExtraDto {
  const TurnoExtraDto({
    required this.id,
    required this.profesional,
    required this.categoria,
    required this.servicio,
    required this.centro,
    required this.fecha,
    required this.inicio,
    required this.fin,
    required this.cruzaMedianoche,
    required this.horas,
    required this.esMedioTurno,
    required this.origenFichaje,
    required this.estado,
    this.motivo,
    this.importePorHora,
    this.importe,
    this.motivoResolucion,
  });

  factory TurnoExtraDto.fromJson(Map<String, dynamic> j) => TurnoExtraDto(
        id: j['id'] as String,
        profesional: j['profesional'] as String,
        categoria: j['categoria'] as String,
        servicio: j['servicio'] as String,
        centro: j['centro'] as String,
        fecha: fechaDeApi(j['fecha'] as String),
        inicio: j['inicioLocal'] as String,
        fin: j['finLocal'] as String,
        cruzaMedianoche: j['cruzaMedianoche'] as bool,
        horas: (j['horas'] as num).toDouble(),
        esMedioTurno: j['esMedioTurno'] as bool,
        origenFichaje: j['origen'] == 'Fichaje',
        estado: j['estado'] as String,
        motivo: j['motivo'] as String?,
        importePorHora: (j['importePorHora'] as num?)?.toDouble(),
        importe: (j['importe'] as num?)?.toDouble(),
        motivoResolucion: j['motivoResolucion'] as String?,
      );

  final String id;
  final String profesional;
  final String categoria;
  final String servicio;
  final String centro;
  final DateTime fecha;
  final String inicio;
  final String fin;
  final bool cruzaMedianoche;
  final double horas;
  final bool esMedioTurno;

  /// true = lo generó el fichaje del profesional; false = lo añadió él a mano.
  final bool origenFichaje;
  final String estado;
  final String? motivo;
  final double? importePorHora;
  final double? importe;

  /// Motivo con el que se rechazó (solo si fue rechazado).
  final String? motivoResolucion;
}

class TurnosExtraRepositorio {
  TurnosExtraRepositorio(this._dio);

  final Dio _dio;

  Future<List<TurnoExtraDto>> pendientes() => protegerApi(() async {
        final r = await _dio.get<List<dynamic>>('/api/turnos-extra');
        return [for (final j in r.data!) TurnoExtraDto.fromJson(j as Map<String, dynamic>)];
      });

  /// Todos los turnos extra del periodo en cualquier estado (la API devuelve por defecto solo los pendientes), los más recientes primero.
  Future<List<TurnoExtraDto>> solicitados(DateTime desde, DateTime hasta) => protegerApi(() async {
        Future<List<TurnoExtraDto>> deEstado(String estado) async {
          final r = await _dio.get<List<dynamic>>('/api/turnos-extra', queryParameters: {'estado': estado, 'desde': fechaParaApi(desde), 'hasta': fechaParaApi(hasta)});
          return [for (final j in r.data!) TurnoExtraDto.fromJson(j as Map<String, dynamic>)];
        }

        final partes = await Future.wait([deEstado('Pendiente'), deEstado('Aprobado'), deEstado('Rechazado')]);
        return [for (final p in partes) ...p]..sort((a, b) => b.fecha.compareTo(a.fecha));
      });

  Future<void> aprobar(String id) => protegerApi(() => _dio.post<void>('/api/turnos-extra/$id/aprobar'));

  Future<void> rechazar(String id, String motivo) => protegerApi(() => _dio.post<void>('/api/turnos-extra/$id/rechazar', data: {'motivo': motivo}));
}

final turnosExtraRepositorioProvider = Provider((ref) => TurnosExtraRepositorio(ref.watch(clienteApiProvider)));

final turnosExtraPendientesProvider = FutureProvider.autoDispose<List<TurnoExtraDto>>((ref) => ref.watch(turnosExtraRepositorioProvider).pendientes());

/// Turnos extra solicitados entre dos fechas, en cualquier estado.
final turnosExtraSolicitadosProvider = FutureProvider.autoDispose.family<List<TurnoExtraDto>, (DateTime, DateTime)>(
  (ref, r) => ref.watch(turnosExtraRepositorioProvider).solicitados(r.$1, r.$2),
);
