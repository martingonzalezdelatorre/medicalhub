using MedicalHub.Application.Comun;
using MedicalHub.Domain.Notificaciones;
using MedicalHub.Domain.Planificacion;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Planificacion;

/// <summary>
/// Recordatorio del turno del día siguiente: a partir de la hora de envío (hora local de la sociedad) cada profesional con usuario recibe un aviso
/// por cada turno que tiene mañana en un cuadrante publicado. Es idempotente: no repite el aviso de una asignación.
/// </summary>
public sealed class RecordatoriosServicio(IAppDbContext db, TimeProvider reloj)
{
    public const int HoraEnvio = 18;

    /// <param name="forzarHora">Ignora la hora de envío (para pruebas y envíos manuales).</param>
    /// <param name="paraFecha">Día cuyos turnos se recuerdan; por omisión, el de mañana en la zona de la sociedad.</param>
    public async Task<int> EnviarAsync(CancellationToken ct, bool forzarHora = false, DateOnly? paraFecha = null)
    {
        var ahora = reloj.GetUtcNow();
        var sociedades = await db.Organizaciones.Where(o => o.Activa).Select(o => new { o.Id, o.ZonaHoraria }).ToListAsync(ct);
        var total = 0;

        // Proceso de sistema: no hay sociedad actual, así que se consulta sin el filtro de organización y cada fila lleva la suya.
        foreach (var org in sociedades)
        {
            var local = TimeZoneInfo.ConvertTime(ahora, TimeZoneInfo.FindSystemTimeZoneById(org.ZonaHoraria));
            if (!forzarHora && local.Hour < HoraEnvio) continue;
            var manana = paraFecha ?? DateOnly.FromDateTime(local.Date).AddDays(1);

            var filas = await (
                from a in db.Asignaciones.IgnoreQueryFilters()
                join t in db.Turnos.IgnoreQueryFilters() on a.TurnoId equals t.Id
                join c in db.Cuadrantes.IgnoreQueryFilters() on t.CuadranteId equals c.Id
                join p in db.Profesionales.IgnoreQueryFilters() on a.ProfesionalId equals p.Id
                join tt in db.TiposTurno.IgnoreQueryFilters() on t.TipoTurnoId equals tt.Id
                join s in db.Servicios.IgnoreQueryFilters() on t.ServicioId equals s.Id
                join ce in db.Centros.IgnoreQueryFilters() on s.CentroId equals ce.Id
                where a.OrganizacionId == org.Id && a.Estado != EstadoAsignacion.Cancelada && t.Fecha == manana
                      && c.Estado == EstadoCuadrante.Publicado && p.Activo && p.UsuarioId != null
                select new { a.Id, Usuario = p.UsuarioId!.Value, t.InicioUtc, t.FinUtc, Tipo = tt.Nombre, Servicio = s.Nombre, Centro = ce.Nombre, ce.ZonaHoraria }).ToListAsync(ct);
            if (filas.Count == 0) continue;

            var ids = filas.Select(f => f.Id).ToList();
            var yaAvisadas = (await db.Notificaciones.IgnoreQueryFilters()
                .Where(n => n.OrganizacionId == org.Id && n.Tipo == TipoNotificacion.RecordatorioTurno && n.EntidadId != null && ids.Contains(n.EntidadId.Value))
                .Select(n => n.EntidadId!.Value).ToListAsync(ct)).ToHashSet();

            foreach (var f in filas.Where(f => !yaAvisadas.Contains(f.Id)))
            {
                var inicio = CalculadoraHorario.ALocal(f.ZonaHoraria, f.InicioUtc);
                var fin = CalculadoraHorario.ALocal(f.ZonaHoraria, f.FinUtc);
                db.Notificaciones.Add(new Notificacion(org.Id, f.Usuario, TipoNotificacion.RecordatorioTurno, "Mañana tiene turno",
                    $"{manana:dd/MM/yyyy} · {f.Tipo} {inicio:HH\\:mm}–{fin:HH\\:mm} · {f.Servicio} ({f.Centro}).", f.Id, ahora));
                total++;
            }
            await db.SaveChangesAsync(ct);
        }
        return total;
    }
}
