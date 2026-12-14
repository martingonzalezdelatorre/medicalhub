using System.Globalization;
using System.Text;
using MedicalHub.Application.Comun;
using MedicalHub.Application.Planificacion;
using MedicalHub.Domain.Catalogos;
using MedicalHub.Domain.Estructura;
using MedicalHub.Domain.Horas;
using MedicalHub.Domain.Planificacion;
using MedicalHub.Domain.Profesionales;
using MedicalHub.Domain.Seguridad;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Horas;

/// <summary>Informes calculados en el servidor con el alcance del usuario. Las exportaciones CSV quedan registradas como eventos de seguridad.</summary>
public sealed class InformesServicio(IAppDbContext db, IContextoActual contexto, TimeProvider reloj, HorasServicio horas)
{
    private static readonly CultureInfo Es = CultureInfo.GetCultureInfo("es-ES");

    // ───────────── Horas por profesional ─────────────

    public async Task<InformeHorasDto> HorasAsync(FiltroHoras f, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        HorasServicio.ValidarRango(f.Desde, f.Hasta);
        var lineas = await horas.LineasAsync(f, null, ct);
        var extras = await ExtrasAprobadosAsync(f, ct);

        // Un profesional aparece si tiene turnos asignados o turnos extra aprobados en el periodo.
        var nombres = lineas.GroupBy(l => l.ProfesionalId).ToDictionary(g => g.Key, g => g.First().Profesional);
        var sinNombre = extras.Select(x => x.ProfesionalId).Distinct().Where(id => !nombres.ContainsKey(id)).ToList();
        if (sinNombre.Count > 0)
            foreach (var p in await db.Profesionales.Where(p => sinNombre.Contains(p.Id)).Select(p => new { p.Id, Nombre = p.Nombre + " " + p.Apellidos }).ToListAsync(ct))
                nombres[p.Id] = p.Nombre;

        var lineasPor = lineas.ToLookup(l => l.ProfesionalId);
        var extrasPor = extras.ToLookup(x => x.ProfesionalId, x => x.Minutos);
        var filas = nombres.Select(n => Fila(n.Key, n.Value, lineasPor[n.Key], extrasPor[n.Key])).OrderBy(x => x.Profesional).ToList();
        return new InformeHorasDto(f.Desde, f.Hasta, filas, Fila(Guid.Empty, "Total", lineas, extras.Select(x => x.Minutos)));
    }

    /// <summary>Guardia si el tipo de turno lo marca o su naturaleza es de guardia; extraordinaria si su naturaleza lo es; el resto, ordinaria.</summary>
    public static ClaseHoras Clasificar(LineaHorasDto l) => l.EsGuardia || l.Naturaleza is NaturalezaTurno.GuardiaPresencia or NaturalezaTurno.GuardiaLocalizada
        ? ClaseHoras.Guardia
        : l.Naturaleza == NaturalezaTurno.Extraordinario ? ClaseHoras.Extraordinaria : ClaseHoras.Ordinaria;

    /// <summary>Turnos extra aprobados del periodo (por día local de inicio) dentro del alcance del usuario y de los filtros.</summary>
    private async Task<List<(Guid ProfesionalId, Guid ServicioId, int Minutos)>> ExtrasAprobadosAsync(FiltroHoras f, CancellationToken ct)
    {
        var servicios = AlcancePlanificacion.Servicios(db, contexto);
        if (f.ServicioId is { } sid) servicios = servicios.Where(s => s.Id == sid);
        if (f.CentroId is { } cid) servicios = servicios.Where(s => s.CentroId == cid);
        var ids = servicios.Select(s => s.Id);
        var q = db.TurnosExtra.AsNoTracking().Where(t => t.Estado == EstadoTurnoExtra.Aprobado && t.Fecha >= f.Desde && t.Fecha <= f.Hasta && ids.Contains(t.ServicioId));
        if (f.ProfesionalId is { } pid) q = q.Where(t => t.ProfesionalId == pid);
        return (await q.ToListAsync(ct)).Select(t => (t.ProfesionalId, t.ServicioId, t.Minutos)).ToList();
    }

    private static FilaInformeHorasDto Fila(Guid id, string nombre, IEnumerable<LineaHorasDto> lineas, IEnumerable<int> minutosExtra)
    {
        var l = lineas.ToList();
        var extra = minutosExtra.ToList();
        var registradas = l.Where(x => x.RegistroId is not null).ToList();
        int Plan(ClaseHoras c) => l.Where(x => Clasificar(x) == c).Sum(x => x.PlanificadasMin);
        int Efectivas(ClaseHoras c) => registradas.Where(x => Clasificar(x) == c).Sum(x => x.EfectivasMin ?? 0);
        return new FilaInformeHorasDto(id, nombre, l.Count, l.Count(x => x.EsGuardia), l.Sum(x => x.PlanificadasMin), l.Sum(x => x.NocturnasPlanMin),
            registradas.Count, registradas.Sum(x => x.RealesMin ?? 0), registradas.Sum(x => x.NocturnasRealMin ?? 0), registradas.Sum(x => x.AjustesMin),
            registradas.Sum(x => x.EfectivasMin ?? 0),
            Plan(ClaseHoras.Ordinaria), Plan(ClaseHoras.Guardia), Plan(ClaseHoras.Extraordinaria), extra.Count, extra.Sum(),
            Efectivas(ClaseHoras.Ordinaria), Efectivas(ClaseHoras.Guardia), Efectivas(ClaseHoras.Extraordinaria) + extra.Sum());
    }

    public async Task<ArchivoExportado> HorasCsvAsync(FiltroHoras f, CancellationToken ct)
    {
        var informe = await HorasAsync(f, ct);
        var sb = new StringBuilder();
        sb.AppendLine(string.Join(';', "Profesional", "Turnos", "Guardias", "Horas planificadas", "Nocturnas planificadas", "Turnos con registro", "Horas registradas",
            "Nocturnas registradas", "Ajustes (h)", "Horas efectivas", "Ordinarias planificadas", "Guardias planificadas", "Extraordinarias planificadas",
            "Turnos extra aprobados", "Horas turnos extra", "Ordinarias efectivas", "Guardias efectivas", "Extraordinarias efectivas (incl. turnos extra)"));
        foreach (var x in informe.Filas.Append(informe.Total))
            sb.AppendLine(string.Join(';', new[]
            {
                x.Profesional, x.Turnos.ToString(Es), x.Guardias.ToString(Es), H(x.PlanificadasMin), H(x.NocturnasPlanMin), x.TurnosRegistrados.ToString(Es),
                H(x.RealesMin), H(x.NocturnasRealMin), H(x.AjustesMin), H(x.EfectivasMin), H(x.OrdinariasPlanMin), H(x.GuardiasPlanMin), H(x.ExtraordinariasPlanMin),
                x.TurnosExtra.ToString(Es), H(x.TurnosExtraMin), H(x.OrdinariasEfectivasMin), H(x.GuardiasEfectivasMin), H(x.ExtraordinariasEfectivasMin)
            }.Select(CeldaCsv)));
        return await ExportarAsync($"informe-horas-{f.Desde:yyyyMMdd}-{f.Hasta:yyyyMMdd}.csv", sb, "horas", f.Desde, f.Hasta, ct);
    }

    // ───────────── Costes por servicio ─────────────

    public async Task<InformeCostesDto> CostesAsync(DateOnly desde, DateOnly hasta, Guid? servicioId, Guid? centroId, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        HorasServicio.ValidarRango(desde, hasta);
        var servicios = AlcancePlanificacion.Servicios(db, contexto);
        if (servicioId is { } sid) servicios = servicios.Where(s => s.Id == sid);
        if (centroId is { } cid) servicios = servicios.Where(s => s.CentroId == cid);
        var ids = servicios.Select(s => s.Id);

        var asignadas = await (from a in db.Asignaciones.AsNoTracking()
                               where a.Estado != EstadoAsignacion.Cancelada
                               join t in db.Turnos on a.TurnoId equals t.Id
                               where t.Fecha >= desde && t.Fecha <= hasta && ids.Contains(t.ServicioId)
                               select new { a.ProfesionalId, t.ServicioId, t.TipoTurnoId, a.InicioUtc, a.FinUtc }).ToListAsync(ct);
        var extras = await ExtrasAprobadosAsync(new FiltroHoras(desde, hasta, null, servicioId, centroId), ct);

        var profIds = asignadas.Select(a => a.ProfesionalId).Concat(extras.Select(x => x.ProfesionalId)).Distinct().ToList();
        var categorias = profIds.Count == 0 ? [] : await db.Profesionales.Where(p => profIds.Contains(p.Id)).ToDictionaryAsync(p => p.Id, p => p.CategoriaId, ct);
        var tarifasTurno = await db.TarifasTurno.AsNoTracking().ToDictionaryAsync(t => (t.TipoTurnoId, t.CategoriaProfesionalId), t => t.Importe, ct);
        var tarifasHora = await db.TarifasHora.AsNoTracking().ToDictionaryAsync(t => t.CategoriaProfesionalId, t => t.ImportePorHora, ct);

        // Cada turno y cada turno extra pertenece a un único servicio: el coste se imputa sin repartir
        var porServicio = new Dictionary<Guid, FilaCostes>();
        FilaCostes De(Guid servicio, Guid profesional)
        {
            if (!porServicio.TryGetValue(servicio, out var fila)) porServicio[servicio] = fila = new FilaCostes();
            fila.Profesionales.Add(profesional);
            return fila;
        }
        foreach (var a in asignadas)
        {
            var fila = De(a.ServicioId, a.ProfesionalId);
            fila.Minutos += CalculadoraHoras.MinutosTotales(a.InicioUtc, a.FinUtc);
            if (tarifasTurno.TryGetValue((a.TipoTurnoId, categorias[a.ProfesionalId]), out var importe)) fila.CosteTurnos += importe;
            else fila.SinTarifa++;
        }
        foreach (var (profesionalId, servicio, minutos) in extras)
        {
            var fila = De(servicio, profesionalId);
            fila.Minutos += minutos;
            if (tarifasHora.TryGetValue(categorias[profesionalId], out var porHora)) fila.CosteExtras += decimal.Round(porHora * minutos / 60m, 2);
            else fila.SinTarifa++;
        }

        var nombres = porServicio.Count == 0 ? [] : await (from s in db.Servicios join c in db.Centros on s.CentroId equals c.Id where porServicio.Keys.Contains(s.Id)
                                                           select new { s.Id, Servicio = s.Nombre, Centro = c.Nombre }).ToDictionaryAsync(x => x.Id, ct);
        var filas = porServicio.Select(f => new FilaInformeCostesDto(f.Key, nombres[f.Key].Servicio, nombres[f.Key].Centro, f.Value.Profesionales.Count,
                f.Value.Minutos, f.Value.CosteTurnos, f.Value.CosteExtras, f.Value.SinTarifa))
            .OrderBy(f => f.Centro).ThenBy(f => f.Servicio).ToList();
        // Un profesional que trabaja en varios servicios cuenta una sola vez en el total
        var total = new FilaInformeCostesDto(Guid.Empty, "Total", "", profIds.Count, filas.Sum(f => f.Minutos), filas.Sum(f => f.CosteTurnos),
            filas.Sum(f => f.CosteTurnosExtra), filas.Sum(f => f.SinTarifa));
        return new InformeCostesDto(desde, hasta, filas, total);
    }

    private sealed class FilaCostes
    {
        public readonly HashSet<Guid> Profesionales = [];
        public int Minutos;
        public decimal CosteTurnos;
        public decimal CosteExtras;
        public int SinTarifa;
    }

    public async Task<ArchivoExportado> CostesCsvAsync(DateOnly desde, DateOnly hasta, Guid? servicioId, Guid? centroId, CancellationToken ct)
    {
        var informe = await CostesAsync(desde, hasta, servicioId, centroId, ct);
        var sb = new StringBuilder();
        sb.AppendLine(string.Join(';', "Centro", "Servicio", "Profesionales", "Horas", "Coste turnos", "Coste turnos extra", "Coste total", "Coste por hora", "Sin tarifa"));
        foreach (var x in informe.Filas.Append(informe.Total))
            sb.AppendLine(string.Join(';', new[]
            {
                x.Centro, x.Servicio, x.Profesionales.ToString(Es), H(x.Minutos), Euros(x.CosteTurnos), Euros(x.CosteTurnosExtra), Euros(x.CosteTotal),
                x.CostePorHora is { } h ? Euros(h) : "", x.SinTarifa.ToString(Es)
            }.Select(CeldaCsv)));
        return await ExportarAsync($"informe-costes-{desde:yyyyMMdd}-{hasta:yyyyMMdd}.csv", sb, "costes", desde, hasta, ct);
    }

    private static string Euros(decimal importe) => importe.ToString("0.00", Es);

    // ───────────── Retribuciones por profesional ─────────────

    /// <summary>
    /// Profesionales agrupados primero por régimen (autónomos, contratados y, al final, sin clasificar) y dentro de cada uno por grupo profesional
    /// (médicos, enfermeras, celadores y otros). Entran los profesionales activos y los que tuvieron actividad en el periodo.
    /// </summary>
    public async Task<InformeRetribucionesDto> RetribucionesAsync(DateOnly desde, DateOnly hasta, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        HorasServicio.ValidarRango(desde, hasta);
        var ids = AlcancePlanificacion.Servicios(db, contexto).Select(s => s.Id);
        var asignadas = await (from a in db.Asignaciones.AsNoTracking()
                               where a.Estado != EstadoAsignacion.Cancelada
                               join t in db.Turnos on a.TurnoId equals t.Id
                               where t.Fecha >= desde && t.Fecha <= hasta && ids.Contains(t.ServicioId)
                               select new { a.ProfesionalId, t.TipoTurnoId, a.InicioUtc, a.FinUtc }).ToListAsync(ct);
        var extras = await ExtrasAprobadosAsync(new FiltroHoras(desde, hasta), ct);

        var conActividad = asignadas.Select(a => a.ProfesionalId).Concat(extras.Select(x => x.ProfesionalId)).Distinct().ToList();
        var profesionales = await db.Profesionales.AsNoTracking().Where(p => p.Activo || conActividad.Contains(p.Id))
            .Select(p => new { p.Id, p.Nombre, p.Apellidos, p.CategoriaId, p.Regimen, p.SalarioBrutoMensual }).ToListAsync(ct);
        var categorias = await db.CategoriasProfesionales.AsNoTracking().ToDictionaryAsync(c => c.Id, c => (c.Nombre, c.Grupo), ct);
        var tarifasTurno = await db.TarifasTurno.AsNoTracking().ToDictionaryAsync(t => (t.TipoTurnoId, t.CategoriaProfesionalId), t => t.Importe, ct);
        var tarifasHora = await db.TarifasHora.AsNoTracking().ToDictionaryAsync(t => t.CategoriaProfesionalId, t => t.ImportePorHora, ct);
        var asignadasPor = asignadas.ToLookup(a => a.ProfesionalId);
        var extrasPor = extras.ToLookup(x => x.ProfesionalId, x => x.Minutos);

        var filas = profesionales.Select(p =>
        {
            var turnos = asignadasPor[p.Id].ToList();
            var minutos = turnos.Sum(a => CalculadoraHoras.MinutosTotales(a.InicioUtc, a.FinUtc)) + extrasPor[p.Id].Sum();
            var autonomo = p.Regimen == RegimenProfesional.Autonomo;
            var contratado = p.Regimen == RegimenProfesional.Contratado;
            var sinTarifa = 0;

            // Los contratados no cobran por turno: sus turnos no se valoran ni necesitan tarifa
            decimal? importeTurnos = null;
            if (autonomo)
            {
                importeTurnos = 0;
                foreach (var a in turnos)
                    if (tarifasTurno.TryGetValue((a.TipoTurnoId, p.CategoriaId), out var importe)) importeTurnos += importe;
                    else sinTarifa++;
            }
            decimal? importeExtras = null;
            if (autonomo || contratado)
            {
                importeExtras = 0;
                foreach (var m in extrasPor[p.Id])
                    if (tarifasHora.TryGetValue(p.CategoriaId, out var porHora)) importeExtras += decimal.Round(porHora * m / 60m, 2);
                    else sinTarifa++;
            }
            var (categoria, grupo) = categorias.GetValueOrDefault(p.CategoriaId, ("—", null));
            return (p.Apellidos, p.Nombre, p.Regimen, Grupo: grupo, Fila: new FilaRetribucionDto(p.Id, $"{p.Nombre} {p.Apellidos}".Trim(), categoria, turnos.Count,
                minutos, importeTurnos, importeExtras, contratado ? p.SalarioBrutoMensual : null, sinTarifa));
        }).ToList();

        static TotalesRetribucionDto Totales(IReadOnlyCollection<FilaRetribucionDto> f, bool contratados) => new(f.Count, f.Sum(x => x.Turnos), f.Sum(x => x.Minutos),
            f.Sum(x => x.ImporteTurnos ?? 0), f.Sum(x => x.ImporteTurnosExtra ?? 0), f.Sum(x => x.SalarioMensual ?? 0), f.Sum(x => x.SinTarifa),
            contratados ? f.Count(x => x.SalarioMensual is null) : 0);

        // Autónomos primero, después contratados y al final los que aún no están clasificados
        var bloques = new List<BloqueRetribucionDto>();
        foreach (var (regimen, nombre) in new (RegimenProfesional?, string)[]
                 { (RegimenProfesional.Autonomo, "Autónomos"), (RegimenProfesional.Contratado, "Contratados"), (null, "Sin clasificar") })
        {
            var delBloque = filas.Where(f => f.Regimen == regimen).ToList();
            if (delBloque.Count == 0) continue;
            var grupos = new List<GrupoRetribucionDto>();
            foreach (var (grupo, etiqueta) in new (GrupoProfesional?, string)[]
                     { (GrupoProfesional.Medico, "Médicos"), (GrupoProfesional.Enfermeria, "Enfermeras"), (GrupoProfesional.Celador, "Celadores"), (null, "Otros") })
            {
                var delGrupo = delBloque.Where(f => f.Grupo == grupo).OrderBy(f => f.Apellidos).ThenBy(f => f.Nombre).Select(f => f.Fila).ToList();
                if (delGrupo.Count > 0) grupos.Add(new GrupoRetribucionDto(grupo, etiqueta, delGrupo, Totales(delGrupo, regimen == RegimenProfesional.Contratado)));
            }
            var todas = delBloque.Select(f => f.Fila).ToList();
            bloques.Add(new BloqueRetribucionDto(regimen, nombre, grupos, Totales(todas, regimen == RegimenProfesional.Contratado)));
        }
        return new InformeRetribucionesDto(desde, hasta, bloques, Totales(filas.Select(f => f.Fila).ToList(), true) with { SinSalario = bloques
            .Where(b => b.Regimen == RegimenProfesional.Contratado).Sum(b => b.Totales.SinSalario) });
    }

    // ───────────── Cobertura por servicio ─────────────

    public async Task<InformeCoberturaDto> CoberturaAsync(DateOnly desde, DateOnly hasta, Guid? servicioId, Guid? centroId, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        HorasServicio.ValidarRango(desde, hasta);
        var servicios = AlcancePlanificacion.Servicios(db, contexto);
        if (servicioId is { } sid) servicios = servicios.Where(s => s.Id == sid);
        if (centroId is { } cid) servicios = servicios.Where(s => s.CentroId == cid);

        var baseTurnos = from t in db.Turnos
                         where t.Fecha >= desde && t.Fecha <= hasta
                         join s in servicios on t.ServicioId equals s.Id
                         select t;

        var plazas = await (from t in baseTurnos join n in db.Necesidades on t.Id equals n.TurnoId group n by t.ServicioId into g
                            select new { ServicioId = g.Key, Total = g.Sum(n => n.NumeroPlazas) }).ToDictionaryAsync(x => x.ServicioId, x => x.Total, ct);
        var cubiertas = await (from t in baseTurnos join a in db.Asignaciones on t.Id equals a.TurnoId where a.Estado != EstadoAsignacion.Cancelada
                               group a by t.ServicioId into g select new { ServicioId = g.Key, Total = g.Count() }).ToDictionaryAsync(x => x.ServicioId, x => x.Total, ct);
        var vacantes = await (from t in baseTurnos join v in db.Vacantes on t.Id equals v.TurnoId where v.Estado == EstadoVacante.Abierta
                              group v by t.ServicioId into g select new { ServicioId = g.Key, Total = g.Count() }).ToDictionaryAsync(x => x.ServicioId, x => x.Total, ct);

        var nombres = await (from s in servicios join c in db.Centros on s.CentroId equals c.Id orderby c.Nombre, s.Nombre select new { s.Id, Servicio = s.Nombre, Centro = c.Nombre })
            .ToListAsync(ct);
        var filas = nombres.Where(n => plazas.ContainsKey(n.Id)).Select(n => new FilaInformeCoberturaDto(n.Id, n.Servicio, n.Centro, plazas.GetValueOrDefault(n.Id),
            Math.Min(cubiertas.GetValueOrDefault(n.Id), plazas.GetValueOrDefault(n.Id)), vacantes.GetValueOrDefault(n.Id))).ToList();
        var total = new FilaInformeCoberturaDto(Guid.Empty, "Total", "", filas.Sum(x => x.Plazas), filas.Sum(x => x.Cubiertas), filas.Sum(x => x.VacantesAbiertas));
        return new InformeCoberturaDto(desde, hasta, filas, total);
    }

    public async Task<ArchivoExportado> CoberturaCsvAsync(DateOnly desde, DateOnly hasta, Guid? servicioId, Guid? centroId, CancellationToken ct)
    {
        var informe = await CoberturaAsync(desde, hasta, servicioId, centroId, ct);
        var sb = new StringBuilder();
        sb.AppendLine(string.Join(';', "Centro", "Servicio", "Plazas", "Cubiertas", "Libres", "% cobertura", "Vacantes abiertas"));
        foreach (var x in informe.Filas.Append(informe.Total))
            sb.AppendLine(string.Join(';', new[]
            {
                x.Centro, x.Servicio, x.Plazas.ToString(Es), x.Cubiertas.ToString(Es), x.Libres.ToString(Es), x.PorcentajeCobertura.ToString("0.0", Es),
                x.VacantesAbiertas.ToString(Es)
            }.Select(CeldaCsv)));
        return await ExportarAsync($"informe-cobertura-{desde:yyyyMMdd}-{hasta:yyyyMMdd}.csv", sb, "cobertura", desde, hasta, ct);
    }

    // ───────────── Internos ─────────────

    /// <summary>Evita la inyección de fórmulas en hojas de cálculo y escapa separadores, comillas y saltos de línea.</summary>
    public static string CeldaCsv(string? valor)
    {
        var v = valor ?? "";
        if (v.Length > 0 && v[0] is '=' or '+' or '-' or '@' or '\t' or '\r') v = "'" + v;
        return v.IndexOfAny([';', '"', '\n', '\r']) >= 0 ? "\"" + v.Replace("\"", "\"\"") + "\"" : v;
    }

    private async Task<ArchivoExportado> ExportarAsync(string nombre, StringBuilder sb, string informe, DateOnly desde, DateOnly hasta, CancellationToken ct)
    {
        db.EventosSeguridad.Add(new EventoSeguridad(TipoEventoSeguridad.ExportacionDatos, reloj.GetUtcNow(), contexto.OrganizacionId, contexto.UsuarioId, null,
            contexto.Ip, $"Exportación CSV del informe de {informe} ({desde:yyyy-MM-dd} a {hasta:yyyy-MM-dd})"));
        await db.SaveChangesAsync(ct);
        var contenido = new UTF8Encoding(true).GetPreamble().Concat(Encoding.UTF8.GetBytes(sb.ToString())).ToArray();
        return new ArchivoExportado(nombre, "text/csv; charset=utf-8", contenido);
    }

    private static string H(int minutos) => (minutos / 60.0).ToString("0.00", Es);
}
