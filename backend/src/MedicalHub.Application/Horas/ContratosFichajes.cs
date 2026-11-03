using MedicalHub.Domain.Horas;

namespace MedicalHub.Application.Horas;

/// <summary>Posición del dispositivo. Ambas coordenadas o ninguna; sin ubicación el fichaje se admite pero queda como «sin ubicación».</summary>
/// <param name="TurnoExtra">Solo en la entrada: ficha sin tener turno planificado; al salir se genera un turno extra pendiente de aprobación.</param>
public sealed record SolicitudFichaje(double? Latitud, double? Longitud, double? PrecisionMetros, bool TurnoExtra = false);

public sealed record SolicitudGeovalla(double? Latitud, double? Longitud, int? RadioMetros);

public sealed record GeovallaDto(Guid CentroId, double? Latitud, double? Longitud, int? RadioMetros);

public sealed record PausaFichajeDto(DateTimeOffset InicioUtc, DateTimeOffset? FinUtc);

public sealed record FichajeDto(Guid Id, Guid? AsignacionId, bool EsTurnoExtra, EstadoFichaje Estado, string Turno, string Centro, bool CentroConGeovalla, DateTimeOffset InicioUtc,
    DateTimeOffset? FinUtc, int MinutosPausa, int MinutosTrabajados, bool? EntradaFueraDeZona, bool? SalidaFueraDeZona, bool EntradaSinUbicacion,
    bool? SalidaSinUbicacion, IReadOnlyList<PausaFichajeDto> Pausas, double? EntradaLatitud = null, double? EntradaLongitud = null, double? SalidaLatitud = null,
    double? SalidaLongitud = null);

/// <summary>Asignación sobre la que se fichará si se pulsa «entrada» ahora.</summary>
public sealed record TurnoFichableDto(Guid AsignacionId, string Turno, string Centro, bool CentroConGeovalla, DateTimeOffset InicioUtc, DateTimeOffset FinUtc);

public sealed record EstadoFichajeDto(FichajeDto? Actual, TurnoFichableDto? Fichable);

/// <summary>Fila del listado de fichajes del personal, con la geolocalización de entrada y salida.</summary>
public sealed record FichajePersonalDto(Guid Id, Guid ProfesionalId, string Profesional, string Servicio, string Centro, bool EsTurnoExtra, EstadoFichaje Estado,
    DateTimeOffset InicioUtc, DateTimeOffset? FinUtc, bool? EntradaFueraDeZona, bool? SalidaFueraDeZona,
    double? EntradaLatitud, double? EntradaLongitud, double? EntradaPrecisionMetros,
    double? SalidaLatitud, double? SalidaLongitud, double? SalidaPrecisionMetros, double? CentroLatitud = null, double? CentroLongitud = null, int? CentroRadioMetros = null);

/// <summary>Fichaje con alguna marca fuera de zona, para su revisión por la coordinación.</summary>
public sealed record FichajeFueraDeZonaDto(Guid Id, Guid ProfesionalId, string Profesional, string Servicio, string Centro, DateTimeOffset InicioUtc,
    DateTimeOffset? FinUtc, bool? EntradaFueraDeZona, bool? SalidaFueraDeZona);
