using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Estructura;

public enum TipoPuesto { Quirofano = 1, Consulta = 2 }

/// <summary>Sala física de un servicio (quirófano o consulta) que puede ocupar un turno en la planilla.</summary>
public sealed class Puesto : EntidadDeOrganizacion, IAuditable
{
    public Guid ServicioId { get; private set; }
    public string Nombre { get; private set; } = "";
    public TipoPuesto Tipo { get; private set; }
    public bool Activo { get; private set; } = true;

    private Puesto() { }

    public Puesto(Guid organizacionId, Guid servicioId, string nombre, TipoPuesto tipo) : base(organizacionId)
    {
        ServicioId = servicioId;
        Actualizar(nombre, tipo);
    }

    public void Actualizar(string nombre, TipoPuesto tipo)
    {
        if (!Enum.IsDefined(tipo)) throw new ExcepcionDominio("El tipo de puesto no es válido.");
        Nombre = Texto(nombre, "El nombre", 100);
        Tipo = tipo;
    }

    public void Activar() => Activo = true;
    public void Desactivar() => Activo = false;
}
