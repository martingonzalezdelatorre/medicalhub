using MedicalHub.Application.Comun;
using MedicalHub.Domain.Comun;
using MedicalHub.Domain.Planificacion;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Planificacion;

public sealed class TurnosServicio(IAppDbContext db, IContextoActual contexto)
{
    public async Task<Guid> CrearAsync(SolicitudTurno s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var servicio = await AlcancePlanificacion.Servicios(db, contexto).FirstOrDefaultAsync(x => x.Id == s.ServicioId, ct)
            ?? throw new ExcepcionNoEncontrado("Servicio no encontrado.");

        var tipo = await db.TiposTurno.FirstOrDefaultAsync(t => t.Id == s.TipoTurnoId && t.ServicioId == servicio.Id && t.Activo, ct)
            ?? throw new ExcepcionValidacion(new Dictionary<string, string[]> { [nameof(s.TipoTurnoId)] = ["El tipo de turno no existe, está inactivo o no pertenece al servicio."] });

        var v = new Validador();
        v.Cuando(s.PuestoId is { } p && !await db.Puestos.AnyAsync(x => x.Id == p && x.ServicioId == servicio.Id && x.Activo, ct),
            nameof(s.PuestoId), "El quirófano o consulta no existe, está inactivo o no pertenece al servicio.");
        if (s.EspecialidadId is { } e)
            await db.Especialidades.ExigirExistentesAsync([e], nameof(s.EspecialidadId), v, ct);
        v.LanzarSiHayErrores();

        var turno = NuevoTurno(org, servicio.Id, tipo, s.Fecha, await ZonaDelServicioAsync(servicio.Id, ct), s.PuestoId, s.EspecialidadId);

        // Sin sala, un turno (servicio + tipo + día + especialidad) solo puede existir una vez.
        if (await db.Turnos.AnyAsync(t => t.ServicioId == servicio.Id && t.TipoTurnoId == tipo.Id && t.Fecha == s.Fecha
                && t.PuestoId == s.PuestoId && (s.PuestoId != null || t.EspecialidadId == s.EspecialidadId), ct))
            throw new ExcepcionConflicto($"Ya existe el turno «{tipo.Nombre}» del {s.Fecha:dd/MM/yyyy} en este servicio.");
        // Una sala no puede estar ocupada por dos turnos a la vez.
        if (s.PuestoId != null && await db.Turnos.AnyAsync(t => t.PuestoId == s.PuestoId && t.InicioUtc < turno.FinUtc && turno.InicioUtc < t.FinUtc, ct))
            throw new ExcepcionConflicto("El quirófano o consulta ya está ocupado en ese horario.");

        var lineas = s.Necesidades is { Count: > 0 } ? s.Necesidades
            : (await db.RequisitosCobertura.Where(r => r.TipoTurnoId == tipo.Id).ToListAsync(ct))
                .Select(r => new LineaNecesidad(r.NumeroProfesionales, r.CategoriaProfesionalId)).ToList();
        await ValidarLineasAsync(lineas, ct);

        db.Turnos.Add(turno);
        foreach (var l in lineas) db.Necesidades.Add(new NecesidadCobertura(org, turno.Id, l.NumeroPlazas, l.CategoriaProfesionalId));
        await db.SaveChangesAsync(ct);
        return turno.Id;
    }

    /// <summary>Elimina un turno (con sus necesidades y asignaciones).</summary>
    public async Task EliminarAsync(Guid turnoId, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var turno = await TurnoVisibleAsync(turnoId, ct);

        db.Asignaciones.RemoveRange(await db.Asignaciones.Where(a => a.TurnoId == turnoId).ToListAsync(ct));
        db.Necesidades.RemoveRange(await db.Necesidades.Where(n => n.TurnoId == turnoId).ToListAsync(ct));
        db.Turnos.Remove(turno);
        await db.SaveChangesAsync(ct);
    }

    /// <summary>Sustituye las necesidades del turno. No se puede reducir una necesidad por debajo de sus asignaciones ni quitarla si tiene profesionales.</summary>
    public async Task ActualizarNecesidadesAsync(Guid turnoId, SolicitudNecesidades s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        var turno = await TurnoVisibleAsync(turnoId, ct);
        await ValidarLineasAsync(s.Necesidades ?? [], ct);

        var existentes = await db.Necesidades.Where(n => n.TurnoId == turnoId).ToListAsync(ct);
        var activas = await db.Asignaciones.Where(a => a.TurnoId == turnoId && a.Estado != EstadoAsignacion.Cancelada)
            .GroupBy(a => a.NecesidadId).Select(g => new { g.Key, N = g.Count() }).ToDictionaryAsync(x => x.Key, x => x.N, ct);

        foreach (var n in existentes)
        {
            var linea = s.Necesidades!.FirstOrDefault(l => l.CategoriaProfesionalId == n.CategoriaProfesionalId);
            var ocupadas = activas.GetValueOrDefault(n.Id);
            if (linea is null)
            {
                if (ocupadas > 0) throw new ExcepcionConflicto("No se puede quitar una necesidad que ya tiene profesionales asignados.");
                db.Necesidades.Remove(n);
            }
            else
            {
                if (linea.NumeroPlazas < ocupadas) throw new ExcepcionConflicto($"Hay {ocupadas} profesionales asignados: no se pueden reducir las plazas por debajo.");
                n.CambiarPlazas(linea.NumeroPlazas);
            }
        }
        foreach (var l in s.Necesidades!.Where(l => existentes.All(n => n.CategoriaProfesionalId != l.CategoriaProfesionalId)))
            db.Necesidades.Add(new NecesidadCobertura(org, turno.Id, l.NumeroPlazas, l.CategoriaProfesionalId));
        await db.SaveChangesAsync(ct);
    }

    // ── Compartidos ──

    public static Turno NuevoTurno(Guid org, Guid servicioId, Domain.Estructura.TipoTurno tipo, DateOnly fecha, string zona,
        Guid? puestoId = null, Guid? especialidadId = null)
    {
        var (inicio, fin) = CalculadoraHorario.Resolver(zona, fecha, tipo.HoraInicio, tipo.HoraFin);
        return new Turno(org, servicioId, tipo.Id, fecha, inicio, fin, puestoId, especialidadId);
    }

    public async Task<string> ZonaDelServicioAsync(Guid servicioId, CancellationToken ct)
    {
        var centroId = await db.Servicios.Where(s => s.Id == servicioId).Select(s => s.CentroId).FirstAsync(ct);
        return await db.Centros.Where(c => c.Id == centroId).Select(c => c.ZonaHoraria).FirstAsync(ct);
    }

    /// <summary>Turno de un servicio dentro del alcance del usuario (404 si no existe o no es visible).</summary>
    private async Task<Turno> TurnoVisibleAsync(Guid turnoId, CancellationToken ct)
    {
        var visibles = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
        return await db.Turnos.FirstOrDefaultAsync(t => t.Id == turnoId && visibles.Contains(t.ServicioId), ct)
            ?? throw new ExcepcionNoEncontrado("Turno no encontrado.");
    }

    private async Task ValidarLineasAsync(IReadOnlyList<LineaNecesidad> lineas, CancellationToken ct)
    {
        var v = new Validador();
        v.Cuando(lineas.GroupBy(l => l.CategoriaProfesionalId).Any(g => g.Count() > 1), "Necesidades", "Hay necesidades duplicadas para la misma categoría.");
        v.Cuando(lineas.Any(l => l.NumeroPlazas is < 1 or > 50), "Necesidades", "El número de plazas debe estar entre 1 y 50.");
        await db.CategoriasProfesionales.ExigirExistentesAsync(lineas.Where(l => l.CategoriaProfesionalId != null).Select(l => l.CategoriaProfesionalId!.Value), "Necesidades", v, ct);
        v.LanzarSiHayErrores();
    }
}
