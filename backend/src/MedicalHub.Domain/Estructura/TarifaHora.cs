using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Estructura;

/// <summary>Precio por hora de un perfil profesional (médico, enfermera, celador…). Valora las horas de los turnos extra.</summary>
public sealed class TarifaHora : EntidadDeOrganizacion, IAuditable
{
    public const decimal ImporteMaximo = 10_000m;

    public Guid CategoriaProfesionalId { get; private set; }
    /// <summary>Euros por hora.</summary>
    public decimal ImportePorHora { get; private set; }

    private TarifaHora() { }

    public TarifaHora(Guid organizacionId, Guid categoriaId, decimal importePorHora) : base(organizacionId)
    {
        if (categoriaId == Guid.Empty) throw new ExcepcionDominio("El perfil profesional es obligatorio.");
        CategoriaProfesionalId = categoriaId;
        CambiarImporte(importePorHora);
    }

    public void CambiarImporte(decimal importePorHora)
    {
        if (importePorHora < 0 || importePorHora > ImporteMaximo) throw new ExcepcionDominio($"El importe por hora debe estar entre 0 y {ImporteMaximo:N0}.");
        ImportePorHora = decimal.Round(importePorHora, 2);
    }
}
