using MedicalHub.Application.Comun;
using MedicalHub.Application.Planificacion;
using MedicalHub.Domain.Comun;
using MedicalHub.Domain.Horas;
using MedicalHub.Domain.Planificacion;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Horas;

/// <summary>
/// Turnos hechos fuera de la planificación. El profesional los añade al terminar (o los genera su fichaje) y quedan pendientes hasta
/// que los aprueba administración, RR. HH. o un responsable de hospital (este solo en sus centros). Solo los aprobados computan.
/// El importe es horas × precio por hora de la categoría del profesional.
/// </summary>
public sealed class TurnosExtraServicio(IAppDbContext db, IContextoActual contexto, TimeProvider reloj)
{
    public const int MaxDiasAtras = 31;
    /// <summary>Margen alrededor del turno extra para deducir su servicio a partir del turno planificado más cercano.</summary>
    public static readonly TimeSpan VentanaServicio = TimeSpan.FromHours(12);

    // ───────────── Profesional ─────────────

    public async Task<TurnoExtraDto> SolicitarAsync(SolicitudTurnoExtra s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        var profesionalId = await ProfesionalIdAsync(ct);
        var ahora = reloj.GetUtcNow();

        var id = await db.EnTransaccionAsync(async token =>
        {
            await db.BloquearAsync($"turno-extra:{profesionalId}", token);
            var referencia = new DateTimeOffset(s.Fecha.ToDateTime(s.Inicio), TimeSpan.Zero);
            var servicioId = await db.ResolverServicioExtraAsync(profesionalId, referencia, token);
            var zona = await ZonaDeServicioAsync(servicioId, token);
            var (inicio, fin) = CalculadoraHorario.Resolver(zona, s.Fecha, s.Inicio, s.Fin);

            var v = new Validador();
            v.Cuando(fin > ahora, nameof(s.Fin), "Solo puede añadir turnos que ya han terminado.");
            v.Cuando(inicio < ahora.AddDays(-MaxDiasAtras), nameof(s.Fecha), $"No puede añadir turnos de hace más de {MaxDiasAtras} días.");
            v.LanzarSiHayErrores();

            if (await db.Asignaciones.AnyAsync(a => a.ProfesionalId == profesionalId && a.Estado != EstadoAsignacion.Cancelada && a.InicioUtc < fin && a.FinUtc > inicio, token))
                throw new ExcepcionConflicto("Ese horario coincide con un turno que ya tiene planificado.");
            if (await db.TurnosExtra.AnyAsync(t => t.ProfesionalId == profesionalId && t.Estado != EstadoTurnoExtra.Rechazado && t.InicioUtc < fin && t.FinUtc > inicio, token))
                throw new ExcepcionConflicto("Ese horario coincide con otro turno extra suyo.");

            TurnoExtra extra;
            try { extra = new TurnoExtra(org, profesionalId, servicioId, s.Fecha, inicio, fin, 0, OrigenTurnoExtra.Manual, s.Motivo, null, uid, ahora); }
            catch (ExcepcionDominio e) { throw new ExcepcionValidacion(new Dictionary<string, string[]> { [nameof(s.Fin)] = [e.Message] }); }
            db.TurnosExtra.Add(extra);
            await db.SaveChangesAsync(token);
            return extra.Id;
        }, ct);
        return (await ComponerAsync(db.TurnosExtra.Where(t => t.Id == id), ct)).Single();
    }

    /// <summary>Todos los turnos extra del profesional conectado en el rango (también los rechazados, con su motivo).</summary>
    public async Task<IReadOnlyList<TurnoExtraDto>> MisAsync(DateOnly desde, DateOnly hasta, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        HorasServicio.ValidarRango(desde, hasta);
        var profesionalId = await ProfesionalIdAsync(ct);
        return await ComponerAsync(db.TurnosExtra.Where(t => t.ProfesionalId == profesionalId && t.Fecha >= desde && t.Fecha <= hasta), ct);
    }

    // ───────────── Aprobación ─────────────

    /// <summary>Turnos extra del alcance del usuario (por defecto, los pendientes de aprobar).</summary>
    public async Task<IReadOnlyList<TurnoExtraDto>> ListarAsync(EstadoTurnoExtra? estado, DateOnly? desde, DateOnly? hasta, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var servicios = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
        var buscado = estado ?? EstadoTurnoExtra.Pendiente;
        var q = db.TurnosExtra.Where(t => servicios.Contains(t.ServicioId) && t.Estado == buscado);
        if (desde is { } d) q = q.Where(t => t.Fecha >= d);
        if (hasta is { } h) q = q.Where(t => t.Fecha <= h);
        return await ComponerAsync(q, ct);
    }

    public Task<TurnoExtraDto> AprobarAsync(Guid id, CancellationToken ct) => ResolverAsync(id, (t, uid, ahora) => t.Aprobar(uid, ahora), ct);

    public Task<TurnoExtraDto> RechazarAsync(Guid id, DecisionTurnoExtra d, CancellationToken ct)
    {
        var motivo = d.Motivo?.Trim() ?? "";
        new Validador()
            .Cuando(motivo.Length < TurnoExtra.MinMotivoRechazo || motivo.Length > TurnoExtra.MaxMotivo, nameof(d.Motivo),
                $"El motivo debe tener entre {TurnoExtra.MinMotivoRechazo} y {TurnoExtra.MaxMotivo} caracteres.")
            .LanzarSiHayErrores();
        return ResolverAsync(id, (t, uid, ahora) => t.Rechazar(uid, ahora, motivo), ct);
    }

    private async Task<TurnoExtraDto> ResolverAsync(Guid id, Action<TurnoExtra, Guid, DateTimeOffset> accion, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        var servicios = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
        var extra = await db.TurnosExtra.Where(t => t.Id == id && servicios.Contains(t.ServicioId)).FirstOrDefaultAsync(ct)
            ?? throw new ExcepcionNoEncontrado("Turno extra no encontrado.");
        if (await db.Profesionales.AnyAsync(p => p.Id == extra.ProfesionalId && p.UsuarioId == uid, ct))
            throw new ExcepcionProhibido("No puede resolver sus propios turnos extra.");
        try { accion(extra, uid, reloj.GetUtcNow()); }
        catch (ExcepcionDominio e) { throw new ExcepcionConflicto(e.Message); }
        await db.SaveChangesAsync(ct);
        return (await ComponerAsync(db.TurnosExtra.Where(t => t.Id == id), ct)).Single();
    }

    // ───────────── Internos ─────────────

    private async Task<Guid> ProfesionalIdAsync(CancellationToken ct)
    {
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        return await db.Profesionales.Where(p => p.UsuarioId == uid).Select(p => (Guid?)p.Id).FirstOrDefaultAsync(ct)
            ?? throw new ExcepcionNoEncontrado("Su usuario no está vinculado a ninguna ficha profesional.");
    }

    private async Task<string> ZonaDeServicioAsync(Guid servicioId, CancellationToken ct)
        => await (from s in db.Servicios join c in db.Centros on s.CentroId equals c.Id where s.Id == servicioId select c.ZonaHoraria).FirstAsync(ct);

    public async Task<IReadOnlyList<TurnoExtraDto>> ComponerAsync(IQueryable<TurnoExtra> consulta, CancellationToken ct)
    {
        var extras = await consulta.OrderBy(t => t.InicioUtc).AsNoTracking().ToListAsync(ct);
        if (extras.Count == 0) return [];
        var profIds = extras.Select(t => t.ProfesionalId).Distinct().ToList();
        var servIds = extras.Select(t => t.ServicioId).Distinct().ToList();
        var profesionales = await db.Profesionales.Where(p => profIds.Contains(p.Id))
            .Select(p => new { p.Id, p.Nombre, p.Apellidos, p.CategoriaId }).ToDictionaryAsync(p => p.Id, ct);
        var categorias = await db.CategoriasProfesionales.ToDictionaryAsync(c => c.Id, c => c.Nombre, ct);
        var verCostes = contexto.TieneRol(MedicalHub.Domain.Identidad.Rol.AdministradorSociedad);
        var tarifas = await db.TarifasHora.ToDictionaryAsync(t => t.CategoriaProfesionalId, t => t.ImportePorHora, ct);
        var servicios = await (from s in db.Servicios join c in db.Centros on s.CentroId equals c.Id where servIds.Contains(s.Id)
                               select new { s.Id, Servicio = s.Nombre, Centro = c.Nombre, c.ZonaHoraria }).ToDictionaryAsync(x => x.Id, ct);

        return extras.Select(t =>
        {
            var p = profesionales[t.ProfesionalId];
            var s = servicios[t.ServicioId];
            var inicio = CalculadoraHorario.ALocal(s.ZonaHoraria, t.InicioUtc);
            var fin = CalculadoraHorario.ALocal(s.ZonaHoraria, t.FinUtc);
            // Tarifas e importes: solo los ve el administrador general.
            decimal? porHora = verCostes && tarifas.TryGetValue(p.CategoriaId, out var imp) ? imp : null;
            return new TurnoExtraDto(t.Id, t.ProfesionalId, $"{p.Nombre} {p.Apellidos}".Trim(), categorias.GetValueOrDefault(p.CategoriaId, "—"),
                t.ServicioId, s.Servicio, s.Centro, t.Fecha, inicio.ToString("HH:mm"), fin.ToString("HH:mm"), DateOnly.FromDateTime(fin) > t.Fecha,
                Math.Round(t.Horas, 2), t.EsMedioTurno, t.Origen, t.Estado, t.Motivo, t.MotivoResolucion, porHora,
                porHora is null ? null : decimal.Round(porHora.Value * t.Minutos / 60m, 2), t.FechaSolicitud);
        }).ToList();
    }
}

public static class ServicioDeTurnoExtra
{
    /// <summary>
    /// Servicio al que se imputa un turno extra: el de su turno planificado más cercano (±12 h) o, si no tiene, el único servicio
    /// en el que está autorizado a trabajar.
    /// </summary>
    public static async Task<Guid> ResolverServicioExtraAsync(this IAppDbContext db, Guid profesionalId, DateTimeOffset referencia, CancellationToken ct)
        => await db.IntentarResolverServicioExtraAsync(profesionalId, referencia, ct)
           ?? throw new ExcepcionConflicto("No se puede deducir el servicio: no tiene turnos cercanos y trabaja en varios servicios. Contacte con la coordinación.");

    /// <summary>Como <see cref="ResolverServicioExtraAsync"/>, pero devuelve null si el servicio no se puede deducir.</summary>
    public static async Task<Guid?> IntentarResolverServicioExtraAsync(this IAppDbContext db, Guid profesionalId, DateTimeOffset referencia, CancellationToken ct)
    {
        var desde = referencia - TurnosExtraServicio.VentanaServicio;
        var hasta = referencia + TurnosExtraServicio.VentanaServicio;
        var cercano = await (from a in db.Asignaciones.AsNoTracking()
                             where a.ProfesionalId == profesionalId && a.Estado != EstadoAsignacion.Cancelada && a.InicioUtc <= hasta && a.FinUtc >= desde
                             join t in db.Turnos on a.TurnoId equals t.Id
                             orderby a.FinUtc descending
                             select (Guid?)t.ServicioId).FirstOrDefaultAsync(ct);
        if (cercano is { } s) return s;

        var autorizados = await db.Profesionales.Where(p => p.Id == profesionalId).SelectMany(p => p.ServiciosAutorizados)
            .Select(x => x.ServicioId).ToListAsync(ct);
        return autorizados.Count == 1 ? autorizados[0] : null;
    }
}
