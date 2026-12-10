using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Horas;

public enum OrigenTurnoExtra { Manual = 1, Fichaje = 2 }

public enum EstadoTurnoExtra { Pendiente = 1, Aprobado = 2, Rechazado = 3 }

/// <summary>
/// Turno que el profesional hizo sin tenerlo planificado (p. ej. se queda por la tarde tras su turno de mañana). Nace «pendiente»,
/// bien porque lo añade el propio profesional al terminar, bien porque lo genera su fichaje, y solo computa horas e importe
/// cuando lo aprueba administración, RR. HH. o un responsable de hospital.
/// </summary>
public sealed class TurnoExtra : EntidadDeOrganizacion, IAuditable
{
    public const double MaxHoras = 24;
    public const int MinMinutos = 15;
    /// <summary>Hasta estas horas es medio turno; por encima, turno completo.</summary>
    public const double MaxHorasMedioTurno = 3;
    public const int MaxMotivo = 300;
    public const int MinMotivoRechazo = 10;

    public Guid ProfesionalId { get; private set; }
    public Guid ServicioId { get; private set; }
    /// <summary>Día local (en la zona del centro) en que empieza.</summary>
    public DateOnly Fecha { get; private set; }
    public DateTimeOffset InicioUtc { get; private set; }
    public DateTimeOffset FinUtc { get; private set; }
    /// <summary>Minutos que no cuentan (pausas del fichaje).</summary>
    public int MinutosDescontados { get; private set; }
    public OrigenTurnoExtra Origen { get; private set; }
    public EstadoTurnoExtra Estado { get; private set; } = EstadoTurnoExtra.Pendiente;
    public string? Motivo { get; private set; }
    public Guid? FichajeId { get; private set; }
    public Guid SolicitadoPorUsuarioId { get; private set; }
    public DateTimeOffset FechaSolicitud { get; private set; }
    public Guid? ResueltoPorUsuarioId { get; private set; }
    public DateTimeOffset? FechaResolucion { get; private set; }
    public string? MotivoResolucion { get; private set; }

    public int Minutos => Math.Max(0, (int)(FinUtc - InicioUtc).TotalMinutes - MinutosDescontados);
    public double Horas => Minutos / 60.0;
    public bool EsMedioTurno => Horas <= MaxHorasMedioTurno;

    private TurnoExtra() { }

    public TurnoExtra(Guid organizacionId, Guid profesionalId, Guid servicioId, DateOnly fecha, DateTimeOffset inicioUtc, DateTimeOffset finUtc,
        int minutosDescontados, OrigenTurnoExtra origen, string? motivo, Guid? fichajeId, Guid usuarioId, DateTimeOffset ahora) : base(organizacionId)
    {
        if (finUtc <= inicioUtc) throw new ExcepcionDominio("El fin debe ser posterior al inicio.");
        if ((finUtc - inicioUtc).TotalHours > MaxHoras) throw new ExcepcionDominio($"Un turno no puede superar {MaxHoras} horas.");
        if (minutosDescontados < 0) throw new ExcepcionDominio("Los minutos descontados no pueden ser negativos.");
        ProfesionalId = profesionalId;
        ServicioId = servicioId;
        Fecha = fecha;
        InicioUtc = inicioUtc.ToUniversalTime();
        FinUtc = finUtc.ToUniversalTime();
        MinutosDescontados = minutosDescontados;
        if (Minutos < MinMinutos) throw new ExcepcionDominio($"El turno debe durar al menos {MinMinutos} minutos.");
        Origen = origen;
        Motivo = TextoOpcional(motivo, "El motivo", MaxMotivo);
        FichajeId = fichajeId;
        SolicitadoPorUsuarioId = usuarioId;
        FechaSolicitud = ahora;
    }

    public void Aprobar(Guid usuarioId, DateTimeOffset ahora)
    {
        ExigirPendiente();
        Estado = EstadoTurnoExtra.Aprobado;
        (ResueltoPorUsuarioId, FechaResolucion) = (usuarioId, ahora);
    }

    public void Rechazar(Guid usuarioId, DateTimeOffset ahora, string? motivo)
    {
        ExigirPendiente();
        var m = Texto(motivo, "El motivo del rechazo", MaxMotivo);
        if (m.Length < MinMotivoRechazo) throw new ExcepcionDominio($"El motivo del rechazo debe tener al menos {MinMotivoRechazo} caracteres.");
        Estado = EstadoTurnoExtra.Rechazado;
        MotivoResolucion = m;
        (ResueltoPorUsuarioId, FechaResolucion) = (usuarioId, ahora);
    }

    private void ExigirPendiente()
    {
        if (Estado != EstadoTurnoExtra.Pendiente) throw new ExcepcionDominio("El turno extra ya está resuelto.");
    }
}
