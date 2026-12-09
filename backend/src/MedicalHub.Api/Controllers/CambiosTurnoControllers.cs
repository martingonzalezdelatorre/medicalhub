using MedicalHub.Api.Seguridad;
using MedicalHub.Application.Planificacion;
using MedicalHub.Domain.Planificacion;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MedicalHub.Api.Controllers;

/// <summary>Cambios de turno entre compañeros: solicitud, respuesta del compañero y autorización de la planificación.</summary>
[ApiController]
public sealed class CambiosTurnoController(CambiosTurnoServicio servicio) : ControllerBase
{
    // ── Del profesional ──

    [HttpGet("api/mis-cambios-turno")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<CambioTurnoDto>>> Mios(CancellationToken ct) => Ok(await servicio.MisCambiosAsync(ct));

    [HttpGet("api/mis-turnos-cambiables")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<TurnoCompaneroDto>>> MisTurnos(CancellationToken ct) => Ok(await servicio.MisTurnosAsync(ct));

    [HttpGet("api/asignaciones/{id:guid}/companeros-cambio")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<CompaneroCambioDto>>> Companeros(Guid id, CancellationToken ct) => Ok(await servicio.CompanerosAsync(id, ct));

    [HttpPost("api/cambios-turno")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<CambioTurnoDto>> Solicitar(SolicitudCambioTurno solicitud, CancellationToken ct)
        => StatusCode(StatusCodes.Status201Created, await servicio.SolicitarAsync(solicitud, ct));

    [HttpPost("api/cambios-turno/{id:guid}/aceptar")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<CambioTurnoDto>> Aceptar(Guid id, SolicitudRespuestaCambio? solicitud, CancellationToken ct)
        => await servicio.AceptarAsync(id, solicitud?.Motivo, ct);

    [HttpPost("api/cambios-turno/{id:guid}/rechazar")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<IActionResult> Rechazar(Guid id, SolicitudRespuestaCambio? solicitud, CancellationToken ct)
    {
        await servicio.RechazarAsync(id, solicitud?.Motivo, ct);
        return NoContent();
    }

    [HttpPost("api/cambios-turno/{id:guid}/cancelar")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<IActionResult> Cancelar(Guid id, CancellationToken ct)
    {
        await servicio.CancelarAsync(id, ct);
        return NoContent();
    }

    // ── Planificación ──

    [HttpGet("api/cambios-turno")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<IReadOnlyList<CambioTurnoDto>>> Listar([FromQuery] EstadoCambioTurno? estado, CancellationToken ct)
        => Ok(await servicio.ListarAsync(estado, ct));

    [HttpPost("api/cambios-turno/{id:guid}/aprobar")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<ActionResult<CambioTurnoDto>> Aprobar(Guid id, SolicitudAprobarCambio? solicitud, CancellationToken ct)
        => await servicio.AprobarAsync(id, solicitud?.Excepcion, ct);

    [HttpPost("api/cambios-turno/{id:guid}/denegar")]
    [Authorize(Politicas.GestionPlanificacion)]
    public async Task<IActionResult> Denegar(Guid id, SolicitudDenegarCambio solicitud, CancellationToken ct)
    {
        await servicio.DenegarAsync(id, solicitud.Motivo, ct);
        return NoContent();
    }

    [HttpGet("api/configuracion/cambios-turno")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<ConfiguracionCambiosDto>> Configuracion(CancellationToken ct) => await servicio.ConfiguracionAsync(ct);

    [HttpPut("api/configuracion/cambios-turno")]
    [Authorize(Politicas.AdministradorSociedad)]
    public async Task<ActionResult<ConfiguracionCambiosDto>> EstablecerConfiguracion(ConfiguracionCambiosDto solicitud, CancellationToken ct)
        => await servicio.EstablecerConfiguracionAsync(solicitud, ct);
}
