using MedicalHub.Application.Comun;
using MedicalHub.Application.Planificacion;
using MedicalHub.Domain.Ausencias;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Ausencias;

public sealed record SaldoAusenciasDto(int Anio, int DiasVacacionesAnio, int VacacionesAprobadas, int VacacionesPendientes, int VacacionesRestantes,
    int OtrosDiasAprobados);

/// <summary>Saldo de días de vacaciones y otras ausencias por profesional y año natural.</summary>
public sealed class SaldoServicio(IAppDbContext db, IContextoActual contexto, TimeProvider reloj)
{
    public async Task<SaldoAusenciasDto> MiSaldoAsync(int? anio, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var uid = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        var id = await db.Profesionales.Where(p => p.UsuarioId == uid).Select(p => (Guid?)p.Id).FirstOrDefaultAsync(ct)
            ?? throw new ExcepcionNoEncontrado("Su usuario no está vinculado a ninguna ficha profesional.");
        return await CalcularAsync(id, anio, ct);
    }

    public async Task<SaldoAusenciasDto> SaldoDeAsync(Guid profesionalId, int? anio, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var visibles = new ProfesionalesServicio(db, contexto, reloj);
        await visibles.ObtenerAsync(profesionalId, ct); // comprueba existencia y alcance
        return await CalcularAsync(profesionalId, anio, ct);
    }

    private async Task<SaldoAusenciasDto> CalcularAsync(Guid profesionalId, int? anioPedido, CancellationToken ct)
    {
        var anio = anioPedido ?? reloj.GetUtcNow().Year;
        var ini = new DateOnly(anio, 1, 1);
        var fin = new DateOnly(anio, 12, 31);
        var dias = await db.Profesionales.Where(p => p.Id == profesionalId).Select(p => p.DiasVacacionesAnio).FirstAsync(ct);
        var ausencias = await db.Ausencias
            .Where(a => a.ProfesionalId == profesionalId && a.Desde <= fin && a.Hasta >= ini
                        && (a.Estado == EstadoAusencia.Aprobada || a.Estado == EstadoAusencia.Solicitada))
            .ToListAsync(ct);

        static int DiasEn(Ausencia a, DateOnly i, DateOnly f)
            => (a.Hasta < f ? a.Hasta : f).DayNumber - (a.Desde > i ? a.Desde : i).DayNumber + 1;

        var aprobadas = ausencias.Where(a => a.Tipo == TipoAusencia.Vacaciones && a.Estado == EstadoAusencia.Aprobada).Sum(a => DiasEn(a, ini, fin));
        var pendientes = ausencias.Where(a => a.Tipo == TipoAusencia.Vacaciones && a.Estado == EstadoAusencia.Solicitada).Sum(a => DiasEn(a, ini, fin));
        var otros = ausencias.Where(a => a.Tipo != TipoAusencia.Vacaciones && a.Estado == EstadoAusencia.Aprobada).Sum(a => DiasEn(a, ini, fin));
        return new SaldoAusenciasDto(anio, dias, aprobadas, pendientes, dias - aprobadas - pendientes, otros);
    }
}
