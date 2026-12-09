using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using MedicalHub.Application.Planificacion;
using Microsoft.Extensions.DependencyInjection;

namespace MedicalHub.Api.IntegrationTests;

[Collection(ColeccionApi.Nombre)]
public class IncidenciasYRecordatoriosTests(FabricaApi fabrica)
{
    private static readonly string Dia = Fechas.S("2026-11-03");

    private static async Task<List<JsonElement>> AvisosAsync(HttpClient c)
        => (await c.GetFromJsonAsync<List<JsonElement>>("/api/notificaciones", AyudaSesion.Json))!;

    [Fact]
    public async Task El_recordatorio_avisa_una_sola_vez_del_turno_de_manana_en_cuadrantes_publicados()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var cuadrante = await e.CuadranteAsync(Fechas.S("2026-11-02"), Fechas.S("2026-11-08"));
        var (elena, cElena, _, _) = await e.ProfesionalConUsuarioAsync(nombre: "Elena");
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia, e.Manana), elena);

        // En borrador no se avisa
        using (var ambito = fabrica.Services.CreateScope())
        {
            var antes = await ambito.ServiceProvider.GetRequiredService<RecordatoriosServicio>().EnviarAsync(CancellationToken.None, forzarHora: true, paraFecha: DateOnly.Parse(Dia));
            Assert.True(antes >= 0);
        }
        Assert.DoesNotContain(await AvisosAsync(cElena), n => n.GetProperty("tipo").GetString() == "RecordatorioTurno");   // en borrador no se avisa
        Assert.Equal(HttpStatusCode.OK, (await e.C.PostAsync($"/api/cuadrantes/{cuadrante.Id}/publicar", null)).StatusCode);
        using var a2 = fabrica.Services.CreateScope();
        var servicio = a2.ServiceProvider.GetRequiredService<RecordatoriosServicio>();
        var n1 = await servicio.EnviarAsync(CancellationToken.None, forzarHora: true, paraFecha: DateOnly.Parse(Dia));
        var n2 = await servicio.EnviarAsync(CancellationToken.None, forzarHora: true, paraFecha: DateOnly.Parse(Dia));
        Assert.True(n1 >= 1);   // puede haber avisos de otras sociedades de pruebas
        Assert.Equal(0, n2);
        var recordatorios = (await AvisosAsync(cElena)).Count(n => n.GetProperty("tipo").GetString() == "RecordatorioTurno");
        Assert.Equal(1, recordatorios);
    }

    [Fact]
    public async Task El_profesional_registra_una_incidencia_propia_y_la_planificacion_la_resuelve()
    {
        var e = await Escenario.CrearAsync(fabrica);
        await e.CuadranteAsync(Fechas.S("2026-11-02"), Fechas.S("2026-11-08"));
        var (elena, cElena, _, _) = await e.ProfesionalConUsuarioAsync(nombre: "Elena");
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia, e.Manana), elena);

        var r = await cElena.PostAsJsonAsync("/api/incidencias", new { fecha = Dia, tipo = "Retraso", descripcion = "Llego 20 minutos tarde por el tráfico" });
        var inc = await Planif.LeerAsync<JsonElement>(r, HttpStatusCode.Created);
        var id = inc.GetProperty("id").GetGuid();
        Assert.Equal("Abierta", inc.GetProperty("estado").GetString());
        Assert.Equal(elena, inc.GetProperty("profesionalId").GetGuid());
        Assert.NotEqual(JsonValueKind.Null, inc.GetProperty("turnoId").ValueKind);   // vinculada a su turno del día

        Assert.Contains(await AvisosAsync(e.C), n => n.GetProperty("tipo").GetString() == "IncidenciaRegistrada");
        Assert.Equal(HttpStatusCode.Forbidden, (await cElena.GetAsync("/api/incidencias")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await cElena.PostAsJsonAsync($"/api/incidencias/{id}/resolver", new { })).StatusCode);

        var abiertas = await e.C.GetFromJsonAsync<List<JsonElement>>("/api/incidencias?estado=Abierta", AyudaSesion.Json);
        Assert.Single(abiertas!, x => x.GetProperty("id").GetGuid() == id);

        var resuelta = await Planif.LeerAsync<JsonElement>(await e.C.PostAsJsonAsync($"/api/incidencias/{id}/resolver", new { resolucion = "Sin consecuencias" }));
        Assert.Equal("Resuelta", resuelta.GetProperty("estado").GetString());
        Assert.Equal(HttpStatusCode.Conflict, (await e.C.PostAsJsonAsync($"/api/incidencias/{id}/resolver", new { })).StatusCode);
        Assert.Contains(await AvisosAsync(cElena), n => n.GetProperty("tipo").GetString() == "IncidenciaResuelta");
        var mias = await cElena.GetFromJsonAsync<List<JsonElement>>("/api/mis-incidencias", AyudaSesion.Json);
        Assert.Single(mias!);
    }

    [Fact]
    public async Task La_planificacion_registra_una_incidencia_de_otro_profesional_y_exige_descripcion()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var elena = await e.ProfesionalAsync(nombre: "Elena");
        var ok = await e.C.PostAsJsonAsync("/api/incidencias", new { fecha = Dia, tipo = "NoPresentado", profesionalId = elena, descripcion = "No se presentó al turno" });
        var inc = await Planif.LeerAsync<JsonElement>(ok, HttpStatusCode.Created);
        Assert.Equal(elena, inc.GetProperty("profesionalId").GetGuid());
        var vacia = await e.C.PostAsJsonAsync("/api/incidencias", new { fecha = Dia, tipo = "Otra", descripcion = " " });
        Assert.Equal(HttpStatusCode.UnprocessableEntity, vacia.StatusCode);
    }
}
