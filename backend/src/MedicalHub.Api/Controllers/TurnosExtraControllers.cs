using MedicalHub.Api.Seguridad;
using MedicalHub.Application.Horas;
using MedicalHub.Domain.Horas;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MedicalHub.Api.Controllers;

[ApiController]
public sealed class TurnosExtraController(TurnosExtraServicio servicio) : ControllerBase
{
    /// <summary>El profesional añade un turno extra ya terminado; queda pendiente de aprobación.</summary>
    [HttpPost("api/turnos-extra")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<TurnoExtraDto>> Solicitar(SolicitudTurnoExtra solicitud, CancellationToken ct)
        => await servicio.SolicitarAsync(solicitud, ct);

    [HttpGet("api/mis-turnos-extra")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<TurnoExtraDto>>> Mis([FromQuery] DateOnly desde, [FromQuery] DateOnly hasta, CancellationToken ct)
        => Ok(await servicio.MisAsync(desde, hasta, ct));

    /// <summary>Turnos extra a resolver (por defecto los pendientes) dentro del alcance del usuario.</summary>
    [HttpGet("api/turnos-extra")]
    [Authorize(Politicas.AprobacionTurnosExtra)]
    public async Task<ActionResult<IReadOnlyList<TurnoExtraDto>>> Listar([FromQuery] EstadoTurnoExtra? estado, [FromQuery] DateOnly? desde,
        [FromQuery] DateOnly? hasta, CancellationToken ct)
        => Ok(await servicio.ListarAsync(estado, desde, hasta, ct));

    [HttpPost("api/turnos-extra/{id:guid}/aprobar")]
    [Authorize(Politicas.AprobacionTurnosExtra)]
    public async Task<ActionResult<TurnoExtraDto>> Aprobar(Guid id, CancellationToken ct) => await servicio.AprobarAsync(id, ct);

    [HttpPost("api/turnos-extra/{id:guid}/rechazar")]
    [Authorize(Politicas.AprobacionTurnosExtra)]
    public async Task<ActionResult<TurnoExtraDto>> Rechazar(Guid id, DecisionTurnoExtra decision, CancellationToken ct)
        => await servicio.RechazarAsync(id, decision, ct);
}

[ApiController]
public sealed class TarifasHoraController(TarifasHoraServicio servicio) : ControllerBase
{
    [HttpGet("api/tarifas-hora")]
    [Authorize(Politicas.GestionRecursosHumanos)]
    public async Task<ActionResult<IReadOnlyList<TarifaHoraDto>>> Listar(CancellationToken ct) => Ok(await servicio.ListarAsync(ct));

    [HttpPut("api/tarifas-hora/{categoriaId:guid}")]
    [Authorize(Politicas.GestionRecursosHumanos)]
    public async Task<ActionResult<TarifaHoraDto>> Establecer(Guid categoriaId, SolicitudTarifaHora solicitud, CancellationToken ct)
        => await servicio.EstablecerAsync(categoriaId, solicitud, ct);

    [HttpDelete("api/tarifas-hora/{categoriaId:guid}")]
    [Authorize(Politicas.GestionRecursosHumanos)]
    public async Task<IActionResult> Eliminar(Guid categoriaId, CancellationToken ct)
    {
        await servicio.EliminarAsync(categoriaId, ct);
        return NoContent();
    }
}
