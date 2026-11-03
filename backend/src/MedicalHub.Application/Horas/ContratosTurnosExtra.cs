using MedicalHub.Domain.Horas;

namespace MedicalHub.Application.Horas;

/// <summary>Turno extra que añade el propio profesional al terminar. El servicio se deduce de su turno más cercano.</summary>
public sealed record SolicitudTurnoExtra(DateOnly Fecha, TimeOnly Inicio, TimeOnly Fin, string? Motivo);

public sealed record DecisionTurnoExtra(string? Motivo);

public sealed record TurnoExtraDto(Guid Id, Guid ProfesionalId, string Profesional, string Categoria, Guid ServicioId, string Servicio, string Centro,
    DateOnly Fecha, string InicioLocal, string FinLocal, bool CruzaMedianoche, double Horas, bool EsMedioTurno, OrigenTurnoExtra Origen,
    EstadoTurnoExtra Estado, string? Motivo, string? MotivoResolucion, decimal? ImportePorHora, decimal? Importe, DateTimeOffset FechaSolicitud);

public sealed record TarifaHoraDto(Guid CategoriaProfesionalId, decimal ImportePorHora);

public sealed record SolicitudTarifaHora(decimal ImportePorHora);
