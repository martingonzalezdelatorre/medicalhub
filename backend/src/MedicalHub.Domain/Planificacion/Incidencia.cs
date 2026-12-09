using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Planificacion;

public enum TipoIncidencia { Retraso = 1, NoPresentado = 2, SalidaAnticipada = 3, CambioDeUltimaHora = 4, Otra = 5 }

public enum EstadoIncidencia { Abierta = 1, Resuelta = 2 }

/// <summary>
/// Suceso del día a día que afecta a un turno (retraso, falta, salida anticipada, cambio de última hora…). Lo registra el propio
/// profesional o la planificación, y la planificación lo da por resuelto. La descripción es texto libre: no debe contener datos de salud.
/// </summary>
public sealed class Incidencia : EntidadDeOrganizacion, IAuditable
{
    public const int MaxDescripcion = 500;

    public DateOnly Fecha { get; private set; }
    public TipoIncidencia Tipo { get; private set; }
    public EstadoIncidencia Estado { get; private set; } = EstadoIncidencia.Abierta;
    public Guid? ProfesionalId { get; private set; }
    public Guid? TurnoId { get; private set; }
    public string Descripcion { get; private set; }
    public Guid RegistradaPorUsuarioId { get; private set; }
    public DateTimeOffset FechaRegistro { get; private set; }
    public Guid? ResueltaPorUsuarioId { get; private set; }
    public DateTimeOffset? FechaResolucion { get; private set; }
    public string? Resolucion { get; private set; }

    private Incidencia() { Descripcion = ""; }

    public Incidencia(Guid organizacionId, DateOnly fecha, TipoIncidencia tipo, Guid? profesionalId, Guid? turnoId, string descripcion,
        Guid usuarioId, DateTimeOffset ahora) : base(organizacionId)
    {
        if (!Enum.IsDefined(tipo)) throw new ExcepcionDominio("El tipo de incidencia no es válido.");
        if (string.IsNullOrWhiteSpace(descripcion)) throw new ExcepcionDominio("Describa brevemente lo ocurrido.");
        Fecha = fecha;
        Tipo = tipo;
        ProfesionalId = profesionalId;
        TurnoId = turnoId;
        Descripcion = TextoOpcional(descripcion, "La descripción", MaxDescripcion)!;
        RegistradaPorUsuarioId = usuarioId;
        FechaRegistro = ahora;
    }

    public void Resolver(Guid usuarioId, DateTimeOffset ahora, string? resolucion)
    {
        if (Estado == EstadoIncidencia.Resuelta) throw new ExcepcionDominio("La incidencia ya está resuelta.");
        Estado = EstadoIncidencia.Resuelta;
        ResueltaPorUsuarioId = usuarioId;
        FechaResolucion = ahora;
        Resolucion = TextoOpcional(resolucion, "La resolución", MaxDescripcion);
    }
}
