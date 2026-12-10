using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using MedicalHub.Application.Comun;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace MedicalHub.Api.IntegrationTests;

[Collection(ColeccionApi.Nombre)]
public class TurnosExtraTests(FabricaApi fabrica)
{
    private static string Dia(int diasAtras) => $"{DateTime.UtcNow.AddDays(-diasAtras):yyyy-MM-dd}";

    private static Task<HttpResponseMessage> Solicitar(HttpClient c, string fecha, string inicio, string fin, string? motivo = "Me quedé por la tarde")
        => c.PostAsJsonAsync("/api/turnos-extra", new { fecha, inicio, fin, motivo });

    private async Task<(Escenario e, HttpClient prof, HttpClient rrhh, Guid categoria)> CasoAsync()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var (_, prof, _, _) = await e.ProfesionalConUsuarioAsync(nombre: "Enfermera");
        var (_, rrhh) = await e.UsuarioAsync("RecursosHumanos");
        return (e, prof, rrhh, e.Adjunto);
    }

    [Fact]
    public async Task El_profesional_anade_un_turno_extra_que_computa_solo_al_aprobarse_y_se_valora_por_hora()
    {
        var (e, prof, rrhh, categoria) = await CasoAsync();

        var creado = await Planif.LeerAsync<JsonElement>(await Solicitar(prof, Dia(2), "15:00", "19:00"));
        Assert.Equal("Pendiente", creado.GetProperty("estado").GetString());
        Assert.Equal("Manual", creado.GetProperty("origen").GetString());
        Assert.Equal(4.0, creado.GetProperty("horas").GetDouble());
        Assert.False(creado.GetProperty("esMedioTurno").GetBoolean());       // más de 3 h = turno
        Assert.Equal(JsonValueKind.Null, creado.GetProperty("importe").ValueKind);   // sin tarifa por hora todavía
        var id = creado.GetProperty("id").GetGuid();

        // Precio por hora del perfil (RR. HH.)
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/tarifas-hora/{categoria}", new { importePorHora = 20m })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await rrhh.PutAsJsonAsync($"/api/tarifas-hora/{categoria}", new { importePorHora = 20m })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await prof.PutAsJsonAsync($"/api/tarifas-hora/{categoria}", new { importePorHora = 99m })).StatusCode);

        // El profesional no puede aprobar; RR. HH. ve el pendiente y lo aprueba
        Assert.Equal(HttpStatusCode.Forbidden, (await prof.PostAsync($"/api/turnos-extra/{id}/aprobar", null)).StatusCode);
        var pendientes = (await rrhh.GetFromJsonAsync<List<JsonElement>>("/api/turnos-extra", AyudaSesion.Json))!;
        var fila = Assert.Single(pendientes, p => p.GetProperty("id").GetGuid() == id);
        Assert.Equal(JsonValueKind.Null, fila.GetProperty("importe").ValueKind);   // RR. HH. no ve importes
        var vistaAdmin = (await e.C.GetFromJsonAsync<List<JsonElement>>("/api/turnos-extra", AyudaSesion.Json))!;
        Assert.Equal(80m, Assert.Single(vistaAdmin, p => p.GetProperty("id").GetGuid() == id).GetProperty("importe").GetDecimal());   // 4 h × 20 €

        var aprobado = await Planif.LeerAsync<JsonElement>(await rrhh.PostAsync($"/api/turnos-extra/{id}/aprobar", null));
        Assert.Equal("Aprobado", aprobado.GetProperty("estado").GetString());
        Assert.Equal(HttpStatusCode.Conflict, (await rrhh.PostAsync($"/api/turnos-extra/{id}/aprobar", null)).StatusCode);   // ya resuelto

        // Aparece en «mis turnos» como hecho
        var mis = (await prof.GetFromJsonAsync<List<JsonElement>>($"/api/mis-turnos?desde={Dia(5)}&hasta={Dia(0)}", AyudaSesion.Json))!;
        var extra = Assert.Single(mis, t => t.GetProperty("turnoId").GetGuid() == id);
        Assert.True(extra.GetProperty("esExtra").GetBoolean());
        Assert.True(extra.GetProperty("realizado").GetBoolean());
        Assert.Equal(JsonValueKind.Null, extra.GetProperty("importe").ValueKind);   // los importes solo los ve el administrador general
    }

    [Fact]
    public async Task Hasta_tres_horas_es_medio_turno_y_el_rechazo_exige_motivo()
    {
        var (_, prof, rrhh, _) = await CasoAsync();
        var corto = await Planif.LeerAsync<JsonElement>(await Solicitar(prof, Dia(2), "15:00", "17:30"));
        Assert.True(corto.GetProperty("esMedioTurno").GetBoolean());
        var id = corto.GetProperty("id").GetGuid();

        Assert.Equal(HttpStatusCode.BadRequest, (await rrhh.PostAsJsonAsync($"/api/turnos-extra/{id}/rechazar", new { motivo = "no" })).StatusCode);
        var rechazado = await Planif.LeerAsync<JsonElement>(await rrhh.PostAsJsonAsync($"/api/turnos-extra/{id}/rechazar", new { motivo = "No estaba autorizado por coordinación" }));
        Assert.Equal("Rechazado", rechazado.GetProperty("estado").GetString());

        // Rechazado: no computa, pero el profesional lo ve con su motivo
        var mis = (await prof.GetFromJsonAsync<List<JsonElement>>($"/api/mis-turnos?desde={Dia(5)}&hasta={Dia(0)}", AyudaSesion.Json))!;
        var extra = Assert.Single(mis, t => t.GetProperty("turnoId").GetGuid() == id);
        Assert.False(extra.GetProperty("realizado").GetBoolean());
        Assert.Equal("Rechazado", extra.GetProperty("estadoExtra").GetString());
    }

    [Fact]
    public async Task No_se_admiten_turnos_extra_futuros_ni_que_se_solapen()
    {
        var (_, prof, _, _) = await CasoAsync();
        var manana = $"{DateTime.UtcNow.AddDays(2):yyyy-MM-dd}";
        Assert.Equal(HttpStatusCode.BadRequest, (await Solicitar(prof, manana, "10:00", "14:00")).StatusCode);   // aún no ha terminado

        Assert.Equal(HttpStatusCode.OK, (await Solicitar(prof, Dia(3), "10:00", "14:00")).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await Solicitar(prof, Dia(3), "12:00", "16:00")).StatusCode);    // solapa con otro extra
        Assert.Equal(HttpStatusCode.BadRequest, (await Solicitar(prof, Dia(60), "10:00", "14:00")).StatusCode);  // demasiado antiguo
    }

    [Fact]
    public async Task El_fichaje_sin_turno_genera_un_turno_extra_pendiente_al_salir()
    {
        var (e, prof, rrhh, _) = await CasoAsync();
        var ubicacion = new { latitud = 40.41683, longitud = -3.70379, precisionMetros = 10.0 };

        // Sin la marca de turno extra, ficha como siempre: no hay turno asignado
        Assert.Equal(HttpStatusCode.Conflict, (await prof.PostAsJsonAsync("/api/fichajes/entrada", ubicacion)).StatusCode);

        var entrada = await Planif.LeerAsync<JsonElement>(await prof.PostAsJsonAsync("/api/fichajes/entrada", new { ubicacion.latitud, ubicacion.longitud, ubicacion.precisionMetros, turnoExtra = true }));
        Assert.True(entrada.GetProperty("esTurnoExtra").GetBoolean());
        Assert.Equal(JsonValueKind.Null, entrada.GetProperty("asignacionId").ValueKind);

        // Salida inmediata (< 15 min): fichaje accidental, no genera turno
        var corta = await Planif.LeerAsync<JsonElement>(await prof.PostAsJsonAsync("/api/fichajes/salida", ubicacion));
        Assert.Equal("Cerrado", corta.GetProperty("estado").GetString());
        Assert.Empty((await prof.GetFromJsonAsync<List<JsonElement>>($"/api/mis-turnos-extra?desde={Dia(1)}&hasta={Dia(-1)}", AyudaSesion.Json))!);

        // Una jornada de 2 h de verdad: se retrasa la entrada en base de datos y se ficha la salida
        await Planif.LeerAsync<JsonElement>(await prof.PostAsJsonAsync("/api/fichajes/entrada", new { ubicacion.latitud, ubicacion.longitud, ubicacion.precisionMetros, turnoExtra = true }));
        using (var ambito = fabrica.Services.CreateScope())
        {
            var db = ambito.ServiceProvider.GetRequiredService<IAppDbContext>();
            await db.Fichajes.IgnoreQueryFilters().Where(f => f.Estado == MedicalHub.Domain.Horas.EstadoFichaje.EnCurso)
                .ExecuteUpdateAsync(s => s.SetProperty(f => f.InicioUtc, DateTimeOffset.UtcNow.AddHours(-2)));
        }
        Assert.Equal(HttpStatusCode.OK, (await prof.PostAsJsonAsync("/api/fichajes/salida", ubicacion)).StatusCode);

        var extras = (await prof.GetFromJsonAsync<List<JsonElement>>($"/api/mis-turnos-extra?desde={Dia(1)}&hasta={Dia(-1)}", AyudaSesion.Json))!;
        var extra = Assert.Single(extras);
        Assert.Equal("Fichaje", extra.GetProperty("origen").GetString());
        Assert.Equal("Pendiente", extra.GetProperty("estado").GetString());
        Assert.True(extra.GetProperty("esMedioTurno").GetBoolean());            // ≈ 2 h ≤ 3 h

        Assert.Single(await rrhh.GetFromJsonAsync<List<JsonElement>>("/api/turnos-extra", AyudaSesion.Json) ?? []);
        _ = e;
    }

    [Fact]
    public async Task Un_responsable_de_hospital_aprueba_solo_los_turnos_de_sus_centros()
    {
        var (e, prof, _, _) = await CasoAsync();
        var creado = await Planif.LeerAsync<JsonElement>(await Solicitar(prof, Dia(2), "15:00", "19:00"));
        var id = creado.GetProperty("id").GetGuid();

        var (usuario, hospital) = await e.UsuarioAsync("ResponsableHospital");
        // Sin centros asignados no ve nada ni puede resolver
        Assert.Empty((await hospital.GetFromJsonAsync<List<JsonElement>>("/api/turnos-extra", AyudaSesion.Json))!);
        Assert.Equal(HttpStatusCode.NotFound, (await hospital.PostAsync($"/api/turnos-extra/{id}/aprobar", null)).StatusCode);

        var r = await e.C.PutAsJsonAsync($"/api/centros/{e.Centro}/responsables", new { usuariosIds = new[] { usuario.Id } });
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        Assert.Single(await hospital.GetFromJsonAsync<List<JsonElement>>("/api/turnos-extra", AyudaSesion.Json) ?? []);
        Assert.Equal(HttpStatusCode.OK, (await hospital.PostAsync($"/api/turnos-extra/{id}/aprobar", null)).StatusCode);
    }
}
