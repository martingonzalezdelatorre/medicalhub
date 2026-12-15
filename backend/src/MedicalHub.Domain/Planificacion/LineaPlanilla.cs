using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Planificacion;

/// <summary>
/// Una casilla de la semana tipo de un servicio (p. ej. «lunes, mañana, Traumatología, Quirófano 1»).
/// A partir de ella se generan los turnos de cada semana.
/// </summary>
public sealed class LineaPlanilla : EntidadDeOrganizacion, IAuditable
{
    public Guid ServicioId { get; private set; }
    /// <summary>1 = lunes … 7 = domingo.</summary>
    public int DiaSemana { get; private set; }
    public Guid TipoTurnoId { get; private set; }
    public Guid? EspecialidadId { get; private set; }
    public Guid? PuestoId { get; private set; }

    private LineaPlanilla() { }

    public LineaPlanilla(Guid organizacionId, Guid servicioId, int diaSemana, Guid tipoTurnoId, Guid? especialidadId, Guid? puestoId)
        : base(organizacionId)
    {
        if (diaSemana is < 1 or > 7) throw new ExcepcionDominio("El día de la semana debe estar entre 1 (lunes) y 7 (domingo).");
        ServicioId = servicioId;
        DiaSemana = diaSemana;
        TipoTurnoId = tipoTurnoId;
        EspecialidadId = especialidadId;
        PuestoId = puestoId;
    }

    public static int DiaDe(DateOnly fecha) => ((int)fecha.DayOfWeek + 6) % 7 + 1;
}
