import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/api/cliente_api.dart';
import '../../../core/errores/fallo_api.dart';
import '../../planificacion/data/planificacion_repositorio.dart' show fechaParaApi;

/// Posición GPS registrada al fichar la entrada o la salida.
class UbicacionFichaje {
  const UbicacionFichaje({required this.latitud, required this.longitud, this.precisionMetros, this.fueraDeZona});

  final double latitud;
  final double longitud;
  final double? precisionMetros;
  final bool? fueraDeZona;

  String get coordenadas => '${latitud.toStringAsFixed(6)}, ${longitud.toStringAsFixed(6)}';
}

/// Fichaje de un profesional visto por quien supervisa (administración, RR. HH. o responsable de hospital).
class FichajePersonalDto {
  const FichajePersonalDto({
    required this.id,
    required this.profesional,
    required this.servicio,
    required this.centro,
    required this.esTurnoExtra,
    required this.estado,
    required this.inicioUtc,
    this.finUtc,
    this.entrada,
    this.salida,
    this.centroPunto,
    this.centroRadioMetros,
  });

  factory FichajePersonalDto.fromJson(Map<String, dynamic> j) {
    UbicacionFichaje? ubicacion(String p, bool? fuera) => j['${p}Latitud'] == null || j['${p}Longitud'] == null
        ? null
        : UbicacionFichaje(
            latitud: (j['${p}Latitud'] as num).toDouble(),
            longitud: (j['${p}Longitud'] as num).toDouble(),
            precisionMetros: (j['${p}PrecisionMetros'] as num?)?.toDouble(),
            fueraDeZona: fuera,
          );
    return FichajePersonalDto(
      id: j['id'] as String,
      profesional: j['profesional'] as String,
      servicio: j['servicio'] as String,
      centro: j['centro'] as String,
      esTurnoExtra: j['esTurnoExtra'] as bool,
      estado: j['estado'] as String,
      inicioUtc: DateTime.parse(j['inicioUtc'] as String),
      finUtc: j['finUtc'] == null ? null : DateTime.parse(j['finUtc'] as String),
      entrada: ubicacion('entrada', j['entradaFueraDeZona'] as bool?),
      salida: ubicacion('salida', j['salidaFueraDeZona'] as bool?),
      centroPunto: j['centroLatitud'] == null || j['centroLongitud'] == null ? null : LatLng((j['centroLatitud'] as num).toDouble(), (j['centroLongitud'] as num).toDouble()),
      centroRadioMetros: (j['centroRadioMetros'] as num?)?.toInt(),
    );
  }

  final String id;
  final String profesional;
  final String servicio;
  final String centro;
  final bool esTurnoExtra;
  final String estado;
  final DateTime inicioUtc;
  final DateTime? finUtc;
  final UbicacionFichaje? entrada;
  final UbicacionFichaje? salida;
  final LatLng? centroPunto;
  final int? centroRadioMetros;

  bool get abierto => estado == 'EnCurso' || estado == 'EnPausa';
}

class FichajesPersonalRepositorio {
  FichajesPersonalRepositorio(this._ref);
  final Ref _ref;

  Future<List<FichajePersonalDto>> listar(DateTime desde, DateTime hasta, {String? centroId}) => protegerApi(() async {
        final r = await _ref
            .read(clienteApiProvider)
            .get<List<dynamic>>('/api/fichajes', queryParameters: {'desde': fechaParaApi(desde), 'hasta': fechaParaApi(hasta), 'centroId': ?centroId});
        return [for (final j in r.data!) FichajePersonalDto.fromJson(j as Map<String, dynamic>)];
      });
}

final fichajesPersonalRepositorioProvider = Provider((ref) => FichajesPersonalRepositorio(ref));

/// Listado de fichajes entre dos fechas (inclusivas), de todos los hospitales o solo de uno.
final fichajesPersonalProvider = FutureProvider.autoDispose.family<List<FichajePersonalDto>, (DateTime, DateTime, String?)>(
  (ref, r) => ref.watch(fichajesPersonalRepositorioProvider).listar(r.$1, r.$2, centroId: r.$3),
  retry: (_, _) => null,
);

/// Dónde se fichó respecto al centro: dentro de la geovalla, a cierta distancia, o sin datos para comparar.
String situacionRespectoAlCentro(FichajePersonalDto f, UbicacionFichaje u) {
  final c = f.centroPunto;
  if (c == null) return 'centro sin ubicación';
  final m = const Distance()(c, LatLng(u.latitud, u.longitud)).round();
  final radio = f.centroRadioMetros;
  if (radio != null && m <= radio) return 'dentro del centro (a $m m del punto central)';
  return m >= 1000 ? 'a ${(m / 1000).toStringAsFixed(1)} km del centro' : 'a $m m del centro';
}

/// Situación de un fichaje en el control horario. Verde = en el hospital (trabajando o jornada completada);
/// naranja = alguna marca fuera de la zona del hospital (fuera de jornada); gris = sin ubicación que comprobar.
enum SituacionHoraria { trabajando, enPausa, completada, fueraDeJornada, sinUbicacion }

extension SituacionDeFichaje on FichajePersonalDto {
  SituacionHoraria get situacion {
    final fuera = entrada?.fueraDeZona == true || salida?.fueraDeZona == true;
    if (fuera) return SituacionHoraria.fueraDeJornada;
    if (entrada == null) return SituacionHoraria.sinUbicacion;
    if (estado == 'EnPausa') return SituacionHoraria.enPausa;
    return abierto ? SituacionHoraria.trabajando : SituacionHoraria.completada;
  }
}
