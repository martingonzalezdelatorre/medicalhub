import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';

/// Precio por hora de cada perfil profesional (valora los turnos extra).
class TarifasHoraRepositorio {
  TarifasHoraRepositorio(this._dio);

  final Dio _dio;

  /// Importe por hora indexado por id de perfil (los perfiles sin tarifa no aparecen).
  Future<Map<String, double>> listar() => protegerApi(() async {
        final r = await _dio.get<List<dynamic>>('/api/tarifas-hora');
        return {for (final j in r.data!) (j as Map<String, dynamic>)['categoriaProfesionalId'] as String: (j['importePorHora'] as num).toDouble()};
      });

  Future<void> establecer(String categoriaId, double importePorHora) =>
      protegerApi(() => _dio.put<void>('/api/tarifas-hora/$categoriaId', data: {'importePorHora': importePorHora}));

  Future<void> eliminar(String categoriaId) => protegerApi(() => _dio.delete<void>('/api/tarifas-hora/$categoriaId'));
}

final tarifasHoraRepositorioProvider = Provider((ref) => TarifasHoraRepositorio(ref.watch(clienteApiProvider)));

final tarifasHoraProvider = FutureProvider.autoDispose<Map<String, double>>((ref) => ref.watch(tarifasHoraRepositorioProvider).listar());
