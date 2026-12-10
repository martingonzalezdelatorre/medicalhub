using MedicalHub.Api.Seguridad;
using MedicalHub.Application.Planificacion;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MedicalHub.Api.Controllers;

[ApiController]
public sealed class TurnosController(CalendarioServicio calendario, TurnosServicio turnos, AsignacionesServicio asignaciones) : ControllerBase
{
    /// <summary>Turnos del rango (máx. 100 días) para las vistas de calendario, con filtros opcionales.</summary>
    [HttpGet("api/turnos")]
    [Authorize(Politicas.LecturaSociedad)]
    public async Task<ActionResult<IReadOnlyList<TurnoDto>>> Calendario([FromQuery] DateOnly desde, [FromQuery] DateOnly hasta,
        [FromQuery] Guid? centroId, [FromQuery] Guid? servicioId, [FromQuery] Guid? profesionalId, [FromQuery] Guid? categoriaId,
        [FromQuery] bool soloSinCubrir, CancellationToken ct)
        => Ok(await calendario.ConsultarAsync(new FiltroCalendario(desde, hasta, centroId, servicioId, profesionalId, categoriaId, soloSinCubrir), ct));

    /// <summary>Crea un turno (tipo de turno + día) en un servicio, con sus necesidades de cobertura.</summary>
    [HttpPost("api/turnos")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<IdTurno>> Crear(SolicitudTurno solicitud, CancellationToken ct)
        => Created("/api/turnos", new IdTurno(await turnos.CrearAsync(solicitud, ct)));

    /// <summary>Planificación del propio profesional (todos sus turnos).</summary>
    [HttpGet("api/mi-planificacion")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<TurnoDto>>> MiPlanificacion([FromQuery] DateOnly desde, [FromQuery] DateOnly hasta, CancellationToken ct)
        => Ok(await calendario.MiPlanificacionAsync(desde, hasta, ct));

    /// <summary>Turnos hechos y pendientes del propio profesional (máx. 100 días), con clase (completo, medio, doble) y resumen.</summary>
    [HttpGet("api/mis-turnos")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<TurnoHistorialDto>>> MisTurnos([FromQuery] DateOnly desde, [FromQuery] DateOnly hasta, CancellationToken ct)
        => Ok(await calendario.MiHistorialAsync(desde, hasta, ct));

    [HttpDelete("api/turnos/{id:guid}")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<IActionResult> Eliminar(Guid id, CancellationToken ct)
    {
        await turnos.EliminarAsync(id, ct);
        return NoContent();
    }

    [HttpPut("api/turnos/{id:guid}/necesidades")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<IActionResult> ActualizarNecesidades(Guid id, SolicitudNecesidades solicitud, CancellationToken ct)
    {
        await turnos.ActualizarNecesidadesAsync(id, solicitud, ct);
        return NoContent();
    }

    [HttpGet("api/necesidades/{id:guid}/candidatos")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<IReadOnlyList<CandidatoDto>>> Candidatos(Guid id, CancellationToken ct) => Ok(await asignaciones.CandidatosAsync(id, ct));

    [HttpPost("api/necesidades/{id:guid}/asignaciones")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<AsignacionDto>> Asignar(Guid id, SolicitudAsignacion solicitud, CancellationToken ct)
        => Created($"/api/asignaciones", await asignaciones.AsignarAsync(id, solicitud.ProfesionalId, ct));

    [HttpDelete("api/asignaciones/{id:guid}")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<IActionResult> Quitar(Guid id, CancellationToken ct)
    {
        await asignaciones.QuitarAsync(id, ct);
        return NoContent();
    }

    public sealed record IdTurno(Guid Id);
}
