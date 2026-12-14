using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace MedicalHub.Api.IntegrationTests;

[Collection(ColeccionApi.Nombre)]
public class PlanillaTests(FabricaApi fabrica)
{
    private static async Task<Guid> PuestoAsync(Escenario e, string nombre)
        => (await Planif.LeerAsync<IdDto>(await e.C.PostAsJsonAsync($"/api/servicios/{e.Servicio}/puestos",
            new { nombre, tipo = "Quirofano" }), HttpStatusCode.Created)).Id;

    [Fact]
    public async Task La_semana_tipo_genera_los_turnos_con_sala_y_especialidad_sin_duplicar()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var trauma = await Planif.CrearCatalogoAsync(e.C, "especialidades", Planif.Unico("Trauma"));
        var espalda = await Planif.CrearCatalogoAsync(e.C, "especialidades", Planif.Unico("Espalda"));
        var q1 = await PuestoAsync(e, "Quirófano 1");
        var q2 = await PuestoAsync(e, "Quirófano 2");

        var guardado = await e.C.PutAsJsonAsync($"/api/servicios/{e.Servicio}/planilla-semanal", new
        {
            lineas = new object[]
            {
                new { diaSemana = 1, tipoTurnoId = e.Manana, especialidadId = (Guid?)trauma, puestoId = (Guid?)q1 },
                new { diaSemana = 1, tipoTurnoId = e.Manana, especialidadId = (Guid?)espalda, puestoId = (Guid?)q2 }
            }
        });
        Assert.Equal(HttpStatusCode.OK, guardado.StatusCode);

        var generar = new { desde = Fechas.S("2026-11-04"), semanas = 2 }; // un miércoles: empieza en su lunes
        var r = await Planif.LeerAsync<JsonElement>(await e.C.PostAsJsonAsync($"/api/servicios/{e.Servicio}/planilla-semanal/generar", generar));
        Assert.Equal(4, r.GetProperty("creados").GetInt32());

        var turnos = await e.TurnosAsync(Fechas.S("2026-11-02"), Fechas.S("2026-11-02"));
        Assert.Equal(2, turnos.Count);
        Assert.All(turnos, t => Assert.Equal(2, t.GetProperty("plazasTotales").GetInt32()));
        Assert.Equal(["Quirófano 1", "Quirófano 2"], turnos.Select(t => t.GetProperty("puesto").GetString()).Order());

        r = await Planif.LeerAsync<JsonElement>(await e.C.PostAsJsonAsync($"/api/servicios/{e.Servicio}/planilla-semanal/generar", generar));
        Assert.Equal(0, r.GetProperty("creados").GetInt32());
        Assert.Equal(4, r.GetProperty("omitidos").GetInt32());
    }

    [Fact]
    public async Task Una_sala_no_admite_dos_turnos_a_la_vez_ni_repetidos_en_la_semana_tipo()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var q1 = await PuestoAsync(e, "Quirófano 1");
        var turno = new { servicioId = e.Servicio, fecha = Fechas.S("2026-11-02"), tipoTurnoId = e.Manana, puestoId = q1 };
        Assert.Equal(HttpStatusCode.Created, (await e.C.PostAsJsonAsync("/api/turnos", turno)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await e.C.PostAsJsonAsync("/api/turnos", turno)).StatusCode);

        var linea = new { diaSemana = 1, tipoTurnoId = e.Manana, puestoId = q1 };
        var r = await e.C.PutAsJsonAsync($"/api/servicios/{e.Servicio}/planilla-semanal", new { lineas = new[] { linea, linea } });
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode);
    }

    [Fact]
    public async Task Otra_sociedad_no_ve_las_salas()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var otra = await Escenario.CrearAsync(fabrica);
        Assert.Equal(HttpStatusCode.NotFound, (await otra.C.GetAsync($"/api/servicios/{e.Servicio}/puestos")).StatusCode);
    }
}
