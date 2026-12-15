using MedicalHub.Domain.Comun;
using MedicalHub.Domain.Estructura;
using MedicalHub.Domain.Planificacion;

namespace MedicalHub.Domain.Tests;

public class PlanillaTests
{
    private static readonly Guid Org = Guid.NewGuid();

    [Theory]
    [InlineData("2026-11-02", 1)] // lunes
    [InlineData("2026-11-07", 6)]
    [InlineData("2026-11-08", 7)] // domingo
    public void El_dia_de_la_semana_empieza_en_lunes(string fecha, int esperado)
        => Assert.Equal(esperado, LineaPlanilla.DiaDe(DateOnly.Parse(fecha)));

    [Theory]
    [InlineData(0)]
    [InlineData(8)]
    public void Una_casilla_exige_un_dia_valido(int dia)
        => Assert.Throws<ExcepcionDominio>(() => new LineaPlanilla(Org, Guid.NewGuid(), dia, Guid.NewGuid(), null, null));

    [Fact]
    public void Un_puesto_exige_nombre_y_tipo_valido()
    {
        Assert.Throws<ExcepcionDominio>(() => new Puesto(Org, Guid.NewGuid(), " ", TipoPuesto.Quirofano));
        Assert.Throws<ExcepcionDominio>(() => new Puesto(Org, Guid.NewGuid(), "Sala", (TipoPuesto)9));
    }
}
