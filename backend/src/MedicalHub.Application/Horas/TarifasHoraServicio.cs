using MedicalHub.Application.Comun;
using MedicalHub.Domain.Comun;
using MedicalHub.Domain.Estructura;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Horas;

/// <summary>Precio por hora de cada perfil profesional (valora los turnos extra).</summary>
public sealed class TarifasHoraServicio(IAppDbContext db, IContextoActual contexto)
{
    public async Task<IReadOnlyList<TarifaHoraDto>> ListarAsync(CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        return await db.TarifasHora.Select(t => new TarifaHoraDto(t.CategoriaProfesionalId, t.ImportePorHora)).ToListAsync(ct);
    }

    public async Task<TarifaHoraDto> EstablecerAsync(Guid categoriaId, SolicitudTarifaHora s, CancellationToken ct)
    {
        var org = contexto.ExigirOrganizacion();
        if (!await db.CategoriasProfesionales.AnyAsync(c => c.Id == categoriaId, ct)) throw new ExcepcionNoEncontrado("Perfil profesional no encontrado.");
        var tarifa = await db.TarifasHora.FirstOrDefaultAsync(t => t.CategoriaProfesionalId == categoriaId, ct);
        try
        {
            if (tarifa is null) db.TarifasHora.Add(tarifa = new TarifaHora(org, categoriaId, s.ImportePorHora));
            else tarifa.CambiarImporte(s.ImportePorHora);
        }
        catch (ExcepcionDominio e) { throw new ExcepcionValidacion(new Dictionary<string, string[]> { [nameof(s.ImportePorHora)] = [e.Message] }); }
        await db.SaveChangesAsync(ct);
        return new TarifaHoraDto(categoriaId, tarifa.ImportePorHora);
    }

    public async Task EliminarAsync(Guid categoriaId, CancellationToken ct)
    {
        contexto.ExigirOrganizacion();
        var tarifa = await db.TarifasHora.FirstOrDefaultAsync(t => t.CategoriaProfesionalId == categoriaId, ct);
        if (tarifa is null) return;
        db.TarifasHora.Remove(tarifa);
        await db.SaveChangesAsync(ct);
    }
}
