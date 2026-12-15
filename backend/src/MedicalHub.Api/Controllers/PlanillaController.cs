using MedicalHub.Api.Seguridad;
using MedicalHub.Application.Planificacion;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MedicalHub.Api.Controllers;

[ApiController]
[Route("api/servicios/{servicioId:guid}")]
public sealed class PlanillaController(PlanillaServicio servicio) : ControllerBase
{
    /// <summary>Quirófanos y consultas del servicio.</summary>
    [HttpGet("puestos")]
    [Authorize(Politicas.LecturaEstructura)]
    public async Task<ActionResult<IReadOnlyList<PuestoDto>>> Puestos(Guid servicioId, [FromQuery] bool incluirInactivos, CancellationToken ct)
        => Ok(await servicio.ListarPuestosAsync(servicioId, incluirInactivos, ct));

    [HttpPost("puestos")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<PuestoDto>> CrearPuesto(Guid servicioId, SolicitudPuesto solicitud, CancellationToken ct)
        => Created($"{Request.Path}", await servicio.CrearPuestoAsync(servicioId, solicitud, ct));

    [HttpPut("puestos/{puestoId:guid}")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<PuestoDto>> ActualizarPuesto(Guid servicioId, Guid puestoId, SolicitudPuesto solicitud, CancellationToken ct)
        => await servicio.ActualizarPuestoAsync(servicioId, puestoId, solicitud, ct);

    [HttpPost("puestos/{puestoId:guid}/activar")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<IActionResult> Activar(Guid servicioId, Guid puestoId, CancellationToken ct)
    {
        await servicio.CambiarEstadoPuestoAsync(servicioId, puestoId, true, ct);
        return NoContent();
    }

    [HttpPost("puestos/{puestoId:guid}/desactivar")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<IActionResult> Desactivar(Guid servicioId, Guid puestoId, CancellationToken ct)
    {
        await servicio.CambiarEstadoPuestoAsync(servicioId, puestoId, false, ct);
        return NoContent();
    }

    /// <summary>Semana tipo del servicio.</summary>
    [HttpGet("planilla-semanal")]
    [Authorize(Politicas.LecturaEstructura)]
    public async Task<ActionResult<IReadOnlyList<LineaPlanillaDto>>> SemanaTipo(Guid servicioId, CancellationToken ct)
        => Ok(await servicio.SemanaTipoAsync(servicioId, ct));

    [HttpPut("planilla-semanal")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<IReadOnlyList<LineaPlanillaDto>>> GuardarSemanaTipo(Guid servicioId, SolicitudPlanillaSemanal solicitud, CancellationToken ct)
        => Ok(await servicio.GuardarSemanaTipoAsync(servicioId, solicitud, ct));

    /// <summary>Crea los turnos de una o varias semanas a partir de la semana tipo.</summary>
    [HttpPost("planilla-semanal/generar")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<ResultadoGeneracionDto>> Generar(Guid servicioId, SolicitudGenerarPlanilla solicitud, CancellationToken ct)
        => await servicio.GenerarAsync(servicioId, solicitud, ct);
}
