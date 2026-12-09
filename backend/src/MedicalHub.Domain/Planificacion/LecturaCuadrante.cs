using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Planificacion;

/// <summary>Confirmación de un profesional de que ha leído una versión publicada de su cuadrante.</summary>
public sealed class LecturaCuadrante : EntidadDeOrganizacion
{
    public Guid CuadranteId { get; private set; }
    public Guid ProfesionalId { get; private set; }
    public int Version { get; private set; }
    public DateTimeOffset Fecha { get; private set; }

    private LecturaCuadrante() { }

    public LecturaCuadrante(Guid organizacionId, Guid cuadranteId, Guid profesionalId, int version, DateTimeOffset fecha)
        : base(organizacionId)
    {
        CuadranteId = cuadranteId;
        ProfesionalId = profesionalId;
        Version = version;
        Fecha = fecha;
    }
}
