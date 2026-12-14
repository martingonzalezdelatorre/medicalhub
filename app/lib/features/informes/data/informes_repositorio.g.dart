// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'informes_repositorio.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TurnoSinCubrirDto _$TurnoSinCubrirDtoFromJson(Map<String, dynamic> json) =>
    TurnoSinCubrirDto(
      turnoId: json['turnoId'] as String,
      fecha: json['fecha'] as String,
      turno: json['turno'] as String,
      servicio: json['servicio'] as String,
      centro: json['centro'] as String,
      plazasLibres: (json['plazasLibres'] as num).toInt(),
    );

SemaforoCoberturaDto _$SemaforoCoberturaDtoFromJson(
  Map<String, dynamic> json,
) => SemaforoCoberturaDto(
  verde: (json['verde'] as num).toInt(),
  amarillo: (json['amarillo'] as num).toInt(),
  rojo: (json['rojo'] as num).toInt(),
);

TurnoSemaforoDto _$TurnoSemaforoDtoFromJson(Map<String, dynamic> json) =>
    TurnoSemaforoDto(
      turnoId: json['turnoId'] as String,
      fecha: json['fecha'] as String,
      turno: json['turno'] as String,
      servicio: json['servicio'] as String,
      centro: json['centro'] as String,
      estado: json['estado'] as String,
      detalle: json['detalle'] as String,
    );

PendientesGestionDto _$PendientesGestionDtoFromJson(
  Map<String, dynamic> json,
) => PendientesGestionDto(
  vacantesAbiertas: (json['vacantesAbiertas'] as num).toInt(),
  ausenciasSolicitadas: (json['ausenciasSolicitadas'] as num).toInt(),
  ofertasPorAprobar: (json['ofertasPorAprobar'] as num).toInt(),
  disponibilidadesPendientes: (json['disponibilidadesPendientes'] as num)
      .toInt(),
);

DashboardGestionDto _$DashboardGestionDtoFromJson(Map<String, dynamic> json) =>
    DashboardGestionDto(
      desde: json['desde'] as String,
      hasta: json['hasta'] as String,
      plazasTotales: (json['plazasTotales'] as num).toInt(),
      plazasCubiertas: (json['plazasCubiertas'] as num).toInt(),
      proximosSinCubrir: (json['proximosSinCubrir'] as List<dynamic>)
          .map((e) => TurnoSinCubrirDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      pendientes: json['pendientes'] == null
          ? null
          : PendientesGestionDto.fromJson(
              json['pendientes'] as Map<String, dynamic>,
            ),
      semaforo: json['semaforo'] == null
          ? null
          : SemaforoCoberturaDto.fromJson(
              json['semaforo'] as Map<String, dynamic>,
            ),
      atencion:
          (json['atencion'] as List<dynamic>?)
              ?.map((e) => TurnoSemaforoDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );

ProximoTurnoDto _$ProximoTurnoDtoFromJson(Map<String, dynamic> json) =>
    ProximoTurnoDto(
      asignacionId: json['asignacionId'] as String,
      fecha: json['fecha'] as String,
      turno: json['turno'] as String,
      servicio: json['servicio'] as String,
      centro: json['centro'] as String,
    );

DashboardProfesionalDto _$DashboardProfesionalDtoFromJson(
  Map<String, dynamic> json,
) => DashboardProfesionalDto(
  proximosTurnos: (json['proximosTurnos'] as List<dynamic>)
      .map((e) => ProximoTurnoDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  horasPlanificadasMesMin: (json['horasPlanificadasMesMin'] as num).toInt(),
  ofertasPendientes: (json['ofertasPendientes'] as num).toInt(),
  ausenciasSolicitadas: (json['ausenciasSolicitadas'] as num).toInt(),
);

DashboardDto _$DashboardDtoFromJson(Map<String, dynamic> json) => DashboardDto(
  gestion: json['gestion'] == null
      ? null
      : DashboardGestionDto.fromJson(json['gestion'] as Map<String, dynamic>),
  profesional: json['profesional'] == null
      ? null
      : DashboardProfesionalDto.fromJson(
          json['profesional'] as Map<String, dynamic>,
        ),
);

AjusteHorasDto _$AjusteHorasDtoFromJson(Map<String, dynamic> json) =>
    AjusteHorasDto(
      minutos: (json['minutos'] as num).toInt(),
      motivo: json['motivo'] as String,
      usuario: json['usuario'] as String,
      fecha: DateTime.parse(json['fecha'] as String),
    );

LineaHorasDto _$LineaHorasDtoFromJson(Map<String, dynamic> json) =>
    LineaHorasDto(
      asignacionId: json['asignacionId'] as String,
      profesionalId: json['profesionalId'] as String,
      profesional: json['profesional'] as String,
      fecha: json['fecha'] as String,
      turno: json['turno'] as String,
      servicio: json['servicio'] as String,
      centro: json['centro'] as String,
      esGuardia: json['esGuardia'] as bool,
      inicioUtc: DateTime.parse(json['inicioUtc'] as String),
      finUtc: DateTime.parse(json['finUtc'] as String),
      planificadasMin: (json['planificadasMin'] as num).toInt(),
      nocturnasPlanMin: (json['nocturnasPlanMin'] as num).toInt(),
      registroId: json['registroId'] as String?,
      inicioRealUtc: json['inicioRealUtc'] == null
          ? null
          : DateTime.parse(json['inicioRealUtc'] as String),
      finRealUtc: json['finRealUtc'] == null
          ? null
          : DateTime.parse(json['finRealUtc'] as String),
      realesMin: (json['realesMin'] as num?)?.toInt(),
      nocturnasRealMin: (json['nocturnasRealMin'] as num?)?.toInt(),
      ajustesMin: (json['ajustesMin'] as num).toInt(),
      efectivasMin: (json['efectivasMin'] as num?)?.toInt(),
      ajustes:
          (json['ajustes'] as List<dynamic>?)
              ?.map((e) => AjusteHorasDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

FilaInformeHorasDto _$FilaInformeHorasDtoFromJson(Map<String, dynamic> json) =>
    FilaInformeHorasDto(
      profesionalId: json['profesionalId'] as String,
      profesional: json['profesional'] as String,
      turnos: (json['turnos'] as num).toInt(),
      guardias: (json['guardias'] as num).toInt(),
      planificadasMin: (json['planificadasMin'] as num).toInt(),
      nocturnasPlanMin: (json['nocturnasPlanMin'] as num).toInt(),
      turnosRegistrados: (json['turnosRegistrados'] as num).toInt(),
      realesMin: (json['realesMin'] as num).toInt(),
      nocturnasRealMin: (json['nocturnasRealMin'] as num).toInt(),
      ajustesMin: (json['ajustesMin'] as num).toInt(),
      efectivasMin: (json['efectivasMin'] as num).toInt(),
      ordinariasPlanMin: (json['ordinariasPlanMin'] as num?)?.toInt() ?? 0,
      guardiasPlanMin: (json['guardiasPlanMin'] as num?)?.toInt() ?? 0,
      extraordinariasPlanMin:
          (json['extraordinariasPlanMin'] as num?)?.toInt() ?? 0,
      turnosExtra: (json['turnosExtra'] as num?)?.toInt() ?? 0,
      turnosExtraMin: (json['turnosExtraMin'] as num?)?.toInt() ?? 0,
      ordinariasEfectivasMin:
          (json['ordinariasEfectivasMin'] as num?)?.toInt() ?? 0,
      guardiasEfectivasMin:
          (json['guardiasEfectivasMin'] as num?)?.toInt() ?? 0,
      extraordinariasEfectivasMin:
          (json['extraordinariasEfectivasMin'] as num?)?.toInt() ?? 0,
    );

InformeHorasDto _$InformeHorasDtoFromJson(Map<String, dynamic> json) =>
    InformeHorasDto(
      filas: (json['filas'] as List<dynamic>)
          .map((e) => FilaInformeHorasDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: FilaInformeHorasDto.fromJson(
        json['total'] as Map<String, dynamic>,
      ),
    );

FilaInformeCoberturaDto _$FilaInformeCoberturaDtoFromJson(
  Map<String, dynamic> json,
) => FilaInformeCoberturaDto(
  servicio: json['servicio'] as String,
  centro: json['centro'] as String,
  plazas: (json['plazas'] as num).toInt(),
  cubiertas: (json['cubiertas'] as num).toInt(),
  libres: (json['libres'] as num).toInt(),
  porcentajeCobertura: (json['porcentajeCobertura'] as num).toDouble(),
  vacantesAbiertas: (json['vacantesAbiertas'] as num).toInt(),
);

InformeCoberturaDto _$InformeCoberturaDtoFromJson(Map<String, dynamic> json) =>
    InformeCoberturaDto(
      filas: (json['filas'] as List<dynamic>)
          .map(
            (e) => FilaInformeCoberturaDto.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      total: FilaInformeCoberturaDto.fromJson(
        json['total'] as Map<String, dynamic>,
      ),
    );

FilaInformeCostesDto _$FilaInformeCostesDtoFromJson(
  Map<String, dynamic> json,
) => FilaInformeCostesDto(
  servicioId: json['servicioId'] as String,
  servicio: json['servicio'] as String,
  centro: json['centro'] as String,
  profesionales: (json['profesionales'] as num).toInt(),
  minutos: (json['minutos'] as num).toInt(),
  costeTurnos: (json['costeTurnos'] as num).toDouble(),
  costeTurnosExtra: (json['costeTurnosExtra'] as num).toDouble(),
  sinTarifa: (json['sinTarifa'] as num).toInt(),
  costeTotal: (json['costeTotal'] as num).toDouble(),
  costePorHora: (json['costePorHora'] as num?)?.toDouble(),
);

InformeCostesDto _$InformeCostesDtoFromJson(Map<String, dynamic> json) =>
    InformeCostesDto(
      filas: (json['filas'] as List<dynamic>)
          .map((e) => FilaInformeCostesDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: FilaInformeCostesDto.fromJson(
        json['total'] as Map<String, dynamic>,
      ),
    );

FilaRetribucionDto _$FilaRetribucionDtoFromJson(Map<String, dynamic> json) =>
    FilaRetribucionDto(
      profesionalId: json['profesionalId'] as String,
      profesional: json['profesional'] as String,
      categoria: json['categoria'] as String,
      turnos: (json['turnos'] as num).toInt(),
      minutos: (json['minutos'] as num).toInt(),
      importeTurnos: (json['importeTurnos'] as num?)?.toDouble(),
      importeTurnosExtra: (json['importeTurnosExtra'] as num?)?.toDouble(),
      salarioMensual: (json['salarioMensual'] as num?)?.toDouble(),
      sinTarifa: (json['sinTarifa'] as num).toInt(),
      total: (json['total'] as num?)?.toDouble(),
    );

TotalesRetribucionDto _$TotalesRetribucionDtoFromJson(
  Map<String, dynamic> json,
) => TotalesRetribucionDto(
  profesionales: (json['profesionales'] as num).toInt(),
  turnos: (json['turnos'] as num).toInt(),
  minutos: (json['minutos'] as num).toInt(),
  importeTurnos: (json['importeTurnos'] as num).toDouble(),
  importeTurnosExtra: (json['importeTurnosExtra'] as num).toDouble(),
  salarios: (json['salarios'] as num).toDouble(),
  sinTarifa: (json['sinTarifa'] as num).toInt(),
  sinSalario: (json['sinSalario'] as num).toInt(),
  total: (json['total'] as num).toDouble(),
);

GrupoRetribucionDto _$GrupoRetribucionDtoFromJson(Map<String, dynamic> json) =>
    GrupoRetribucionDto(
      grupo: json['grupo'] as String?,
      nombre: json['nombre'] as String,
      filas: (json['filas'] as List<dynamic>)
          .map((e) => FilaRetribucionDto.fromJson(e as Map<String, dynamic>))
          .toList(),
      totales: TotalesRetribucionDto.fromJson(
        json['totales'] as Map<String, dynamic>,
      ),
    );

BloqueRetribucionDto _$BloqueRetribucionDtoFromJson(
  Map<String, dynamic> json,
) => BloqueRetribucionDto(
  regimen: json['regimen'] as String?,
  nombre: json['nombre'] as String,
  grupos: (json['grupos'] as List<dynamic>)
      .map((e) => GrupoRetribucionDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  totales: TotalesRetribucionDto.fromJson(
    json['totales'] as Map<String, dynamic>,
  ),
);

InformeRetribucionesDto _$InformeRetribucionesDtoFromJson(
  Map<String, dynamic> json,
) => InformeRetribucionesDto(
  bloques: (json['bloques'] as List<dynamic>)
      .map((e) => BloqueRetribucionDto.fromJson(e as Map<String, dynamic>))
      .toList(),
  total: TotalesRetribucionDto.fromJson(json['total'] as Map<String, dynamic>),
);
