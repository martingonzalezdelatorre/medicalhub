using System.Globalization;
using System.Text;
using MedicalHub.Application.Comun;
using MedicalHub.Domain.Planificacion;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Planificacion;

public sealed record CompaneroHoyDto(string Nombre, string? Telefono, string Categoria);
public sealed record TurnoHoyDto(Guid TurnoId, string Centro, string Servicio, string TipoTurno, string InicioLocal, string FinLocal,
    bool CruzaMedianoche, IReadOnlyList<CompaneroHoyDto> Companeros);

/// <summary>Portal del profesional: «quién trabaja hoy», calendario descargable y datos de contacto propios.</summary>
public sealed class PortalServicio(IAppDbContext db, IContextoActual contexto, TimeProvider reloj, CalendarioServicio calendario)
{
    private async Task<Guid> ProfesionalActualAsync(CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        return await db.Profesionales.Where(p => p.UsuarioId == uid).Select(p => (Guid?)p.Id).FirstOrDefaultAsync(ct)
            ?? throw new ExcepcionNoEncontrado("Su usuario no está vinculado a ninguna ficha profesional.");
    }

    private DateOnly Hoy()
    {
        TimeZoneInfo zona;
        try { zona = TimeZoneInfo.FindSystemTimeZoneById("Europe/Madrid"); } catch (TimeZoneNotFoundException) { zona = TimeZoneInfo.Utc; }
        return DateOnly.FromDateTime(TimeZoneInfo.ConvertTime(reloj.GetUtcNow(), zona).DateTime);
    }

    /// <summary>Mis turnos de hoy con los compañeros que comparten cada turno y su teléfono.</summary>
    public async Task<IReadOnlyList<TurnoHoyDto>> QuienTrabajaHoyAsync(CancellationToken ct)
    {
        var yo = await ProfesionalActualAsync(ct);
        var hoy = Hoy();
        var mios = await calendario.MiPlanificacionAsync(hoy, hoy, ct);
        if (mios.Count == 0) return [];

        var turnoIds = mios.Select(t => t.Id).ToList();
        var asignaciones = await db.Asignaciones
            .Where(a => turnoIds.Contains(a.TurnoId) && a.Estado != EstadoAsignacion.Cancelada && a.ProfesionalId != yo)
            .Select(a => new { a.TurnoId, a.ProfesionalId }).ToListAsync(ct);
        var ids = asignaciones.Select(a => a.ProfesionalId).Distinct().ToList();
        var personas = await db.Profesionales.Where(p => ids.Contains(p.Id))
            .Select(p => new { p.Id, p.Nombre, p.Apellidos, p.Telefono, p.CategoriaId }).ToDictionaryAsync(p => p.Id, ct);
        var categorias = await db.CategoriasProfesionales.ToDictionaryAsync(c => c.Id, c => c.Nombre, ct);

        return mios.Select(t => new TurnoHoyDto(t.Id, t.Centro, t.Servicio, t.TipoTurno, t.InicioLocal, t.FinLocal, t.CruzaMedianoche,
            asignaciones.Where(a => a.TurnoId == t.Id).Select(a => personas[a.ProfesionalId])
                .OrderBy(p => p.Apellidos)
                .Select(p => new CompaneroHoyDto($"{p.Nombre} {p.Apellidos}".Trim(), p.Telefono, categorias.GetValueOrDefault(p.CategoriaId, "")))
                .ToList())).ToList();
    }

    /// <summary>El profesional actualiza solo su teléfono y sus preferencias.</summary>
    public async Task ActualizarMiContactoAsync(SolicitudContactoPropio s, CancellationToken ct)
    {
        var yo = await ProfesionalActualAsync(ct);
        var p = await db.Profesionales.FirstAsync(x => x.Id == yo, ct);
        p.ActualizarContactoPropio(s.Telefono, s.Preferencias);
        await db.SaveChangesAsync(ct);
    }

    /// <summary>Calendario iCalendar (.ics) con los turnos del profesional, para añadirlos al calendario del teléfono.</summary>
    public async Task<string> MiCalendarioIcsAsync(DateOnly desde, DateOnly hasta, CancellationToken ct)
    {
        var turnos = await calendario.MiPlanificacionAsync(desde, hasta, ct);
        var sb = new StringBuilder();
        sb.Append("BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//MedicalHub//Turnos//ES\r\nCALSCALE:GREGORIAN\r\n");
        var marca = reloj.GetUtcNow().UtcDateTime.ToString("yyyyMMdd'T'HHmmss'Z'", CultureInfo.InvariantCulture);
        foreach (var t in turnos)
        {
            sb.Append("BEGIN:VEVENT\r\n");
            sb.Append($"UID:{t.Id}@medicalhub\r\nDTSTAMP:{marca}\r\n");
            sb.Append($"DTSTART:{t.InicioUtc.UtcDateTime:yyyyMMdd'T'HHmmss'Z'}\r\nDTEND:{t.FinUtc.UtcDateTime:yyyyMMdd'T'HHmmss'Z'}\r\n");
            sb.Append($"SUMMARY:{Escapar(t.TipoTurno + " · " + t.Servicio)}\r\nLOCATION:{Escapar(t.Centro)}\r\nEND:VEVENT\r\n");
        }
        sb.Append("END:VCALENDAR\r\n");
        return sb.ToString();
    }

    private static string Escapar(string s) => s.Replace("\\", "\\\\").Replace(";", "\\;").Replace(",", "\\,").Replace("\n", "\\n");
}
