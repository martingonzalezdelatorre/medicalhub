namespace MedicalHub.Domain.Planificacion;

public enum ClaseTurno { Completo = 1, Medio = 2, Doble = 3 }

/// <summary>
/// Clasifica los turnos de un profesional. <b>Medio turno</b>: en un turno planificado, dura como máximo
/// <see cref="MaxHorasMedioTurno"/> horas (en un turno extra, 3 h: ver <c>TurnoExtra</c>). <b>Doble turno</b>: el día (local,
/// el de inicio) lleva dos o más turnos que no son medios turnos.
/// </summary>
public static class ClasificadorTurnos
{
    public const double MaxHorasMedioTurno = 6;

    public static bool EsMedioTurno(double duracionHoras) => duracionHoras <= MaxHorasMedioTurno;

    /// <summary>Clase de cada turno (por id) a partir de (id, día local de inicio, si es medio turno).</summary>
    public static IReadOnlyDictionary<Guid, ClaseTurno> Clasificar(IEnumerable<(Guid Id, DateOnly Fecha, bool Medio)> turnos)
    {
        var lista = turnos.ToList();
        var diasDobles = lista.Where(t => !t.Medio).GroupBy(t => t.Fecha).Where(g => g.Count() >= 2).Select(g => g.Key).ToHashSet();
        return lista.ToDictionary(t => t.Id, t => t.Medio ? ClaseTurno.Medio : diasDobles.Contains(t.Fecha) ? ClaseTurno.Doble : ClaseTurno.Completo);
    }
}
