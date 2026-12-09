using System.Text;
using MedicalHub.Api.Seguridad;
using MedicalHub.Application.Planificacion;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MedicalHub.Api.Controllers;

/// <summary>Portal del profesional: quién trabaja hoy, confirmación de lectura, calendario descargable y contacto propio.</summary>
[ApiController]
public sealed class PortalController(PortalServicio servicio, MedicalHub.Application.Ausencias.SaldoServicio saldo) : ControllerBase
{
    [HttpGet("api/mi-saldo-ausencias")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<MedicalHub.Application.Ausencias.SaldoAusenciasDto>> MiSaldo([FromQuery] int? anio, CancellationToken ct) => await saldo.MiSaldoAsync(anio, ct);

    [HttpGet("api/profesionales/{id:guid}/saldo-ausencias")]
    [Authorize(Politicas.LecturaSociedad)]
    public async Task<ActionResult<MedicalHub.Application.Ausencias.SaldoAusenciasDto>> SaldoDe(Guid id, [FromQuery] int? anio, CancellationToken ct) => await saldo.SaldoDeAsync(id, anio, ct);

    [HttpGet("api/quien-trabaja-hoy")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<TurnoHoyDto>>> QuienTrabajaHoy(CancellationToken ct) => Ok(await servicio.QuienTrabajaHoyAsync(ct));

    [HttpGet("api/mis-cuadrantes-sin-leer")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<ActionResult<IReadOnlyList<Guid>>> SinLeer(CancellationToken ct) => Ok(await servicio.CuadrantesSinLeerAsync(ct));

    [HttpPost("api/cuadrantes/{id:guid}/confirmar-lectura")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<IActionResult> ConfirmarLectura(Guid id, CancellationToken ct)
    {
        await servicio.ConfirmarLecturaAsync(id, ct);
        return NoContent();
    }

    [HttpGet("api/cuadrantes/{id:guid}/lecturas")]
    [Authorize(Politicas.LecturaSociedad)]
    public async Task<ActionResult<LecturasCuadranteDto>> Lecturas(Guid id, CancellationToken ct) => await servicio.LecturasAsync(id, ct);

    [HttpPut("api/mi-contacto")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<IActionResult> MiContacto(SolicitudContactoPropio solicitud, CancellationToken ct)
    {
        await servicio.ActualizarMiContactoAsync(solicitud, ct);
        return NoContent();
    }

    [HttpGet("api/mi-calendario.ics")]
    [Authorize(Politicas.UsuarioSociedad)]
    public async Task<IActionResult> Ics([FromQuery] DateOnly desde, [FromQuery] DateOnly hasta, CancellationToken ct)
        => File(Encoding.UTF8.GetBytes(await servicio.MiCalendarioIcsAsync(desde, hasta, ct)), "text/calendar; charset=utf-8", "mis-turnos.ics");
}

[ApiController]
[Route("api/auditoria")]
[Authorize(Politicas.AdministradorSociedad)]
public sealed class AuditoriaController(AuditoriaServicio servicio) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<RegistroAuditoriaDto>>> Listar([FromQuery] DateOnly? desde, [FromQuery] DateOnly? hasta,
        [FromQuery] string? entidad, [FromQuery] int max = 200, CancellationToken ct = default)
        => Ok(await servicio.ListarAsync(desde, hasta, entidad, max, ct));
}
