import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';

class CompaneroHoy {
  const CompaneroHoy({required this.nombre, this.telefono, required this.categoria});
  factory CompaneroHoy.fromJson(Map<String, dynamic> j) =>
      CompaneroHoy(nombre: j['nombre'] as String, telefono: j['telefono'] as String?, categoria: (j['categoria'] as String?) ?? '');
  final String nombre;
  final String? telefono;
  final String categoria;
}

class TurnoHoy {
  const TurnoHoy({required this.centro, required this.servicio, required this.tipoTurno, required this.inicio, required this.fin, required this.companeros});
  factory TurnoHoy.fromJson(Map<String, dynamic> j) => TurnoHoy(
        centro: j['centro'] as String,
        servicio: j['servicio'] as String,
        tipoTurno: j['tipoTurno'] as String,
        inicio: j['inicioLocal'] as String,
        fin: j['finLocal'] as String,
        companeros: [for (final c in j['companeros'] as List<dynamic>) CompaneroHoy.fromJson(c as Map<String, dynamic>)],
      );
  final String centro;
  final String servicio;
  final String tipoTurno;
  final String inicio;
  final String fin;
  final List<CompaneroHoy> companeros;
}

class RegistroAuditoria {
  const RegistroAuditoria({required this.fecha, this.usuario, required this.entidad, required this.accion, this.cambios});
  factory RegistroAuditoria.fromJson(Map<String, dynamic> j) => RegistroAuditoria(
        fecha: DateTime.parse(j['fecha'] as String),
        usuario: j['usuario'] as String?,
        entidad: j['entidad'] as String,
        accion: j['accion'] as String,
        cambios: j['cambios'] as String?,
      );
  final DateTime fecha;
  final String? usuario;
  final String entidad;
  final String accion;
  final String? cambios;
}

class SaldoAusencias {
  const SaldoAusencias({required this.anual, required this.aprobadas, required this.pendientes, required this.restantes});
  final int anual;
  final int aprobadas;
  final int pendientes;
  final int restantes;
}

class PortalRepositorio {
  PortalRepositorio(this._dio);
  final Dio _dio;

  Future<List<TurnoHoy>> quienTrabajaHoy() => protegerApi(() async {
        final r = await _dio.get<List<dynamic>>('/api/quien-trabaja-hoy');
        return [for (final j in r.data!) TurnoHoy.fromJson(j as Map<String, dynamic>)];
      });

  Future<SaldoAusencias> miSaldo() => protegerApi(() async {
        final r = await _dio.get<Map<String, dynamic>>('/api/mi-saldo-ausencias');
        final j = r.data!;
        return SaldoAusencias(
            anual: j['diasVacacionesAnio'] as int,
            aprobadas: j['vacacionesAprobadas'] as int,
            pendientes: j['vacacionesPendientes'] as int,
            restantes: j['vacacionesRestantes'] as int);
      });

  Future<String?> miTelefono() => protegerApi(() async {
        final r = await _dio.get<Map<String, dynamic>>('/api/profesionales/mi-perfil');
        return r.data!['telefono'] as String?;
      });

  Future<void> actualizarContacto({String? telefono, String? preferencias}) =>
      protegerApi(() => _dio.put<void>('/api/mi-contacto', data: {'telefono': telefono, 'preferencias': preferencias}));

  Future<Uint8List> calendarioIcs(String desde, String hasta) => protegerApi(() async {
        final r = await _dio.get<List<int>>('/api/mi-calendario.ics',
            queryParameters: {'desde': desde, 'hasta': hasta}, options: Options(responseType: ResponseType.bytes));
        return Uint8List.fromList(r.data!);
      });

  Future<List<RegistroAuditoria>> auditoria({String? desde, String? hasta, String? entidad}) => protegerApi(() async {
        final r = await _dio.get<List<dynamic>>('/api/auditoria', queryParameters: {
          'desde': ?desde,
          'hasta': ?hasta,
          if (entidad != null && entidad.isNotEmpty) 'entidad': entidad,
          'max': 300,
        });
        return [for (final j in r.data!) RegistroAuditoria.fromJson(j as Map<String, dynamic>)];
      });
}

final portalRepositorioProvider = Provider((ref) => PortalRepositorio(ref.watch(clienteApiProvider)));

final quienTrabajaHoyProvider = FutureProvider.autoDispose<List<TurnoHoy>>((ref) => ref.watch(portalRepositorioProvider).quienTrabajaHoy());

final miSaldoProvider = FutureProvider.autoDispose<SaldoAusencias>((ref) => ref.watch(portalRepositorioProvider).miSaldo());

final auditoriaProvider = FutureProvider.autoDispose<List<RegistroAuditoria>>((ref) => ref.watch(portalRepositorioProvider).auditoria());
