using MedicalHub.Domain.Horas;
using MedicalHub.Domain.Planificacion;

namespace MedicalHub.Domain.Tests;

public class ClasificadorTurnosTests
{
    private static readonly DateOnly Dia = new(2026, 11, 2);

    private static (Guid, DateOnly, bool) Plan(Guid id, DateOnly fecha, double horas) => (id, fecha, ClasificadorTurnos.EsMedioTurno(horas));

    [Fact]
    public void Turno_de_hasta_seis_horas_es_medio_turno()
    {
        var id = Guid.NewGuid();
        Assert.Equal(ClaseTurno.Medio, ClasificadorTurnos.Clasificar([Plan(id, Dia, 6.0)])[id]);
    }

    [Fact]
    public void Turno_largo_suelto_es_completo()
    {
        var id = Guid.NewGuid();
        Assert.Equal(ClaseTurno.Completo, ClasificadorTurnos.Clasificar([Plan(id, Dia, 7.0)])[id]);
    }

    [Fact]
    public void Dos_turnos_completos_el_mismo_dia_son_doble_turno()
    {
        var a = Guid.NewGuid(); var b = Guid.NewGuid(); var c = Guid.NewGuid();
        var r = ClasificadorTurnos.Clasificar([Plan(a, Dia, 8.0), Plan(b, Dia, 8.0), Plan(c, Dia.AddDays(1), 8.0)]);
        Assert.Equal(ClaseTurno.Doble, r[a]);
        Assert.Equal(ClaseTurno.Doble, r[b]);
        Assert.Equal(ClaseTurno.Completo, r[c]);
    }

    [Fact]
    public void Un_medio_turno_mas_uno_completo_no_es_doble()
    {
        var a = Guid.NewGuid(); var b = Guid.NewGuid();
        var r = ClasificadorTurnos.Clasificar([Plan(a, Dia, 4.0), Plan(b, Dia, 8.0)]);
        Assert.Equal(ClaseTurno.Medio, r[a]);
        Assert.Equal(ClaseTurno.Completo, r[b]);
    }

    [Fact]
    public void Turno_de_manana_mas_extra_de_cuatro_horas_es_doble_turno()
    {
        var manana = Guid.NewGuid(); var tarde = Guid.NewGuid();
        var inicio = new DateTimeOffset(2026, 11, 2, 15, 0, 0, TimeSpan.Zero);
        var extra = new TurnoExtra(Guid.NewGuid(), Guid.NewGuid(), Guid.NewGuid(), Dia, inicio, inicio.AddHours(4), 0, OrigenTurnoExtra.Manual, null, null, Guid.NewGuid(), inicio);
        var r = ClasificadorTurnos.Clasificar([Plan(manana, Dia, 7.0), (tarde, Dia, extra.EsMedioTurno)]);
        Assert.Equal(ClaseTurno.Doble, r[manana]);
        Assert.Equal(ClaseTurno.Doble, r[tarde]);
    }
}

public class TurnoExtraTests
{
    private static readonly DateTimeOffset T0 = new(2026, 11, 2, 15, 0, 0, TimeSpan.Zero);

    private static TurnoExtra Crear(double horas, int descontados = 0)
        => new(Guid.NewGuid(), Guid.NewGuid(), Guid.NewGuid(), new DateOnly(2026, 11, 2), T0, T0.AddHours(horas), descontados, OrigenTurnoExtra.Manual, null, null, Guid.NewGuid(), T0);

    [Theory]
    [InlineData(3.0, true)]
    [InlineData(2.5, true)]
    [InlineData(3.5, false)]
    [InlineData(8.0, false)]
    public void Hasta_tres_horas_es_medio_turno(double horas, bool medio) => Assert.Equal(medio, Crear(horas).EsMedioTurno);

    [Fact]
    public void Las_pausas_no_cuentan_como_horas()
    {
        var t = Crear(4, descontados: 60);
        Assert.Equal(3.0, t.Horas);
        Assert.True(t.EsMedioTurno);
    }

    [Fact]
    public void Nace_pendiente_y_se_aprueba_una_sola_vez()
    {
        var t = Crear(5);
        Assert.Equal(EstadoTurnoExtra.Pendiente, t.Estado);
        t.Aprobar(Guid.NewGuid(), T0);
        Assert.Equal(EstadoTurnoExtra.Aprobado, t.Estado);
        Assert.Throws<MedicalHub.Domain.Comun.ExcepcionDominio>(() => t.Aprobar(Guid.NewGuid(), T0));
    }

    [Fact]
    public void Rechazar_exige_motivo()
    {
        var t = Crear(5);
        Assert.Throws<MedicalHub.Domain.Comun.ExcepcionDominio>(() => t.Rechazar(Guid.NewGuid(), T0, "corto"));
        t.Rechazar(Guid.NewGuid(), T0, "No consta autorización previa");
        Assert.Equal(EstadoTurnoExtra.Rechazado, t.Estado);
    }

    [Fact]
    public void Rechaza_duraciones_invalidas()
    {
        Assert.Throws<MedicalHub.Domain.Comun.ExcepcionDominio>(() => Crear(0.1));
        Assert.Throws<MedicalHub.Domain.Comun.ExcepcionDominio>(() => Crear(25));
        Assert.Throws<MedicalHub.Domain.Comun.ExcepcionDominio>(() => Crear(-1));
    }
}
