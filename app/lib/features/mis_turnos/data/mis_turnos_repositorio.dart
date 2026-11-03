import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';
import '../../planificacion/data/planificacion_repositorio.dart'
    show fechaDeApi, fechaParaApi;

enum ClaseTurno { completo, medio, doble }

enum EstadoExtra { pendiente, aprobado, rechazado }

class TurnoHecho {
  const TurnoHecho({
    required this.id,
    required this.fecha,
    required this.inicio,
    required this.fin,
    required this.cruzaMedianoche,
    required this.horas,
    required this.centro,
    required this.servicio,
    required this.tipoTurno,
    required this.esGuardia,
    required this.clase,
    required this.realizado,
    this.esExtra = false,
    this.estadoExtra,
    this.importe,
  });

  factory TurnoHecho.fromJson(Map<String, dynamic> j) => TurnoHecho(
    id: j['turnoId'] as String,
    fecha: fechaDeApi(j['fecha'] as String),
    inicio: j['inicioLocal'] as String,
    fin: j['finLocal'] as String,
    cruzaMedianoche: j['cruzaMedianoche'] as bool,
    horas: (j['duracionHoras'] as num).toDouble(),
    centro: j['centro'] as String,
    servicio: j['servicio'] as String,
    tipoTurno: j['tipoTurno'] as String,
    esGuardia: j['esGuardia'] as bool,
    clase: switch (j['clase']) {
      'Medio' => ClaseTurno.medio,
      'Doble' => ClaseTurno.doble,
      _ => ClaseTurno.completo,
    },
    realizado: j['realizado'] as bool,
    esExtra: j['esExtra'] as bool,
    estadoExtra: switch (j['estadoExtra']) {
      'Pendiente' => EstadoExtra.pendiente,
      'Aprobado' => EstadoExtra.aprobado,
      'Rechazado' => EstadoExtra.rechazado,
      _ => null,
    },
    importe: (j['importe'] as num?)?.toDouble(),
  );

  final String id;
  final DateTime fecha;
  final String inicio;
  final String fin;
  final bool cruzaMedianoche;
  final double horas;
  final String centro;
  final String servicio;
  final String tipoTurno;
  final bool esGuardia;
  final ClaseTurno clase;
  final bool realizado;

  /// Turno hecho fuera de la planificación; solo computa si está aprobado.
  final bool esExtra;
  final EstadoExtra? estadoExtra;
  final double? importe;
}

/// Resumen de los turnos de un periodo. Los «hechos» ya terminaron; el resto están pendientes.
class ResumenTurnos {
  const ResumenTurnos({
    this.hechos = 0,
    this.completos = 0,
    this.medios = 0,
    this.dobles = 0,
    this.diasDobles = 0,
    this.horas = 0,
    this.pendientes = 0,
    this.horasPendientes = 0,
    this.extrasPendientesAprobacion = 0,
    this.importeExtras = 0,
    this.noPlanificados = 0,
    this.horasNoPlanificadas = 0,
  });

  factory ResumenTurnos.de(Iterable<TurnoHecho> turnos) {
    final lista = turnos.toList();
    final hechos = lista.where((t) => t.realizado).toList();
    // Pendientes: turnos planificados que aún no han terminado. Los extra se cuentan aparte y los rechazados no cuentan.
    final pendientes = lista.where((t) => !t.realizado && !t.esExtra);
    int cuenta(ClaseTurno c) => hechos.where((t) => t.clase == c).length;
    return ResumenTurnos(
      hechos: hechos.length,
      completos: cuenta(ClaseTurno.completo),
      medios: cuenta(ClaseTurno.medio),
      dobles: cuenta(ClaseTurno.doble),
      diasDobles: hechos
          .where((t) => t.clase == ClaseTurno.doble)
          .map((t) => t.fecha)
          .toSet()
          .length,
      horas: hechos.fold(0.0, (s, t) => s + t.horas),
      pendientes: pendientes.length,
      horasPendientes: pendientes.fold(0.0, (s, t) => s + t.horas),
      extrasPendientesAprobacion: lista
          .where((t) => t.esExtra && t.estadoExtra == EstadoExtra.pendiente)
          .length,
      importeExtras: hechos
          .where((t) => t.esExtra)
          .fold(0.0, (s, t) => s + (t.importe ?? 0)),
      noPlanificados: hechos.where((t) => t.esExtra).length,
      horasNoPlanificadas: hechos
          .where((t) => t.esExtra)
          .fold(0.0, (s, t) => s + t.horas),
    );
  }

  final int hechos;
  final int completos;
  final int medios;
  final int dobles;
  final int diasDobles;
  final double horas;
  final int pendientes;
  final double horasPendientes;
  final int extrasPendientesAprobacion;

  /// Importe de los turnos extra aprobados (horas × precio por hora de su perfil).
  final double importeExtras;

  /// Turnos hechos que no estaban planificados (extra aprobados), con sus horas; ya están incluidos en los demás totales.
  final int noPlanificados;
  final double horasNoPlanificadas;
}

class MisTurnosRepositorio {
  MisTurnosRepositorio(this._dio);

  final Dio _dio;

  Future<List<TurnoHecho>> turnos(DateTime desde, DateTime hasta) =>
      protegerApi(() async {
        final r = await _dio.get<List<dynamic>>(
          '/api/mis-turnos',
          queryParameters: {
            'desde': fechaParaApi(desde),
            'hasta': fechaParaApi(hasta),
          },
        );
        return [
          for (final j in r.data!)
            TurnoHecho.fromJson(j as Map<String, dynamic>),
        ];
      });

  /// Añade un turno ya terminado que no estaba planificado; queda pendiente de aprobación.
  Future<void> solicitarExtra({
    required DateTime fecha,
    required String inicio,
    required String fin,
    String? motivo,
  }) => protegerApi(
    () => _dio.post<void>(
      '/api/turnos-extra',
      data: {
        'fecha': fechaParaApi(fecha),
        'inicio': inicio,
        'fin': fin,
        if (motivo != null && motivo.trim().isNotEmpty) 'motivo': motivo.trim(),
      },
    ),
  );
}

final misTurnosRepositorioProvider = Provider(
  (ref) => MisTurnosRepositorio(ref.watch(clienteApiProvider)),
);

/// Clave (desde, hasta) como texto para que el `family` compare por valor.
final misTurnosProvider = FutureProvider.autoDispose
    .family<List<TurnoHecho>, (DateTime, DateTime)>(
      (ref, r) => ref.watch(misTurnosRepositorioProvider).turnos(r.$1, r.$2),
    );
