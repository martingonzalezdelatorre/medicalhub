using MedicalHub.Application.Comun;
using MedicalHub.Application.Notificaciones;
using MedicalHub.Domain.Comun;
using MedicalHub.Domain.Notificaciones;
using MedicalHub.Domain.Profesionales;
using MedicalHub.Domain.Planificacion;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Planificacion;

/// <summary>
/// Asignación de profesionales a las plazas de una necesidad de cobertura. Solo se aplican validaciones estructurales
/// (plazas libres, profesional activo y autorizado en el servicio, categoría compatible, sin duplicados en el turno).
/// Las operaciones críticas se serializan con bloqueos por necesidad y por profesional dentro de una transacción,
/// de modo que dos peticiones simultáneas no pueden llenar una plaza dos veces.
/// </summary>
public sealed class AsignacionesServicio(IAppDbContext db, IContextoActual contexto, TimeProvider reloj, NotificacionesServicio notificaciones)
{
    /// <param name="vacanteId">Si se indica, la asignación cubre esa vacante y la cierra en la misma transacción.</param>
    public async Task<AsignacionDto> AsignarAsync(Guid necesidadId, Guid profesionalId, CancellationToken ct, Guid? vacanteId = null)
    {
        var org = contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");

        return await db.EnTransaccionAsync(async token =>
        {
            // Orden fijo de bloqueos para evitar interbloqueos entre peticiones cruzadas.
            foreach (var recurso in new[] { $"necesidad:{necesidadId}", $"profesional:{profesionalId}" }.Order(StringComparer.Ordinal))
                await db.BloquearAsync(recurso, token);

            var visibles = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
            var necesidad = await db.Necesidades.FirstOrDefaultAsync(n => n.Id == necesidadId, token)
                ?? throw new ExcepcionNoEncontrado("Necesidad de cobertura no encontrada.");
            var turno = await db.Turnos.FirstOrDefaultAsync(t => t.Id == necesidad.TurnoId && visibles.Contains(t.ServicioId), token)
                ?? throw new ExcepcionNoEncontrado("Necesidad de cobertura no encontrada.");
            Vacante? vacante = null;
            if (vacanteId is { } vid)
            {
                vacante = await db.Vacantes.FirstOrDefaultAsync(v => v.Id == vid && v.NecesidadId == necesidadId, token)
                    ?? throw new ExcepcionNoEncontrado("Vacante no encontrada.");
                if (vacante.Estado != EstadoVacante.Abierta) throw new ExcepcionConflicto("La vacante ya está cubierta o cancelada.");
            }

            var profesional = await db.Profesionales.FirstOrDefaultAsync(p => p.Id == profesionalId, token)
                ?? throw new ExcepcionNoEncontrado("Profesional no encontrado.");
            var servicio = await db.Servicios.FirstAsync(s => s.Id == turno.ServicioId, token);

            // Condiciones de estado (409): ya asignado al turno y plazas libres
            var activasTurno = db.Asignaciones.Where(a => a.TurnoId == turno.Id && a.Estado != EstadoAsignacion.Cancelada);
            if (await activasTurno.AnyAsync(a => a.ProfesionalId == profesionalId, token))
                throw new ExcepcionConflicto("El profesional ya está asignado a este turno.");
            if (await activasTurno.CountAsync(a => a.NecesidadId == necesidadId, token) >= necesidad.NumeroPlazas)
                throw new ExcepcionConflicto("No quedan plazas libres en esta necesidad.");

            // Validaciones estructurales (422)
            var motivos = MotivosEstructurales(profesional, servicio, necesidad);
            if (motivos.Count > 0) throw new ExcepcionDominio("No se puede asignar: " + string.Join(" ", motivos));

            var asignacion = new Asignacion(org, necesidadId, turno, profesionalId, uid, reloj.GetUtcNow());
            db.Asignaciones.Add(asignacion);
            vacante?.Cubrir(asignacion.Id, reloj.GetUtcNow());
            if (vacante is not null)
            {
                var tipo = await db.TiposTurno.Where(t => t.Id == turno.TipoTurnoId).Select(t => t.Nombre).FirstAsync(token);
                await CerrarOfertasAsync(vacante, asignacion, profesional, $"{tipo} del {turno.Fecha:dd/MM/yyyy} ({servicio.Nombre})", uid, token);
            }
            await db.SaveChangesAsync(token);

            return new AsignacionDto(asignacion.Id, profesionalId, profesional.NombreCompleto, asignacion.Estado);
        }, ct);
    }

    /// <summary>Profesional activo, autorizado en el servicio y de una categoría compatible con la necesidad.</summary>
    private static List<string> MotivosEstructurales(Profesional profesional, Domain.Estructura.Servicio servicio, NecesidadCobertura necesidad)
    {
        var motivos = new List<string>();
        if (!profesional.Activo) motivos.Add("El profesional está inactivo.");
        if (profesional.ServiciosAutorizados.All(s => s.ServicioId != servicio.Id))
            motivos.Add("El profesional no está autorizado en este servicio.");
        if (necesidad.CategoriaProfesionalId is { } cat && cat != profesional.CategoriaId)
            motivos.Add("La categoría del profesional no es la que exige esta necesidad.");
        return motivos;
    }

    /// <summary>
    /// Al cubrir una vacante: la oferta aceptada del profesional asignado pasa a aprobada, el resto de ofertas abiertas se cierran
    /// y cada afectado recibe su aviso. Todo en la misma transacción que la asignación.
    /// </summary>
    private async Task CerrarOfertasAsync(Vacante vacante, Asignacion asignacion, Profesional profesional, string turno, Guid uid, CancellationToken ct)
    {
        var org = vacante.OrganizacionId!.Value;
        var ahora = reloj.GetUtcNow();
        var abiertas = await db.Ofertas.Where(o => o.VacanteId == vacante.Id && (o.Estado == EstadoOferta.Pendiente || o.Estado == EstadoOferta.Aceptada)).ToListAsync(ct);
        foreach (var o in abiertas)
        {
            if (o.ProfesionalId == profesional.Id && o.Estado == EstadoOferta.Aceptada) o.Aprobar(uid, asignacion.Id, ahora);
            else
            {
                o.Cerrar(ahora, "La vacante se ha cubierto con otra persona.");
                await notificaciones.CrearParaProfesionalAsync(org, o.ProfesionalId, TipoNotificacion.OfertaRetirada, "Oferta cerrada",
                    $"La vacante del turno {turno} ya está cubierta.", o.Id, ct);
            }
        }
        await notificaciones.CrearParaProfesionalAsync(org, profesional.Id, TipoNotificacion.SustitucionAprobada, "Turno asignado",
            $"Se le ha asignado el turno {turno}.", asignacion.Id, ct);
    }

    /// <summary>
    /// Aplica un cambio de turno ya acordado entre dos compañeros, de una sola vez: el compañero ocupa el turno del solicitante y,
    /// si hay <paramref name="destinoId"/>, el solicitante ocupa el del compañero.
    /// </summary>
    public async Task IntercambiarAsync(Guid origenId, Guid? destinoId, Guid companeroId, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId;
        await db.EnTransaccionAsync(async token =>
        {
            var origen = await db.Asignaciones.FirstOrDefaultAsync(a => a.Id == origenId, token) ?? throw new ExcepcionNoEncontrado("Asignación no encontrada.");
            var destino = destinoId is { } d
                ? await db.Asignaciones.FirstOrDefaultAsync(a => a.Id == d, token) ?? throw new ExcepcionNoEncontrado("Asignación no encontrada.")
                : null;
            if (!origen.EstaActiva || destino is { EstaActiva: false })
                throw new ExcepcionConflicto("Alguno de los turnos ya no está asignado a quien lo tenía.");
            if (destino is not null && destino.ProfesionalId != companeroId) throw new ExcepcionConflicto("El turno de destino ya no es del compañero.");

            var recursos = new List<string> { $"necesidad:{origen.NecesidadId}", $"profesional:{origen.ProfesionalId}", $"profesional:{companeroId}" };
            if (destino is not null) recursos.Add($"necesidad:{destino.NecesidadId}");
            foreach (var r in recursos.Distinct().Order(StringComparer.Ordinal)) await db.BloquearAsync(r, token);

            var solicitanteId = origen.ProfesionalId;
            var ahora = reloj.GetUtcNow();
            var nuevas = new List<Asignacion>();
            Guid? idDestino = destino?.Id;

            async Task ColocarAsync(Asignacion salida, Guid entraProfesionalId)
            {
                var necesidad = await db.Necesidades.FirstAsync(n => n.Id == salida.NecesidadId, token);
                var turno = await db.Turnos.FirstAsync(t => t.Id == salida.TurnoId, token);
                if (await db.Asignaciones.AnyAsync(a => a.TurnoId == turno.Id && a.ProfesionalId == entraProfesionalId && a.Estado != EstadoAsignacion.Cancelada
                                                       && a.Id != origen.Id && a.Id != idDestino, token))
                    throw new ExcepcionConflicto("La persona ya está asignada a ese turno.");
                nuevas.Add(new Asignacion(org, necesidad.Id, turno, entraProfesionalId, uid, ahora));
            }

            await ColocarAsync(origen, companeroId);
            if (destino is not null) await ColocarAsync(destino, solicitanteId);

            origen.Cancelar(ahora, "Cambio de turno");
            destino?.Cancelar(ahora, "Cambio de turno");
            foreach (var n in nuevas) db.Asignaciones.Add(n);
            await db.SaveChangesAsync(token);
            return true;
        }, ct);
    }

    public async Task QuitarAsync(Guid asignacionId, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        await db.EnTransaccionAsync(async token =>
        {
            var visibles = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
            var asignacion = await db.Asignaciones.FirstOrDefaultAsync(a => a.Id == asignacionId, token)
                ?? throw new ExcepcionNoEncontrado("Asignación no encontrada.");
            await db.BloquearAsync($"necesidad:{asignacion.NecesidadId}", token);

            _ = await db.Turnos.FirstOrDefaultAsync(t => t.Id == asignacion.TurnoId && visibles.Contains(t.ServicioId), token)
                ?? throw new ExcepcionNoEncontrado("Asignación no encontrada.");

            asignacion.Cancelar(reloj.GetUtcNow());
            await db.SaveChangesAsync(token);
            return true;
        }, ct);
    }

    /// <summary>Profesionales activos con los motivos estructurales por los que no podrían ocupar esta necesidad.</summary>
    public async Task<IReadOnlyList<CandidatoDto>> CandidatosAsync(Guid necesidadId, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var visibles = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
        var necesidad = await db.Necesidades.FirstOrDefaultAsync(n => n.Id == necesidadId, ct)
            ?? throw new ExcepcionNoEncontrado("Necesidad de cobertura no encontrada.");
        var turno = await db.Turnos.FirstOrDefaultAsync(t => t.Id == necesidad.TurnoId && visibles.Contains(t.ServicioId), ct)
            ?? throw new ExcepcionNoEncontrado("Necesidad de cobertura no encontrada.");
        var servicio = await db.Servicios.FirstAsync(s => s.Id == turno.ServicioId, ct);

        var profesionales = await db.Profesionales.Where(p => p.Activo).OrderBy(p => p.Apellidos).ThenBy(p => p.Nombre).Take(500).ToListAsync(ct);
        var ids = profesionales.Select(p => p.Id).ToList();
        var yaEnTurno = (await db.Asignaciones.Where(a => a.TurnoId == turno.Id && a.Estado != EstadoAsignacion.Cancelada)
            .Select(a => a.ProfesionalId).ToListAsync(ct)).ToHashSet();
        // Informativo: quien ya tiene otro turno que coincide en el tiempo no está «libre» (no impide asignarlo).
        var ocupados = (await db.Asignaciones.Where(a => ids.Contains(a.ProfesionalId) && a.Estado != EstadoAsignacion.Cancelada
                && a.TurnoId != turno.Id && a.InicioUtc < turno.FinUtc && a.FinUtc > turno.InicioUtc)
            .Select(a => a.ProfesionalId).Distinct().ToListAsync(ct)).ToHashSet();

        return profesionales.Select(p =>
        {
            var motivos = MotivosEstructurales(p, servicio, necesidad);
            if (yaEnTurno.Contains(p.Id)) motivos.Insert(0, "Ya está asignado a este turno.");
            return new CandidatoDto(p.Id, p.NombreCompleto, motivos.Count == 0, !ocupados.Contains(p.Id), motivos);
        }).OrderByDescending(c => c.Elegible).ThenByDescending(c => c.Libre).ThenBy(c => c.NombreCompleto).ToList();
    }
}
