using MedicalHub.Domain.Catalogos;
using MedicalHub.Domain.Estructura;
using MedicalHub.Domain.Planificacion;
using MedicalHub.Domain.Profesionales;

namespace MedicalHub.Application.Horas;

public sealed record AjusteHorasDto(int Minutos, string Motivo, string Usuario, DateTimeOffset Fecha);

/// <summary>Una asignación con sus horas planificadas y, si existe, registradas. Los minutos evitan errores de redondeo.</summary>
public sealed record LineaHorasDto(Guid AsignacionId, Guid ProfesionalId, string Profesional, DateOnly Fecha, string Turno, string Servicio, string Centro,
    bool EsGuardia, DateTimeOffset InicioUtc, DateTimeOffset FinUtc, int PlanificadasMin, int NocturnasPlanMin, Guid? RegistroId, DateTimeOffset? InicioRealUtc,
    DateTimeOffset? FinRealUtc, int? RealesMin, int? NocturnasRealMin, int AjustesMin, int? EfectivasMin, IReadOnlyList<AjusteHorasDto> Ajustes,
    NaturalezaTurno Naturaleza = NaturalezaTurno.Ordinario);

/// <summary>Clase de horas a efectos del informe: cada asignación cuenta en una sola.</summary>
public enum ClaseHoras { Ordinaria = 1, Guardia = 2, Extraordinaria = 3 }

public sealed record SolicitudRegistroHoras(DateTimeOffset InicioUtc, DateTimeOffset FinUtc);

public sealed record SolicitudAjusteHoras(int Minutos, string Motivo);

public sealed record FiltroHoras(DateOnly Desde, DateOnly Hasta, Guid? ProfesionalId = null, Guid? ServicioId = null, Guid? CentroId = null);

// ── Informes ──
/// <remarks>
/// Desglose por clase de horas. «Plan» = horas planificadas de los turnos asignados; «Efectivas» = horas registradas más ajustes (solo turnos con registro).
/// Extraordinarias = turnos de naturaleza extraordinaria + turnos extra aprobados; estos últimos son horas ya trabajadas, así que solo
/// suman en las efectivas. Las guardias (presencia y localizada) van aparte. TurnosExtra/TurnosExtraMin ya están incluidos en ExtraordinariasEfectivasMin
/// y no en EfectivasMin, que solo cuenta turnos planificados.
/// </remarks>
public sealed record FilaInformeHorasDto(Guid ProfesionalId, string Profesional, int Turnos, int Guardias, int PlanificadasMin, int NocturnasPlanMin,
    int TurnosRegistrados, int RealesMin, int NocturnasRealMin, int AjustesMin, int EfectivasMin,
    int OrdinariasPlanMin = 0, int GuardiasPlanMin = 0, int ExtraordinariasPlanMin = 0, int TurnosExtra = 0, int TurnosExtraMin = 0,
    int OrdinariasEfectivasMin = 0, int GuardiasEfectivasMin = 0, int ExtraordinariasEfectivasMin = 0);

public sealed record InformeHorasDto(DateOnly Desde, DateOnly Hasta, IReadOnlyList<FilaInformeHorasDto> Filas, FilaInformeHorasDto Total);

// ── Costes ──
/// <summary>
/// Coste de un servicio en el periodo: tarifa por turno de cada asignación (según tipo de turno y perfil del profesional) más los
/// turnos extra aprobados valorados a su precio por hora. Cada turno y cada turno extra pertenece a un único servicio, así que no hay reparto.
/// </summary>
/// <param name="Minutos">Horas imputadas: turnos asignados no cancelados más turnos extra aprobados.</param>
/// <param name="Profesionales">Profesionales distintos con turnos o turnos extra en el servicio. En la fila de total se cuentan una sola vez
/// aunque trabajen en varios servicios.</param>
/// <param name="SinTarifa">Turnos (o turnos extra) a los que no se pudo poner precio porque falta su tarifa; cuentan 0 €.</param>
public sealed record FilaInformeCostesDto(Guid ServicioId, string Servicio, string Centro, int Profesionales, int Minutos, decimal CosteTurnos,
    decimal CosteTurnosExtra, int SinTarifa)
{
    public decimal CosteTotal => CosteTurnos + CosteTurnosExtra;
    public decimal? CostePorHora => Minutos == 0 ? null : decimal.Round(CosteTotal * 60m / Minutos, 2);
}

public sealed record InformeCostesDto(DateOnly Desde, DateOnly Hasta, IReadOnlyList<FilaInformeCostesDto> Filas, FilaInformeCostesDto Total);

// ── Retribuciones por profesional ──
/// <summary>
/// Un profesional en el informe de retribuciones. Los autónomos cobran por turnos (<paramref name="ImporteTurnos"/>); los contratados, un salario
/// (<paramref name="SalarioMensual"/>) y su <paramref name="ImporteTurnos"/> es null porque no cobran por turno. Los turnos extra aprobados se valoran
/// a su precio por hora en ambos casos. Sin régimen asignado no se calcula ningún importe.
/// </summary>
/// <param name="SalarioMensual">Bruto mensual tal como figura en la ficha, sin prorratear al periodo. null en autónomos o si no se ha informado.</param>
public sealed record FilaRetribucionDto(Guid ProfesionalId, string Profesional, string Categoria, int Turnos, int Minutos, decimal? ImporteTurnos,
    decimal? ImporteTurnosExtra, decimal? SalarioMensual, int SinTarifa)
{
    /// <summary>
    /// null si no hay base de retribución: un contratado sin salario o un profesional sin clasificar. Así un total parcial (solo turnos extra)
    /// no se confunde con lo que realmente cobra; sus turnos extra siguen visibles en su propia columna.
    /// </summary>
    public decimal? Total => ImporteTurnos is null && SalarioMensual is null
        ? null : (ImporteTurnos ?? 0) + (ImporteTurnosExtra ?? 0) + (SalarioMensual ?? 0);
}

public sealed record TotalesRetribucionDto(int Profesionales, int Turnos, int Minutos, decimal ImporteTurnos, decimal ImporteTurnosExtra, decimal Salarios,
    int SinTarifa, int SinSalario)
{
    public decimal Total => ImporteTurnos + ImporteTurnosExtra + Salarios;
}

public sealed record GrupoRetribucionDto(GrupoProfesional? Grupo, string Nombre, IReadOnlyList<FilaRetribucionDto> Filas, TotalesRetribucionDto Totales);

/// <param name="Regimen">null = profesionales sin clasificar como autónomos o contratados.</param>
public sealed record BloqueRetribucionDto(RegimenProfesional? Regimen, string Nombre, IReadOnlyList<GrupoRetribucionDto> Grupos, TotalesRetribucionDto Totales);

public sealed record InformeRetribucionesDto(DateOnly Desde, DateOnly Hasta, IReadOnlyList<BloqueRetribucionDto> Bloques, TotalesRetribucionDto Total);

public sealed record FilaInformeCoberturaDto(Guid ServicioId, string Servicio, string Centro, int Plazas, int Cubiertas, int VacantesAbiertas)
{
    public int Libres => Plazas - Cubiertas;
    public double PorcentajeCobertura => Plazas == 0 ? 100 : Math.Round(100.0 * Cubiertas / Plazas, 1);
}

public sealed record InformeCoberturaDto(DateOnly Desde, DateOnly Hasta, IReadOnlyList<FilaInformeCoberturaDto> Filas, FilaInformeCoberturaDto Total);

// ── Dashboard ──
public sealed record TurnoSinCubrirDto(Guid TurnoId, DateOnly Fecha, string Turno, string Servicio, string Centro, int PlazasLibres);

public sealed record ProximoTurnoDto(Guid AsignacionId, DateOnly Fecha, string Turno, string Servicio, string Centro, DateTimeOffset InicioUtc, DateTimeOffset FinUtc);

/// <param name="Pendientes">Solo para administración y coordinación; null para el responsable de centro.</param>
/// <summary>Verde = justo las plazas previstas, amarillo = faltan profesionales, rojo = hay más de los permitidos.</summary>
public enum EstadoSemaforo { Verde = 1, Amarillo = 2, Rojo = 3 }

public sealed record SemaforoCoberturaDto(int Verde, int Amarillo, int Rojo);

/// <param name="Detalle">Por categoría, asignados/plazas (p. ej. «Anestesiología 5/4 · Enfermería 3/3»).</param>
public sealed record TurnoSemaforoDto(Guid TurnoId, DateOnly Fecha, string Turno, string Servicio, string Centro, EstadoSemaforo Estado, string Detalle);

public sealed record DashboardGestionDto(DateOnly Desde, DateOnly Hasta, int PlazasTotales, int PlazasCubiertas,
    IReadOnlyList<TurnoSinCubrirDto> ProximosSinCubrir, PendientesGestionDto? Pendientes,
    SemaforoCoberturaDto? Semaforo = null, IReadOnlyList<TurnoSemaforoDto>? Atencion = null);

public sealed record PendientesGestionDto(int VacantesAbiertas, int AusenciasSolicitadas, int OfertasPorAprobar, int DisponibilidadesPendientes);

public sealed record DashboardProfesionalDto(IReadOnlyList<ProximoTurnoDto> ProximosTurnos, int HorasPlanificadasMesMin, int OfertasPendientes, int AusenciasSolicitadas);

/// <summary>Cada bloque aparece solo si el rol del usuario lo permite (y el de profesional, si tiene ficha vinculada).</summary>
public sealed record DashboardDto(DashboardGestionDto? Gestion, DashboardProfesionalDto? Profesional);
