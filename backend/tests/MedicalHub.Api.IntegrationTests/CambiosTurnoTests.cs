using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace MedicalHub.Api.IntegrationTests;

[Collection(ColeccionApi.Nombre)]
public class CambiosTurnoTests(FabricaApi fabrica)
{
    private static readonly string Dia = Fechas.S("2026-11-03");

    private sealed record Caso(Escenario E, Guid Elena, HttpClient CElena, Guid Luis, HttpClient CLuis, Guid AsignacionElena);

    private async Task<Caso> CasoAsync()
    {
        var e = await Escenario.CrearAsync(fabrica);
        await e.GenerarTurnosAsync(Fechas.S("2026-11-02"), Fechas.S("2026-11-08"));
        var (elena, cElena, _, _) = await e.ProfesionalConUsuarioAsync(nombre: "Elena");
        var (luis, cLuis, _, _) = await e.ProfesionalConUsuarioAsync(nombre: "Luis");
        var asignacion = await e.AsignarOkAsync(await e.NecesidadAsync(Dia, e.Manana), elena);
        return new Caso(e, elena, cElena, luis, cLuis, asignacion);
    }

    private static async Task<JsonElement> SolicitarAsync(Caso k)
    {
        var r = await k.CElena.PostAsJsonAsync("/api/cambios-turno", new { asignacionOrigenId = k.AsignacionElena, companeroId = k.Luis, motivo = "Cita médica" });
        return await Planif.LeerAsync<JsonElement>(r, HttpStatusCode.Created);
    }

    private static async Task<HashSet<Guid>> AsignadosAsync(Caso k)
        => (await k.E.TurnosAsync(Dia, Dia)).SelectMany(t => t.GetProperty("necesidades").EnumerateArray())
            .SelectMany(n => n.GetProperty("asignaciones").EnumerateArray()).Select(a => a.GetProperty("profesionalId").GetGuid()).ToHashSet();

    [Fact]
    public async Task El_companero_acepta_y_la_planificacion_autoriza_y_el_turno_cambia_de_manos()
    {
        var k = await CasoAsync();
        var cambio = await SolicitarAsync(k);
        var id = cambio.GetProperty("id").GetGuid();
        Assert.Equal("PendienteCompanero", cambio.GetProperty("estado").GetString());
        Assert.Contains("Mañana", cambio.GetProperty("turnoOrigen").GetString());

        var avisos = await k.CLuis.GetFromJsonAsync<List<JsonElement>>("/api/notificaciones", AyudaSesion.Json);
        Assert.Contains(avisos!, n => n.GetProperty("tipo").GetString() == "CambioTurnoSolicitado");

        // Nada cambia hasta que se autoriza; solo el compañero puede aceptar
        Assert.Contains(k.Elena, await AsignadosAsync(k));
        Assert.Equal(HttpStatusCode.NotFound, (await k.CElena.PostAsJsonAsync($"/api/cambios-turno/{id}/aceptar", new { })).StatusCode);
        var aceptado = await Planif.LeerAsync<JsonElement>(await k.CLuis.PostAsJsonAsync($"/api/cambios-turno/{id}/aceptar", new { motivo = "Vale" }));
        Assert.Equal("PendienteAutorizacion", aceptado.GetProperty("estado").GetString());
        Assert.Contains(k.Elena, await AsignadosAsync(k));

        var pendientes = await k.E.C.GetFromJsonAsync<List<JsonElement>>("/api/cambios-turno?estado=PendienteAutorizacion", AyudaSesion.Json);
        Assert.Single(pendientes!, p => p.GetProperty("id").GetGuid() == id);
        Assert.Equal(HttpStatusCode.Forbidden, (await k.CLuis.PostAsJsonAsync($"/api/cambios-turno/{id}/aprobar", new { })).StatusCode);

        var aprobado = await Planif.LeerAsync<JsonElement>(await k.E.C.PostAsJsonAsync($"/api/cambios-turno/{id}/aprobar", new { }));
        Assert.Equal("Aprobado", aprobado.GetProperty("estado").GetString());
        Assert.False(aprobado.GetProperty("aprobadoAutomaticamente").GetBoolean());
        var asignados = await AsignadosAsync(k);
        Assert.Contains(k.Luis, asignados);
        Assert.DoesNotContain(k.Elena, asignados);

        var avisosElena = await k.CElena.GetFromJsonAsync<List<JsonElement>>("/api/notificaciones", AyudaSesion.Json);
        Assert.Contains(avisosElena!, n => n.GetProperty("tipo").GetString() == "CambioTurnoAprobado");
    }

    [Fact]
    public async Task Con_la_aprobacion_automatica_el_cambio_se_aplica_al_aceptar()
    {
        var k = await CasoAsync();
        Assert.Equal(HttpStatusCode.OK, (await k.E.C.PutAsJsonAsync("/api/configuracion/cambios-turno", new { aprobacionAutomatica = true })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await k.CLuis.PutAsJsonAsync("/api/configuracion/cambios-turno", new { aprobacionAutomatica = false })).StatusCode);

        var id = (await SolicitarAsync(k)).GetProperty("id").GetGuid();
        var r = await Planif.LeerAsync<JsonElement>(await k.CLuis.PostAsJsonAsync($"/api/cambios-turno/{id}/aceptar", new { }));
        Assert.Equal("Aprobado", r.GetProperty("estado").GetString());
        Assert.True(r.GetProperty("aprobadoAutomaticamente").GetBoolean());
        var asignados = await AsignadosAsync(k);
        Assert.Contains(k.Luis, asignados);
        Assert.DoesNotContain(k.Elena, asignados);
    }

    [Fact]
    public async Task El_rechazo_y_la_cancelacion_dejan_la_planificacion_como_estaba()
    {
        var k = await CasoAsync();
        var id = (await SolicitarAsync(k)).GetProperty("id").GetGuid();
        // Una segunda solicitud sobre el mismo turno no se admite mientras haya otra abierta
        var repetida = await k.CElena.PostAsJsonAsync("/api/cambios-turno", new { asignacionOrigenId = k.AsignacionElena, companeroId = k.Luis });
        Assert.Equal(HttpStatusCode.Conflict, repetida.StatusCode);

        Assert.Equal(HttpStatusCode.NoContent, (await k.CLuis.PostAsJsonAsync($"/api/cambios-turno/{id}/rechazar", new { motivo = "No puedo" })).StatusCode);
        var mios = await k.CElena.GetFromJsonAsync<List<JsonElement>>("/api/mis-cambios-turno", AyudaSesion.Json);
        Assert.Equal("RechazadoCompanero", mios!.Single().GetProperty("estado").GetString());
        Assert.Contains(k.Elena, await AsignadosAsync(k));

        var otro = (await SolicitarAsync(k)).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.NoContent, (await k.CElena.PostAsync($"/api/cambios-turno/{otro}/cancelar", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await k.CLuis.PostAsJsonAsync($"/api/cambios-turno/{otro}/aceptar", new { })).StatusCode);
    }

    [Fact]
    public async Task El_intercambio_mueve_los_dos_turnos_y_la_lista_de_companeros_los_ofrece()
    {
        var k = await CasoAsync();
        var otroDia = Fechas.S("2026-11-04");
        var asignacionLuis = await k.E.AsignarOkAsync(await k.E.NecesidadAsync(otroDia, k.E.Manana), k.Luis);

        var companeros = await k.CElena.GetFromJsonAsync<List<JsonElement>>($"/api/asignaciones/{k.AsignacionElena}/companeros-cambio", AyudaSesion.Json);
        var luis = companeros!.Single(c => c.GetProperty("profesionalId").GetGuid() == k.Luis);
        Assert.Contains(luis.GetProperty("turnos").EnumerateArray(), t => t.GetProperty("asignacionId").GetGuid() == asignacionLuis);

        var r = await k.CElena.PostAsJsonAsync("/api/cambios-turno", new { asignacionOrigenId = k.AsignacionElena, companeroId = k.Luis, asignacionDestinoId = asignacionLuis });
        var id = (await Planif.LeerAsync<JsonElement>(r, HttpStatusCode.Created)).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.OK, (await k.CLuis.PostAsJsonAsync($"/api/cambios-turno/{id}/aceptar", new { })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await k.E.C.PostAsJsonAsync($"/api/cambios-turno/{id}/aprobar", new { })).StatusCode);

        async Task<List<Guid>> QuienAsync(string dia) => (await k.E.TurnosAsync(dia, dia)).SelectMany(t => t.GetProperty("necesidades").EnumerateArray())
            .SelectMany(n => n.GetProperty("asignaciones").EnumerateArray()).Select(a => a.GetProperty("profesionalId").GetGuid()).ToList();
        Assert.Equal([k.Luis], await QuienAsync(Dia));
        Assert.Equal([k.Elena], await QuienAsync(otroDia));
    }
}
