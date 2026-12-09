using MedicalHub.Application.Comun;
using MedicalHub.Application.Notificaciones;
using MedicalHub.Domain.Identidad;
using MedicalHub.Domain.Notificaciones;
using MedicalHub.Domain.Planificacion;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Planificacion;

public sealed record SolicitudIncidencia(DateOnly Fecha, TipoIncidencia Tipo, Guid? ProfesionalId, string Descripcion);
public sealed record SolicitudResolverIncidencia(string? Resolucion);
public sealed record IncidenciaDiaDto(Guid Id, DateOnly Fecha, TipoIncidencia Tipo, EstadoIncidencia Estado, Guid? ProfesionalId, string? Profesional,
    Guid? TurnoId, string? Turno, string Descripcion, string RegistradaPor, DateTimeOffset FechaRegistro, string? Resolucion, DateTimeOffset? FechaResolucion);

/// <summary>Incidencias del día a día: las registra el profesional (sobre sí mismo) o la planificación; la planificación las resuelve.</summary>
public sealed class IncidenciasServicio(IAppDbContext db, IContextoActual contexto, TimeProvider reloj, NotificacionesServicio notificaciones)
{
    private bool EsGestion => contexto.TieneRol(Rol.AdministradorSociedad) || contexto.TieneRol(Rol.CoordinadorMedico);

    public async Task<IncidenciaDiaDto> RegistrarAsync(SolicitudIncidencia s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        var ahora = reloj.GetUtcNow();

        var id = await db.EnTransaccionAsync(async token =>
        {
            Guid? profesionalId = s.ProfesionalId;
            if (!EsGestion)
            {
                // Un profesional solo informa de lo suyo.
                profesionalId = await db.Profesionales.Where(p => p.UsuarioId == uid).Select(p => (Guid?)p.Id).FirstOrDefaultAsync(token)
                    ?? throw new ExcepcionProhibido("Solo la planificación o un profesional pueden registrar incidencias.");
            }
            else if (profesionalId is { } pid && !await db.Profesionales.AnyAsync(p => p.Id == pid, token))
                throw new ExcepcionNoEncontrado("Profesional no encontrado.");

            // Si ese día tiene un único turno, la incidencia queda vinculada a él.
            Guid? turnoId = null;
            string nombre = "";
            if (profesionalId is { } p1)
            {
                var turnos = await (from a in db.Asignaciones join t in db.Turnos on a.TurnoId equals t.Id
                                    where a.ProfesionalId == p1 && a.Estado != EstadoAsignacion.Cancelada && t.Fecha == s.Fecha select t.Id).ToListAsync(token);
                if (turnos.Count == 1) turnoId = turnos[0];
                nombre = await db.Profesionales.Where(p => p.Id == p1).Select(p => p.Nombre + " " + p.Apellidos).FirstAsync(token);
            }

            var inc = new Incidencia(org, s.Fecha, s.Tipo, profesionalId, turnoId, s.Descripcion, uid, ahora);
            db.Incidencias.Add(inc);
            await notificaciones.CrearParaCoordinacionAsync(org, TipoNotificacion.IncidenciaRegistrada, "Nueva incidencia",
                $"{TextoTipo(s.Tipo)} el {s.Fecha:dd/MM/yyyy}{(nombre.Length > 0 ? $" · {nombre}" : "")}.", inc.Id, token, excepto: uid);
            await db.SaveChangesAsync(token);
            return inc.Id;
        }, ct);
        return (await ComponerAsync(await db.Incidencias.Where(i => i.Id == id).ToListAsync(ct), ct)).Single();
    }

    public async Task<IReadOnlyList<IncidenciaDiaDto>> ListarAsync(EstadoIncidencia? estado, DateOnly? desde, DateOnly? hasta, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var visibles = AlcancePlanificacion.Servicios(db, contexto).Select(x => x.Id);
        var q = from i in db.Incidencias
                join t in db.Turnos on i.TurnoId equals t.Id into ts
                from t in ts.DefaultIfEmpty()
                where t == null || visibles.Contains(t.ServicioId)
                select i;
        if (estado is { } e) q = q.Where(i => i.Estado == e);
        if (desde is { } d) q = q.Where(i => i.Fecha >= d);
        if (hasta is { } h) q = q.Where(i => i.Fecha <= h);
        return await ComponerAsync(await q.OrderByDescending(i => i.Fecha).ThenByDescending(i => i.FechaRegistro).Take(300).ToListAsync(ct), ct);
    }

    public async Task<IReadOnlyList<IncidenciaDiaDto>> MisIncidenciasAsync(CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        var lista = await db.Incidencias.Where(i => i.RegistradaPorUsuarioId == uid).OrderByDescending(i => i.Fecha).Take(100).ToListAsync(ct);
        return await ComponerAsync(lista, ct);
    }

    public async Task<IncidenciaDiaDto> ResolverAsync(Guid id, string? resolucion, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        await db.EnTransaccionAsync(async token =>
        {
            var inc = await db.Incidencias.FirstOrDefaultAsync(i => i.Id == id, token) ?? throw new ExcepcionNoEncontrado("Incidencia no encontrada.");
            if (inc.Estado == EstadoIncidencia.Resuelta) throw new ExcepcionConflicto("La incidencia ya está resuelta.");
            inc.Resolver(uid, reloj.GetUtcNow(), resolucion);
            if (inc.RegistradaPorUsuarioId != uid)
                notificaciones.Crear(org, inc.RegistradaPorUsuarioId, TipoNotificacion.IncidenciaResuelta, "Incidencia resuelta",
                    $"La planificación ha resuelto la incidencia del {inc.Fecha:dd/MM/yyyy}.", inc.Id);
            await db.SaveChangesAsync(token);
            return true;
        }, ct);
        return (await ComponerAsync(await db.Incidencias.Where(i => i.Id == id).ToListAsync(ct), ct)).Single();
    }

    public static string TextoTipo(TipoIncidencia t) => t switch
    {
        TipoIncidencia.Retraso => "Retraso",
        TipoIncidencia.NoPresentado => "No presentado",
        TipoIncidencia.SalidaAnticipada => "Salida anticipada",
        TipoIncidencia.CambioDeUltimaHora => "Cambio de última hora",
        _ => "Incidencia"
    };

    private async Task<IReadOnlyList<IncidenciaDiaDto>> ComponerAsync(List<Incidencia> lista, CancellationToken ct)
    {
        if (lista.Count == 0) return [];
        var profIds = lista.Where(i => i.ProfesionalId != null).Select(i => i.ProfesionalId!.Value).Distinct().ToList();
        var profesionales = await db.Profesionales.Where(p => profIds.Contains(p.Id)).Select(p => new { p.Id, N = p.Nombre + " " + p.Apellidos }).ToDictionaryAsync(p => p.Id, p => p.N, ct);
        var turnoIds = lista.Where(i => i.TurnoId != null).Select(i => i.TurnoId!.Value).Distinct().ToList();
        var turnos = await (from t in db.Turnos where turnoIds.Contains(t.Id)
                            join tt in db.TiposTurno on t.TipoTurnoId equals tt.Id
                            join s in db.Servicios on t.ServicioId equals s.Id
                            select new { t.Id, Texto = tt.Nombre + " · " + s.Nombre }).ToDictionaryAsync(x => x.Id, x => x.Texto, ct);
        var usIds = lista.Select(i => i.RegistradaPorUsuarioId).Distinct().ToList();
        var usuarios = await db.Usuarios.Where(u => usIds.Contains(u.Id)).ToDictionaryAsync(u => u.Id, u => u.NombreCompleto, ct);
        return lista.Select(i => new IncidenciaDiaDto(i.Id, i.Fecha, i.Tipo, i.Estado, i.ProfesionalId,
            i.ProfesionalId is { } p ? profesionales.GetValueOrDefault(p) : null, i.TurnoId, i.TurnoId is { } t ? turnos.GetValueOrDefault(t) : null,
            i.Descripcion, usuarios.GetValueOrDefault(i.RegistradaPorUsuarioId, "—"), i.FechaRegistro, i.Resolucion, i.FechaResolucion)).ToList();
    }
}
