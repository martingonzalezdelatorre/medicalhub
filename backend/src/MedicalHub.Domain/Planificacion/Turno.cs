using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Planificacion;

/// <summary>Instancia de un tipo de turno en un día concreto de un servicio. Puede existir sin ningún profesional asignado.</summary>
public sealed class Turno : EntidadDeOrganizacion, IAuditable
{
    public Guid ServicioId { get; private set; }
    public Guid TipoTurnoId { get; private set; }
    /// <summary>Día local (en la zona del centro) en que empieza el turno.</summary>
    public DateOnly Fecha { get; private set; }
    public DateTimeOffset InicioUtc { get; private set; }
    public DateTimeOffset FinUtc { get; private set; }

    /// <summary>Quirófano o consulta que ocupa (null si no tiene sala, p. ej. urgencias).</summary>
    public Guid? PuestoId { get; private set; }
    public Guid? EspecialidadId { get; private set; }

    public double DuracionHoras => (FinUtc - InicioUtc).TotalHours;

    private Turno() { }

    public Turno(Guid organizacionId, Guid servicioId, Guid tipoTurnoId, DateOnly fecha,
        DateTimeOffset inicioUtc, DateTimeOffset finUtc, Guid? puestoId = null, Guid? especialidadId = null) : base(organizacionId)
    {
        if (finUtc <= inicioUtc) throw new ExcepcionDominio("El fin del turno debe ser posterior al inicio.");
        ServicioId = servicioId;
        TipoTurnoId = tipoTurnoId;
        Fecha = fecha;
        InicioUtc = inicioUtc;
        FinUtc = finUtc;
        PuestoId = puestoId;
        EspecialidadId = especialidadId;
    }
}

/// <summary>Cuántos profesionales (y de qué categoría) necesita un turno. Un turno puede tener varias necesidades.</summary>
public sealed class NecesidadCobertura : EntidadDeOrganizacion, IAuditable
{
    public Guid TurnoId { get; private set; }
    public int NumeroPlazas { get; private set; }
    /// <summary>null = cualquier categoría admitida por el servicio.</summary>
    public Guid? CategoriaProfesionalId { get; private set; }

    private NecesidadCobertura() { }

    public NecesidadCobertura(Guid organizacionId, Guid turnoId, int plazas, Guid? categoriaId) : base(organizacionId)
    {
        TurnoId = turnoId;
        CambiarPlazas(plazas);
        CategoriaProfesionalId = categoriaId;
    }

    public void CambiarPlazas(int plazas)
    {
        if (plazas is < 1 or > 50) throw new ExcepcionDominio("El número de plazas debe estar entre 1 y 50.");
        NumeroPlazas = plazas;
    }
}

public enum EstadoAsignacion { Confirmada = 1, PendienteAprobacion = 2, Cancelada = 3 }

/// <summary>Un profesional concreto ocupando una plaza de una necesidad. Se conservan las canceladas como historial.</summary>
public sealed class Asignacion : EntidadDeOrganizacion, IAuditable
{
    public Guid NecesidadId { get; private set; }
    public Guid TurnoId { get; private set; }
    public Guid ProfesionalId { get; private set; }
    public EstadoAsignacion Estado { get; private set; } = EstadoAsignacion.Confirmada;
    /// <summary>Copia del horario del turno: permite detectar solapamientos sin cargar el turno.</summary>
    public DateTimeOffset InicioUtc { get; private set; }
    public DateTimeOffset FinUtc { get; private set; }
    public DateTimeOffset FechaAsignacion { get; private set; }
    public Guid? AsignadoPorUsuarioId { get; private set; }
    public DateTimeOffset? FechaCancelacion { get; private set; }
    /// <summary>Por qué se canceló (p. ej. «Ausencia aprobada»).</summary>
    public string? MotivoCancelacion { get; private set; }

    public bool EstaActiva => Estado != EstadoAsignacion.Cancelada;

    private Asignacion() { }

    public Asignacion(Guid organizacionId, Guid necesidadId, Turno turno, Guid profesionalId, Guid? usuarioId, DateTimeOffset ahora)
        : base(organizacionId)
    {
        NecesidadId = necesidadId;
        TurnoId = turno.Id;
        ProfesionalId = profesionalId;
        InicioUtc = turno.InicioUtc;
        FinUtc = turno.FinUtc;
        AsignadoPorUsuarioId = usuarioId;
        FechaAsignacion = ahora;
    }

    public void Cancelar(DateTimeOffset ahora, string? motivo = null)
    {
        if (Estado == EstadoAsignacion.Cancelada) return;
        Estado = EstadoAsignacion.Cancelada;
        FechaCancelacion = ahora;
        MotivoCancelacion = motivo;
    }
}

public enum EstadoVacante { Abierta = 1, Cubierta = 2, Cancelada = 3 }

/// <summary>
/// Plaza que ha quedado sin cubrir porque se canceló una asignación (p. ej. por una ausencia aprobada).
/// Conserva el vínculo con la asignación original y con su motivo para poder cubrirla y auditarla.
/// </summary>
public sealed class Vacante : EntidadDeOrganizacion, IAuditable
{
    public Guid NecesidadId { get; private set; }
    public Guid TurnoId { get; private set; }
    public Guid AsignacionOriginalId { get; private set; }
    public Guid ProfesionalAusenteId { get; private set; }
    /// <summary>Ausencia que originó la vacante (null si procede de otro motivo).</summary>
    public Guid? AusenciaId { get; private set; }
    public string Motivo { get; private set; } = "";
    public EstadoVacante Estado { get; private set; } = EstadoVacante.Abierta;
    public DateTimeOffset FechaCreacion { get; private set; }
    public DateTimeOffset? FechaCierre { get; private set; }
    public Guid? AsignacionCubiertaId { get; private set; }

    private Vacante() { }

    public Vacante(Guid organizacionId, Guid necesidadId, Guid turnoId, Guid asignacionOriginalId, Guid profesionalAusenteId, Guid? ausenciaId,
        string motivo, DateTimeOffset ahora) : base(organizacionId)
    {
        NecesidadId = necesidadId;
        TurnoId = turnoId;
        AsignacionOriginalId = asignacionOriginalId;
        ProfesionalAusenteId = profesionalAusenteId;
        AusenciaId = ausenciaId;
        Motivo = Texto(motivo, "El motivo", 200);
        FechaCreacion = ahora;
    }

    public void Cubrir(Guid asignacionId, DateTimeOffset ahora)
    {
        if (Estado != EstadoVacante.Abierta) throw new ExcepcionDominio("La vacante ya está cerrada.");
        Estado = EstadoVacante.Cubierta;
        AsignacionCubiertaId = asignacionId;
        FechaCierre = ahora;
    }

    public void Cancelar(DateTimeOffset ahora)
    {
        if (Estado != EstadoVacante.Abierta) throw new ExcepcionDominio("La vacante ya está cerrada.");
        Estado = EstadoVacante.Cancelada;
        FechaCierre = ahora;
    }
}
