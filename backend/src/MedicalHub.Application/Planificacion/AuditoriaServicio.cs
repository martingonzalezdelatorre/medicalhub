using MedicalHub.Application.Comun;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Planificacion;

public sealed record RegistroAuditoriaDto(Guid Id, DateTimeOffset Fecha, string? Usuario, string Entidad, string Accion, string? Cambios);

/// <summary>Registro de acciones administrativas (quién cambió qué y cuándo). Solo lo consulta el administrador general.</summary>
public sealed class AuditoriaServicio(IAppDbContext db, IContextoActual contexto)
{
    public const int MaxFilas = 500;

    public async Task<IReadOnlyList<RegistroAuditoriaDto>> ListarAsync(DateOnly? desde, DateOnly? hasta, string? entidad, int max, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var q = db.RegistrosAuditoria.AsQueryable();
        if (desde is { } d) { var ini = new DateTimeOffset(d.ToDateTime(TimeOnly.MinValue), TimeSpan.Zero); q = q.Where(r => r.Fecha >= ini); }
        if (hasta is { } h) { var fin = new DateTimeOffset(h.AddDays(1).ToDateTime(TimeOnly.MinValue), TimeSpan.Zero); q = q.Where(r => r.Fecha < fin); }
        if (!string.IsNullOrWhiteSpace(entidad)) { var e = entidad.Trim(); q = q.Where(r => r.Entidad == e); }

        var filas = await q.OrderByDescending(r => r.Fecha).Take(Math.Clamp(max, 1, MaxFilas)).ToListAsync(ct);
        var ids = filas.Where(f => f.UsuarioId != null).Select(f => f.UsuarioId!.Value).Distinct().ToList();
        var nombres = await db.Usuarios.Where(u => ids.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.NombreCompleto, ct);
        return filas.Select(f => new RegistroAuditoriaDto(f.Id, f.Fecha, f.UsuarioId is { } u ? nombres.GetValueOrDefault(u) : null,
            f.Entidad, f.Accion, f.Cambios)).ToList();
    }
}
