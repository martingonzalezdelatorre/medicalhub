using MedicalHub.Application.Comun;
using MedicalHub.Domain.Estructura;
using MedicalHub.Domain.Planificacion;

namespace MedicalHub.Application.Planificacion;

// ── Turnos, necesidades y asignaciones ──
public sealed record LineaNecesidad(int NumeroPlazas, Guid? CategoriaProfesionalId);
/// <param name="Necesidades">Si va vacío, se toman los requisitos de cobertura del servicio para ese tipo de turno.</param>
public sealed record SolicitudTurno(Guid ServicioId, DateOnly Fecha, Guid TipoTurnoId, IReadOnlyList<LineaNecesidad>? Necesidades);
public sealed record SolicitudNecesidades(IReadOnlyList<LineaNecesidad> Necesidades);
public sealed record SolicitudAsignacion(Guid ProfesionalId);

public sealed record AsignacionDto(Guid Id, Guid ProfesionalId, string Profesional, EstadoAsignacion Estado);

public sealed record NecesidadDto(Guid Id, int NumeroPlazas, Guid? CategoriaProfesionalId, string? Categoria,
    IReadOnlyList<AsignacionDto> Asignaciones)
{
    public int PlazasCubiertas => Asignaciones.Count;
}

public sealed record TurnoDto(Guid Id, DateOnly Fecha,
    string InicioLocal, string FinLocal, DateTimeOffset InicioUtc, DateTimeOffset FinUtc, bool CruzaMedianoche, double DuracionHoras,
    Guid CentroId, string Centro, string ZonaHoraria, Guid ServicioId, string Servicio,
    Guid TipoTurnoId, string TipoTurno, bool EsGuardia,
    IReadOnlyList<NecesidadDto> Necesidades, int PlazasTotales, int PlazasCubiertas, int PlazasExcedidas = 0,
    string? Color = null, NaturalezaTurno Naturaleza = NaturalezaTurno.Ordinario)
{
    public bool SinCubrir => PlazasCubiertas < PlazasTotales;

    /// <summary>Más profesionales asignados que plazas: la administración debe decidir a quién quitar o ampliar el tope.</summary>
    public bool Excedido => PlazasExcedidas > 0;
}

public sealed record FiltroCalendario(DateOnly Desde, DateOnly Hasta, Guid? CentroId, Guid? ServicioId, Guid? ProfesionalId,
    Guid? CategoriaId, bool SoloSinCubrir);

public sealed record CandidatoDto(Guid ProfesionalId, string NombreCompleto, bool Elegible, bool Libre, IReadOnlyList<string> Motivos);

public sealed record ArchivoExportado(string NombreArchivo, string TipoContenido, byte[] Contenido);

/// <summary>Alcance de datos de planificación según el rol del usuario.</summary>
public static class AlcancePlanificacion
{
    /// <summary>Servicios que el usuario puede consultar (el responsable de centro solo ve los de sus centros).</summary>
    public static IQueryable<Servicio> Servicios(IAppDbContext db, IContextoActual contexto)
    {
        if (!contexto.RequiereFiltroCentros()) return db.Servicios;
        var centros = CentrosServicio.Visibles(db, contexto).Select(c => c.Id);
        return db.Servicios.Where(s => centros.Contains(s.CentroId));
    }
}
