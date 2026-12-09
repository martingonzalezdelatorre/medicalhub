using MedicalHub.Api.Seguridad;
using MedicalHub.Application.Planificacion;
using MedicalHub.Domain.Planificacion;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MedicalHub.Api.Controllers;

/// <summary>Incidencias del día a día (retrasos, faltas, salidas anticipadas…).</summary>
[ApiController]
public sealed class IncidenciasController(IncidenciasServicio servicio) : ControllerBase
{
    [HttpPost("api/incidencias")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IncidenciaDiaDto>> Registrar(SolicitudIncidencia solicitud, CancellationToken ct)
        => StatusCode(StatusCodes.Status201Created, await servicio.RegistrarAsync(solicitud, ct));

    [HttpGet("api/mis-incidencias")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<IncidenciaDiaDto>>> Mias(CancellationToken ct) => Ok(await servicio.MisIncidenciasAsync(ct));

    [HttpGet("api/incidencias")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<IReadOnlyList<IncidenciaDiaDto>>> Listar([FromQuery] EstadoIncidencia? estado, [FromQuery] DateOnly? desde,
        [FromQuery] DateOnly? hasta, CancellationToken ct) => Ok(await servicio.ListarAsync(estado, desde, hasta, ct));

    [HttpPost("api/incidencias/{id:guid}/resolver")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<IncidenciaDiaDto>> Resolver(Guid id, SolicitudResolverIncidencia? solicitud, CancellationToken ct)
        => await servicio.ResolverAsync(id, solicitud?.Resolucion, ct);
}
