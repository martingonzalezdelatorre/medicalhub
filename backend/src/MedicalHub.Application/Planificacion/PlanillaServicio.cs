using MedicalHub.Application.Comun;
using MedicalHub.Domain.Comun;
using MedicalHub.Domain.Estructura;
using MedicalHub.Domain.Planificacion;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Planificacion;

/// <summary>Planilla: quirófanos y consultas de cada servicio, su semana tipo y la generación de turnos a partir de ella.</summary>
public sealed class PlanillaServicio(IAppDbContext db, IContextoActual contexto)
{
    public const int MaxSemanas = 8;
    public const int MaxLineas = 300;

    // ── Quirófanos y consultas ──

    public async Task<IReadOnlyList<PuestoDto>> ListarPuestosAsync(Guid servicioId, bool incluirInactivos, CancellationToken ct)
    {
        await ServicioVisibleAsync(servicioId, ct);
        var q = db.Puestos.Where(p => p.ServicioId == servicioId);
        if (!incluirInactivos) q = q.Where(p => p.Activo);
        return (await q.OrderBy(p => p.Nombre).ToListAsync(ct)).Select(ADto).ToList();
    }

    public async Task<PuestoDto> CrearPuestoAsync(Guid servicioId, SolicitudPuesto s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        new Validador().Requerido(nameof(s.Nombre), s.Nombre, 100).LanzarSiHayErrores();
        await ServicioVisibleAsync(servicioId, ct);
        await ComprobarDuplicadoAsync(servicioId, s.Nombre, null, ct);
        var puesto = new Puesto(org, servicioId, s.Nombre, s.Tipo);
        db.Puestos.Add(puesto);
        await db.SaveChangesAsync(ct);
        return ADto(puesto);
    }

    public async Task<PuestoDto> ActualizarPuestoAsync(Guid servicioId, Guid puestoId, SolicitudPuesto s, CancellationToken ct)
    {
        new Validador().Requerido(nameof(s.Nombre), s.Nombre, 100).LanzarSiHayErrores();
        var puesto = await PuestoAsync(servicioId, puestoId, ct);
        await ComprobarDuplicadoAsync(servicioId, s.Nombre, puestoId, ct);
        puesto.Actualizar(s.Nombre, s.Tipo);
        await db.SaveChangesAsync(ct);
        return ADto(puesto);
    }

    public async Task CambiarEstadoPuestoAsync(Guid servicioId, Guid puestoId, bool activo, CancellationToken ct)
    {
        var puesto = await PuestoAsync(servicioId, puestoId, ct);
        if (activo) puesto.Activar(); else puesto.Desactivar();
        await db.SaveChangesAsync(ct);
    }

    // ── Semana tipo ──

    public async Task<IReadOnlyList<LineaPlanillaDto>> SemanaTipoAsync(Guid servicioId, CancellationToken ct)
    {
        await ServicioVisibleAsync(servicioId, ct);
        return await db.LineasPlanilla.Where(l => l.ServicioId == servicioId)
            .OrderBy(l => l.DiaSemana)
            .Select(l => new LineaPlanillaDto(l.DiaSemana, l.TipoTurnoId, l.EspecialidadId, l.PuestoId))
            .ToListAsync(ct);
    }

    /// <summary>Sustituye la semana tipo completa del servicio. No modifica los turnos ya generados.</summary>
    public async Task<IReadOnlyList<LineaPlanillaDto>> GuardarSemanaTipoAsync(Guid servicioId, SolicitudPlanillaSemanal s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        await ServicioVisibleAsync(servicioId, ct);
        var lineas = s.Lineas ?? [];

        var tipos = await db.TiposTurno.Where(t => t.ServicioId == servicioId && t.Activo).Select(t => t.Id).ToListAsync(ct);
        var puestos = await db.Puestos.Where(p => p.ServicioId == servicioId && p.Activo).Select(p => p.Id).ToListAsync(ct);
        var v = new Validador();
        var campo = nameof(s.Lineas);
        v.Cuando(lineas.Count > MaxLineas, campo, $"La semana tipo admite {MaxLineas} casillas como máximo.");
        v.Cuando(lineas.Any(l => l.DiaSemana is < 1 or > 7), campo, "El día de la semana debe estar entre 1 (lunes) y 7 (domingo).");
        v.Cuando(lineas.Any(l => !tipos.Contains(l.TipoTurnoId)), campo, "Todos los tipos de turno deben pertenecer al servicio y estar activos.");
        v.Cuando(lineas.Any(l => l.PuestoId is { } p && !puestos.Contains(p)), campo, "Todos los quirófanos o consultas deben pertenecer al servicio y estar activos.");
        v.Cuando(lineas.Where(l => l.PuestoId != null).GroupBy(l => (l.DiaSemana, l.TipoTurnoId, l.PuestoId)).Any(g => g.Count() > 1),
            campo, "Un quirófano o consulta no puede repetirse en el mismo día y turno.");
        v.Cuando(lineas.Where(l => l.PuestoId == null).GroupBy(l => (l.DiaSemana, l.TipoTurnoId, l.EspecialidadId)).Any(g => g.Count() > 1),
            campo, "Hay casillas repetidas: distíngalas por especialidad o por quirófano.");
        await db.Especialidades.ExigirExistentesAsync(lineas.Where(l => l.EspecialidadId != null).Select(l => l.EspecialidadId!.Value), campo, v, ct);
        v.LanzarSiHayErrores();

        db.LineasPlanilla.RemoveRange(await db.LineasPlanilla.Where(l => l.ServicioId == servicioId).ToListAsync(ct));
        foreach (var l in lineas)
            db.LineasPlanilla.Add(new LineaPlanilla(org, servicioId, l.DiaSemana, l.TipoTurnoId, l.EspecialidadId, l.PuestoId));
        await db.SaveChangesAsync(ct);
        return await SemanaTipoAsync(servicioId, ct);
    }

    /// <summary>
    /// Crea los turnos de una o varias semanas según la semana tipo, con los requisitos de cobertura de cada tipo de turno.
    /// Lo que ya existe (o choca con una sala ocupada) se omite, así que repetir la operación no duplica nada.
    /// </summary>
    public async Task<ResultadoGeneracionDto> GenerarAsync(Guid servicioId, SolicitudGenerarPlanilla s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        new Validador().Cuando(s.Semanas is < 1 or > MaxSemanas, nameof(s.Semanas), $"Indique entre 1 y {MaxSemanas} semanas.").LanzarSiHayErrores();
        var servicio = await ServicioVisibleAsync(servicioId, ct);

        var lineas = await db.LineasPlanilla.Where(l => l.ServicioId == servicioId).ToListAsync(ct);
        if (lineas.Count == 0) throw new ExcepcionConflicto("El servicio todavía no tiene semana tipo.");

        var lunes = s.Desde.AddDays(1 - LineaPlanilla.DiaDe(s.Desde));
        var fin = lunes.AddDays(7 * s.Semanas - 1);
        var zona = await db.Centros.Where(c => c.Id == servicio.CentroId).Select(c => c.ZonaHoraria).FirstAsync(ct);
        var tipos = await db.TiposTurno.Where(t => t.ServicioId == servicioId && t.Activo).ToDictionaryAsync(t => t.Id, ct);
        var puestosActivos = await db.Puestos.Where(p => p.ServicioId == servicioId && p.Activo).Select(p => p.Id).ToListAsync(ct);
        var requisitos = await db.RequisitosCobertura.Where(r => r.ServicioId == servicioId).ToListAsync(ct);
        // Se incluye un día de margen por cada lado: los turnos que cruzan la medianoche también ocupan sala.
        var existentes = await db.Turnos.Where(t => t.ServicioId == servicioId && t.Fecha >= lunes.AddDays(-1) && t.Fecha <= fin.AddDays(1)).ToListAsync(ct);

        int creados = 0, omitidos = 0;
        for (var fecha = lunes; fecha <= fin; fecha = fecha.AddDays(1))
        {
            foreach (var l in lineas.Where(l => l.DiaSemana == LineaPlanilla.DiaDe(fecha)))
            {
                if (!tipos.TryGetValue(l.TipoTurnoId, out var tipo) || (l.PuestoId is { } p && !puestosActivos.Contains(p))) { omitidos++; continue; }
                var turno = TurnosServicio.NuevoTurno(org, servicioId, tipo, fecha, zona, l.PuestoId, l.EspecialidadId);
                var ocupado = existentes.Any(t => l.PuestoId != null
                    ? t.PuestoId == l.PuestoId && CalculadoraHorario.Solapan(t.InicioUtc, t.FinUtc, turno.InicioUtc, turno.FinUtc)
                    : t.PuestoId == null && t.Fecha == fecha && t.TipoTurnoId == tipo.Id && t.EspecialidadId == l.EspecialidadId);
                if (ocupado) { omitidos++; continue; }

                existentes.Add(turno);
                db.Turnos.Add(turno);
                foreach (var r in requisitos.Where(r => r.TipoTurnoId == tipo.Id))
                    db.Necesidades.Add(new NecesidadCobertura(org, turno.Id, r.NumeroProfesionales, r.CategoriaProfesionalId));
                creados++;
            }
        }
        await db.SaveChangesAsync(ct);
        return new ResultadoGeneracionDto(creados, omitidos);
    }

    // ── Internos ──

    private async Task<Servicio> ServicioVisibleAsync(Guid id, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        return await AlcancePlanificacion.Servicios(db, contexto).FirstOrDefaultAsync(s => s.Id == id, ct)
            ?? throw new ExcepcionNoEncontrado("Servicio no encontrado.");
    }

    private async Task<Puesto> PuestoAsync(Guid servicioId, Guid puestoId, CancellationToken ct)
    {
        await ServicioVisibleAsync(servicioId, ct);
        return await db.Puestos.FirstOrDefaultAsync(p => p.Id == puestoId && p.ServicioId == servicioId, ct)
            ?? throw new ExcepcionNoEncontrado("Quirófano o consulta no encontrado.");
    }

    private async Task ComprobarDuplicadoAsync(Guid servicioId, string nombre, Guid? excepto, CancellationToken ct)
    {
        var n = nombre.Trim();
        if (await db.Puestos.AnyAsync(p => p.ServicioId == servicioId && p.Nombre == n && p.Id != excepto, ct))
            throw new ExcepcionConflicto("Ya existe un quirófano o consulta con ese nombre en el servicio.");
    }

    private static PuestoDto ADto(Puesto p) => new(p.Id, p.ServicioId, p.Nombre, p.Tipo, p.Activo);
}
