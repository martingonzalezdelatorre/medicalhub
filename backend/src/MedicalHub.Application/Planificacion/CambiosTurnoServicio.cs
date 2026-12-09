using MedicalHub.Application.Comun;
using MedicalHub.Application.Notificaciones;
using MedicalHub.Application.Reglas;
using MedicalHub.Domain.Identidad;
using MedicalHub.Domain.Notificaciones;
using MedicalHub.Domain.Planificacion;
using MedicalHub.Domain.Profesionales;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Planificacion;

public sealed record SolicitudCambioTurno(Guid AsignacionOrigenId, Guid CompaneroId, Guid? AsignacionDestinoId, string? Motivo);
public sealed record SolicitudRespuestaCambio(string? Motivo);
public sealed record SolicitudAprobarCambio(SolicitudExcepcion? Excepcion);
public sealed record SolicitudDenegarCambio(string Motivo);
public sealed record ConfiguracionCambiosDto(bool AprobacionAutomatica);

/// <param name="Turno">Descripción legible del turno: «dd/MM/yyyy · Mañana 08:00–15:00 · Servicio (Centro)».</param>
public sealed record CambioTurnoDto(Guid Id, EstadoCambioTurno Estado, Guid SolicitanteId, string Solicitante, Guid CompaneroId, string Companero,
    Guid AsignacionOrigenId, DateOnly FechaOrigen, string TurnoOrigen, Guid? AsignacionDestinoId, DateOnly? FechaDestino, string? TurnoDestino,
    string? Motivo, DateTimeOffset FechaSolicitud, string? MotivoRespuesta, string? MotivoDecision, bool AprobadoAutomaticamente,
    bool SoySolicitante = false, bool SoyCompanero = false);

public sealed record TurnoCompaneroDto(Guid AsignacionId, DateOnly Fecha, string Turno);
public sealed record CompaneroCambioDto(Guid ProfesionalId, string Nombre, IReadOnlyList<TurnoCompaneroDto> Turnos);

/// <summary>
/// Cambios de turno entre compañeros. El solicitante propone (cesión o intercambio), el compañero acepta o rechaza y, según la sociedad,
/// el cambio se aplica solo (si cumple las reglas) o lo autoriza la planificación. El cuadrante solo cambia cuando se aprueba.
/// </summary>
public sealed class CambiosTurnoServicio(IAppDbContext db, IContextoActual contexto, TimeProvider reloj, AsignacionesServicio asignaciones, NotificacionesServicio notificaciones)
{
    // ───────────── Del profesional ─────────────

    /// <summary>Compañeros a quienes se puede pedir el cambio de un turno propio, con sus próximos turnos por si se quiere un intercambio.</summary>
    public async Task<IReadOnlyList<CompaneroCambioDto>> CompanerosAsync(Guid asignacionId, CancellationToken ct)
    {
        var yo = await ProfesionalPropioAsync(ct);
        var ahora = reloj.GetUtcNow();
        var origen = await db.Asignaciones.AsNoTracking().FirstOrDefaultAsync(a => a.Id == asignacionId && a.ProfesionalId == yo.Id && a.Estado != EstadoAsignacion.Cancelada, ct)
            ?? throw new ExcepcionNoEncontrado("Turno no encontrado.");
        var servicioId = await db.Turnos.Where(t => t.Id == origen.TurnoId).Select(t => t.ServicioId).FirstAsync(ct);

        var companeros = await db.Profesionales.AsNoTracking()
            .Where(p => p.Activo && p.UsuarioId != null && p.Id != yo.Id && p.ServiciosAutorizados.Any(s => s.ServicioId == servicioId))
            .OrderBy(p => p.Apellidos).ThenBy(p => p.Nombre).ToListAsync(ct);
        var ids = companeros.Select(c => c.Id).ToList();
        var futuras = await db.Asignaciones.AsNoTracking()
            .Where(a => ids.Contains(a.ProfesionalId) && a.Estado != EstadoAsignacion.Cancelada && a.InicioUtc > ahora)
            .OrderBy(a => a.InicioUtc).Take(400).ToListAsync(ct);
        var info = await InfoAsync(futuras.Select(a => a.Id).ToList(), ct);
        return companeros.Select(c => new CompaneroCambioDto(c.Id, c.NombreCompleto,
            futuras.Where(a => a.ProfesionalId == c.Id && info.ContainsKey(a.Id) && info[a.Id].ServicioId == servicioId).Take(15)
                .Select(a => new TurnoCompaneroDto(a.Id, info[a.Id].Fecha, info[a.Id].Texto)).ToList())).ToList();
    }

    /// <summary>Próximos turnos propios, entre los que elegir el que se quiere cambiar.</summary>
    public async Task<IReadOnlyList<TurnoCompaneroDto>> MisTurnosAsync(CancellationToken ct)
    {
        var yo = await ProfesionalPropioAsync(ct);
        var ahora = reloj.GetUtcNow();
        var mias = await db.Asignaciones.AsNoTracking().Where(a => a.ProfesionalId == yo.Id && a.Estado != EstadoAsignacion.Cancelada && a.InicioUtc > ahora)
            .OrderBy(a => a.InicioUtc).Take(60).ToListAsync(ct);
        var info = await InfoAsync(mias.Select(a => a.Id).ToList(), ct);
        return mias.Where(a => info.ContainsKey(a.Id)).Select(a => new TurnoCompaneroDto(a.Id, info[a.Id].Fecha, info[a.Id].Etiqueta)).ToList();
    }

    public async Task<CambioTurnoDto> SolicitarAsync(SolicitudCambioTurno s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var yo = await ProfesionalPropioAsync(ct);
        var ahora = reloj.GetUtcNow();

        var id = await db.EnTransaccionAsync(async token =>
        {
            var origen = await db.Asignaciones.FirstOrDefaultAsync(a => a.Id == s.AsignacionOrigenId && a.ProfesionalId == yo.Id, token)
                ?? throw new ExcepcionNoEncontrado("Turno no encontrado.");
            if (!origen.EstaActiva || origen.InicioUtc <= ahora) throw new ExcepcionConflicto("Solo se pueden cambiar turnos futuros que sigan asignados.");
            var companero = await db.Profesionales.FirstOrDefaultAsync(p => p.Id == s.CompaneroId, token) ?? throw new ExcepcionNoEncontrado("Compañero no encontrado.");
            if (!companero.Activo || companero.UsuarioId is null) throw new ExcepcionConflicto("Ese compañero no puede recibir la solicitud.");
            var servicioOrigen = await db.Turnos.Where(t => t.Id == origen.TurnoId).Select(t => t.ServicioId).FirstAsync(token);
            Asignacion? destino = null;
            if (s.AsignacionDestinoId is { } d)
            {
                destino = await db.Asignaciones.FirstOrDefaultAsync(a => a.Id == d && a.ProfesionalId == companero.Id, token) ?? throw new ExcepcionNoEncontrado("El turno del compañero no existe.");
                if (!destino.EstaActiva || destino.InicioUtc <= ahora) throw new ExcepcionConflicto("Solo se pueden cambiar turnos futuros que sigan asignados.");
            }
            var abiertos = db.CambiosTurno.Where(c => c.Estado == EstadoCambioTurno.PendienteCompanero || c.Estado == EstadoCambioTurno.PendienteAutorizacion);
            if (await abiertos.AnyAsync(c => c.AsignacionOrigenId == origen.Id || c.AsignacionDestinoId == origen.Id
                    || (destino != null && (c.AsignacionOrigenId == destino.Id || c.AsignacionDestinoId == destino.Id)), token))
                throw new ExcepcionConflicto("Ya hay una solicitud de cambio abierta para alguno de esos turnos.");

            var cambio = new CambioTurno(org, yo.Id, companero.Id, origen.Id, destino?.Id, s.Motivo, ahora);
            db.CambiosTurno.Add(cambio);
            var info = await InfoAsync([origen.Id], token);
            notificaciones.Crear(org, companero.UsuarioId.Value, TipoNotificacion.CambioTurnoSolicitado, "Solicitud de cambio de turno",
                $"{yo.NombreCompleto} le propone {(destino is null ? "que cubra" : "cambiar")} el turno {info[origen.Id].Etiqueta}.", cambio.Id);
            await db.SaveChangesAsync(token);
            return cambio.Id;
        }, ct);
        return (await ComponerAsync([await db.CambiosTurno.FirstAsync(c => c.Id == id, ct)], ct)).Single();
    }

    public async Task<IReadOnlyList<CambioTurnoDto>> MisCambiosAsync(CancellationToken ct)
    {
        var yo = await ProfesionalPropioAsync(ct);
        var lista = await db.CambiosTurno.Where(c => c.SolicitanteId == yo.Id || c.CompaneroId == yo.Id).OrderByDescending(c => c.FechaSolicitud).Take(100).ToListAsync(ct);
        return (await ComponerAsync(lista, ct)).Select(d => d with { SoySolicitante = d.SolicitanteId == yo.Id, SoyCompanero = d.CompaneroId == yo.Id }).ToList();
    }

    public async Task<CambioTurnoDto> AceptarAsync(Guid id, string? motivo, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var yo = await ProfesionalPropioAsync(ct);
        var automatico = await db.Organizaciones.Where(o => o.Id == org).Select(o => o.AprobacionAutomaticaCambios).FirstAsync(ct);

        await db.EnTransaccionAsync(async token =>
        {
            var c = await db.CambiosTurno.FirstOrDefaultAsync(x => x.Id == id && x.CompaneroId == yo.Id, token) ?? throw new ExcepcionNoEncontrado("Solicitud no encontrada.");
            if (c.Estado != EstadoCambioTurno.PendienteCompanero) throw new ExcepcionConflicto("La solicitud ya fue respondida.");
            c.Aceptar(reloj.GetUtcNow(), motivo);
            var info = await InfoAsync([c.AsignacionOrigenId], token);
            await notificaciones.CrearParaProfesionalAsync(org, c.SolicitanteId, TipoNotificacion.CambioTurnoAceptado, "Cambio de turno aceptado",
                $"{yo.NombreCompleto} acepta el cambio del turno {info[c.AsignacionOrigenId].Etiqueta}.{(automatico ? "" : " Pendiente de autorización.")}", c.Id, token);
            if (!automatico)
                await notificaciones.CrearParaCoordinacionAsync(org, TipoNotificacion.CambioTurnoAceptado, "Cambio de turno por autorizar",
                    $"Hay un cambio de turno aceptado por los dos compañeros: {info[c.AsignacionOrigenId].Etiqueta}.", c.Id, token);
            await db.SaveChangesAsync(token);
            return true;
        }, ct);

        if (automatico)
        {
            try { await AplicarAsync(id, null, null, ct); }
            catch (Exception e) when (e is ExcepcionReglas or ExcepcionConflicto)
            {
                // No cumple las reglas o cambió la situación: queda a la espera de la planificación, que decide con la información completa.
                await db.EnTransaccionAsync(async token =>
                {
                    await notificaciones.CrearParaCoordinacionAsync(org, TipoNotificacion.CambioTurnoAceptado, "Cambio de turno por autorizar",
                        $"Un cambio de turno aceptado no se ha podido aplicar solo: {e.Message}", id, token);
                    await db.SaveChangesAsync(token);
                    return true;
                }, ct);
            }
        }
        return (await ComponerAsync([await db.CambiosTurno.FirstAsync(c => c.Id == id, ct)], ct)).Single();
    }

    public async Task RechazarAsync(Guid id, string? motivo, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var yo = await ProfesionalPropioAsync(ct);
        await db.EnTransaccionAsync(async token =>
        {
            var c = await db.CambiosTurno.FirstOrDefaultAsync(x => x.Id == id && x.CompaneroId == yo.Id, token) ?? throw new ExcepcionNoEncontrado("Solicitud no encontrada.");
            if (c.Estado != EstadoCambioTurno.PendienteCompanero) throw new ExcepcionConflicto("La solicitud ya fue respondida.");
            c.Rechazar(reloj.GetUtcNow(), motivo);
            var info = await InfoAsync([c.AsignacionOrigenId], token);
            await notificaciones.CrearParaProfesionalAsync(org, c.SolicitanteId, TipoNotificacion.CambioTurnoRechazado, "Cambio de turno rechazado",
                $"{yo.NombreCompleto} no puede cambiar el turno {info[c.AsignacionOrigenId].Etiqueta}.", c.Id, token);
            await db.SaveChangesAsync(token);
            return true;
        }, ct);
    }

    public async Task CancelarAsync(Guid id, CancellationToken ct)
    {
        var yo = await ProfesionalPropioAsync(ct);
        await db.EnTransaccionAsync(async token =>
        {
            var c = await db.CambiosTurno.FirstOrDefaultAsync(x => x.Id == id && x.SolicitanteId == yo.Id, token) ?? throw new ExcepcionNoEncontrado("Solicitud no encontrada.");
            if (!c.EstaAbierto) throw new ExcepcionConflicto("La solicitud ya no está abierta.");
            c.Cancelar(reloj.GetUtcNow());
            await db.SaveChangesAsync(token);
            return true;
        }, ct);
    }

    // ───────────── De la planificación ─────────────

    public async Task<IReadOnlyList<CambioTurnoDto>> ListarAsync(EstadoCambioTurno? estado, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var visibles = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
        var q = from c in db.CambiosTurno
                join a in db.Asignaciones on c.AsignacionOrigenId equals a.Id
                join t in db.Turnos on a.TurnoId equals t.Id
                where visibles.Contains(t.ServicioId)
                select c;
        if (estado is { } e) q = q.Where(c => c.Estado == e);
        return await ComponerAsync(await q.OrderByDescending(c => c.FechaSolicitud).Take(200).ToListAsync(ct), ct);
    }

    public async Task<CambioTurnoDto> AprobarAsync(Guid id, SolicitudExcepcion? excepcion, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        await AplicarAsync(id, uid, excepcion, ct);
        return (await ComponerAsync([await db.CambiosTurno.FirstAsync(c => c.Id == id, ct)], ct)).Single();
    }

    public async Task DenegarAsync(Guid id, string motivo, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        if (string.IsNullOrWhiteSpace(motivo))
            throw new ExcepcionValidacion(new Dictionary<string, string[]> { [nameof(motivo)] = ["Indique el motivo."] });
        await db.EnTransaccionAsync(async token =>
        {
            var c = await db.CambiosTurno.FirstOrDefaultAsync(x => x.Id == id, token) ?? throw new ExcepcionNoEncontrado("Solicitud no encontrada.");
            if (c.Estado != EstadoCambioTurno.PendienteAutorizacion) throw new ExcepcionConflicto("Solo se puede denegar un cambio aceptado por el compañero.");
            c.Denegar(uid, reloj.GetUtcNow(), motivo.Trim());
            var info = await InfoAsync([c.AsignacionOrigenId], token);
            var texto = $"La planificación no ha autorizado el cambio del turno {info[c.AsignacionOrigenId].Etiqueta}.";
            await notificaciones.CrearParaProfesionalAsync(org, c.SolicitanteId, TipoNotificacion.CambioTurnoDenegado, "Cambio de turno no autorizado", texto, c.Id, token);
            await notificaciones.CrearParaProfesionalAsync(org, c.CompaneroId, TipoNotificacion.CambioTurnoDenegado, "Cambio de turno no autorizado", texto, c.Id, token);
            await db.SaveChangesAsync(token);
            return true;
        }, ct);
    }

    public async Task<ConfiguracionCambiosDto> ConfiguracionAsync(CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        return new ConfiguracionCambiosDto(await db.Organizaciones.Where(o => o.Id == org).Select(o => o.AprobacionAutomaticaCambios).FirstAsync(ct));
    }

    public async Task<ConfiguracionCambiosDto> EstablecerConfiguracionAsync(ConfiguracionCambiosDto s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var o = await db.Organizaciones.FirstAsync(x => x.Id == org, ct);
        o.EstablecerAprobacionAutomaticaCambios(s.AprobacionAutomatica);
        await db.SaveChangesAsync(ct);
        return s;
    }

    // ───────────── Internos ─────────────

    /// <summary>Aplica el cambio en el cuadrante y lo marca como aprobado. <paramref name="usuarioId"/> null = aprobación automática.</summary>
    private async Task AplicarAsync(Guid id, Guid? usuarioId, SolicitudExcepcion? excepcion, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var c = await db.CambiosTurno.AsNoTracking().FirstOrDefaultAsync(x => x.Id == id, ct) ?? throw new ExcepcionNoEncontrado("Solicitud no encontrada.");
        if (c.Estado != EstadoCambioTurno.PendienteAutorizacion) throw new ExcepcionConflicto("Solo se puede aprobar un cambio aceptado por el compañero.");
        if (usuarioId is not null)
        {
            var visibles = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
            var visible = await (from a in db.Asignaciones join t in db.Turnos on a.TurnoId equals t.Id
                                 where a.Id == c.AsignacionOrigenId && visibles.Contains(t.ServicioId) select a.Id).AnyAsync(ct);
            if (!visible) throw new ExcepcionNoEncontrado("Solicitud no encontrada.");
        }

        await asignaciones.IntercambiarAsync(c.AsignacionOrigenId, c.AsignacionDestinoId, c.CompaneroId, excepcion, ct);

        await db.EnTransaccionAsync(async token =>
        {
            var cambio = await db.CambiosTurno.FirstAsync(x => x.Id == id, token);
            var ahora = reloj.GetUtcNow();
            cambio.Aprobar(usuarioId, ahora);
            // Cualquier otra solicitud abierta sobre esos turnos ya no tiene sentido.
            var ids = new[] { cambio.AsignacionOrigenId, cambio.AsignacionDestinoId ?? Guid.Empty };
            foreach (var otra in await db.CambiosTurno.Where(x => x.Id != id && x.Estado != EstadoCambioTurno.Aprobado && x.Estado != EstadoCambioTurno.Denegado
                         && x.Estado != EstadoCambioTurno.Cancelado && x.Estado != EstadoCambioTurno.RechazadoCompanero
                         && (ids.Contains(x.AsignacionOrigenId) || (x.AsignacionDestinoId != null && ids.Contains(x.AsignacionDestinoId.Value)))).ToListAsync(token))
                otra.Cancelar(ahora);
            var info = await InfoAsync([cambio.AsignacionOrigenId], token);
            var texto = $"Cambio de turno confirmado: {info[cambio.AsignacionOrigenId].Etiqueta}.";
            await notificaciones.CrearParaProfesionalAsync(org, cambio.SolicitanteId, TipoNotificacion.CambioTurnoAprobado, "Cambio de turno confirmado", texto, cambio.Id, token);
            await notificaciones.CrearParaProfesionalAsync(org, cambio.CompaneroId, TipoNotificacion.CambioTurnoAprobado, "Cambio de turno confirmado", texto, cambio.Id, token);
            await db.SaveChangesAsync(token);
            return true;
        }, ct);
    }

    private sealed record InfoAsignacion(DateOnly Fecha, string Texto, string Etiqueta, Guid ServicioId);

    private async Task<Dictionary<Guid, InfoAsignacion>> InfoAsync(IReadOnlyCollection<Guid> ids, CancellationToken ct)
    {
        var filas = await (
            from a in db.Asignaciones where ids.Contains(a.Id)
            join t in db.Turnos on a.TurnoId equals t.Id
            join tt in db.TiposTurno on t.TipoTurnoId equals tt.Id
            join s in db.Servicios on t.ServicioId equals s.Id
            join c in db.Centros on s.CentroId equals c.Id
            select new { a.Id, t.Fecha, t.InicioUtc, t.FinUtc, Tipo = tt.Nombre, t.ServicioId, Servicio = s.Nombre, Centro = c.Nombre, c.ZonaHoraria }).ToListAsync(ct);
        return filas.ToDictionary(f => f.Id, f =>
        {
            var turno = $"{f.Tipo} {CalculadoraHorario.ALocal(f.ZonaHoraria, f.InicioUtc):HH\\:mm}–{CalculadoraHorario.ALocal(f.ZonaHoraria, f.FinUtc):HH\\:mm}";
            return new InfoAsignacion(f.Fecha, turno, $"{f.Fecha:dd/MM/yyyy} · {turno} · {f.Servicio} ({f.Centro})", f.ServicioId);
        });
    }

    private async Task<IReadOnlyList<CambioTurnoDto>> ComponerAsync(List<CambioTurno> lista, CancellationToken ct)
    {
        if (lista.Count == 0) return [];
        var asigIds = lista.SelectMany(c => new[] { c.AsignacionOrigenId, c.AsignacionDestinoId ?? Guid.Empty }).Where(x => x != Guid.Empty).Distinct().ToList();
        var info = await InfoAsync(asigIds, ct);
        var profIds = lista.SelectMany(c => new[] { c.SolicitanteId, c.CompaneroId }).Distinct().ToList();
        var nombres = await db.Profesionales.Where(p => profIds.Contains(p.Id)).Select(p => new { p.Id, p.Nombre, p.Apellidos })
            .ToDictionaryAsync(p => p.Id, p => $"{p.Nombre} {p.Apellidos}", ct);
        return lista.Select(c =>
        {
            var o = info.GetValueOrDefault(c.AsignacionOrigenId);
            var d = c.AsignacionDestinoId is { } did ? info.GetValueOrDefault(did) : null;
            return new CambioTurnoDto(c.Id, c.Estado, c.SolicitanteId, nombres.GetValueOrDefault(c.SolicitanteId, "—"), c.CompaneroId, nombres.GetValueOrDefault(c.CompaneroId, "—"),
                c.AsignacionOrigenId, o?.Fecha ?? default, o is null ? "—" : $"{o.Texto} · {o.Etiqueta.Split(" · ").Skip(2).FirstOrDefault()}",
                c.AsignacionDestinoId, d?.Fecha, d is null ? null : $"{d.Texto} · {d.Etiqueta.Split(" · ").Skip(2).FirstOrDefault()}",
                c.Motivo, c.FechaSolicitud, c.MotivoRespuesta, c.MotivoDecision, c.AprobadoAutomaticamente);
        }).ToList();
    }

    private async Task<Profesional> ProfesionalPropioAsync(CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        return await db.Profesionales.FirstOrDefaultAsync(p => p.UsuarioId == uid, ct)
            ?? throw new ExcepcionNoEncontrado("Su usuario no está vinculado a ninguna ficha profesional.");
    }
}
