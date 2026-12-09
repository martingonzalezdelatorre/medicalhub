using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace MedicalHub.Api.IntegrationTests;

[Collection(ColeccionApi.Nombre)]
public class FichaYPortalTests(FabricaApi fabrica)
{
    [Fact]
    public async Task La_ficha_guarda_los_datos_laborales_y_la_baja_impide_asignar()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var cat = e.Adjunto;
        var solicitud = Planif.Profesional(cat, competencias: [new { competenciaId = e.Competencia, vigenteHasta = (string?)null }], servicios: [e.Servicio]);
        var id = await Planif.CrearProfesionalAsync(e.C, solicitud);

        var ficha = JsonSerializer.SerializeToElement(solicitud, AyudaSesion.Json);
        var cuerpo = new Dictionary<string, object?>();
        foreach (var p in ficha.EnumerateObject()) cuerpo[p.Name] = p.Value;
        cuerpo["fechaIncorporacion"] = "2024-09-01";
        cuerpo["situacion"] = "DeBaja";
        cuerpo["tipoContrato"] = "Plantilla";
        cuerpo["jornadaHorasSemana"] = 37.5;
        cuerpo["horasObjetivoMes"] = 150;
        cuerpo["observaciones"] = "Prueba";
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/profesionales/{id}", cuerpo)).StatusCode);

        var leida = await e.C.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}", AyudaSesion.Json);
        Assert.Equal("2024-09-01", leida.GetProperty("fechaIncorporacion").GetString());
        Assert.Equal("DeBaja", leida.GetProperty("situacion").GetString());
        Assert.Equal("Plantilla", leida.GetProperty("tipoContrato").GetString());
        Assert.Equal(150, leida.GetProperty("horasObjetivoMes").GetInt32());

        var elegibles = await e.C.GetFromJsonAsync<List<JsonElement>>($"/api/servicios/{e.Servicio}/profesionales-elegibles?fecha=2026-12-14&incluirNoElegibles=true", AyudaSesion.Json);
        var mio = elegibles!.Single(x => x.GetProperty("profesionalId").GetGuid() == id);
        Assert.False(mio.GetProperty("elegible").GetBoolean());
    }

    [Fact]
    public async Task El_tipo_de_turno_admite_naturaleza_color_y_descanso()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var r = await e.C.PostAsJsonAsync($"/api/servicios/{e.Servicio}/tipos-turno", new
        {
            nombre = "Guardia 24h", horaInicio = "08:00", horaFin = "08:00", esGuardia = false,
            naturaleza = "GuardiaLocalizada", color = "#0b6e8a", descansoMinutos = 60, diasSemana = 31
        });
        var tipo = await Planif.LeerAsync<JsonElement>(r, HttpStatusCode.Created);
        Assert.Equal("GuardiaLocalizada", tipo.GetProperty("naturaleza").GetString());
        Assert.True(tipo.GetProperty("esGuardia").GetBoolean());
        Assert.Equal("#0B6E8A", tipo.GetProperty("color").GetString());
        Assert.Equal(23, tipo.GetProperty("duracionComputableHoras").GetDouble());
        Assert.Equal(31, tipo.GetProperty("diasSemana").GetInt32());

        var mala = await e.C.PostAsJsonAsync($"/api/servicios/{e.Servicio}/tipos-turno", new
        {
            nombre = "Mal color", horaInicio = "08:00", horaFin = "15:00", esGuardia = false, color = "azul"
        });
        Assert.Equal(HttpStatusCode.UnprocessableEntity, mala.StatusCode);
    }

    [Fact]
    public async Task El_rol_de_solo_lectura_consulta_pero_no_modifica()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var cuadrante = await e.CuadranteAsync();
        var (_, lector) = await e.UsuarioAsync("SoloLectura");

        Assert.Equal(HttpStatusCode.OK, (await lector.GetAsync("/api/cuadrantes")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await lector.GetAsync($"/api/cuadrantes/{cuadrante.Id}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await lector.PostAsync($"/api/cuadrantes/{cuadrante.Id}/publicar", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await lector.PostAsJsonAsync("/api/cuadrantes", new { servicioId = e.Servicio, nombre = "x", desde = "2026-12-01", hasta = "2026-12-07" })).StatusCode);
    }

    [Fact]
    public async Task El_registro_de_actividad_solo_lo_consulta_el_administrador_general()
    {
        var e = await Escenario.CrearAsync(fabrica);
        await e.CuadranteAsync();
        var registros = await e.C.GetFromJsonAsync<List<JsonElement>>("/api/auditoria", AyudaSesion.Json);
        Assert.NotEmpty(registros!);

        var (_, coordinador) = await e.UsuarioAsync("CoordinadorMedico");
        Assert.Equal(HttpStatusCode.Forbidden, (await coordinador.GetAsync("/api/auditoria")).StatusCode);
    }

    [Fact]
    public async Task El_responsable_de_planificacion_solo_ve_los_hospitales_asignados()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var otroCentro = await Planif.CrearCentroAsync(e.C);
        var otroServicio = await Planif.CrearServicioAsync(e.C, otroCentro);
        var (usuario, coordinador) = await e.UsuarioAsync("CoordinadorMedico");

        // Sin hospitales asignados ve toda la sociedad.
        var antes = await coordinador.GetFromJsonAsync<List<JsonElement>>("/api/centros", AyudaSesion.Json);
        Assert.True(antes!.Count >= 2);

        var r = await e.C.PutAsJsonAsync($"/api/centros/{e.Centro}/responsables", new { usuariosIds = new[] { usuario.Id } });
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);

        var centros = await coordinador.GetFromJsonAsync<List<JsonElement>>("/api/centros", AyudaSesion.Json);
        Assert.Single(centros!);
        Assert.Equal(e.Centro, centros![0].GetProperty("id").GetGuid());
        var servicios = await coordinador.GetFromJsonAsync<List<JsonElement>>("/api/servicios", AyudaSesion.Json);
        Assert.DoesNotContain(servicios!, x => x.GetProperty("id").GetGuid() == otroServicio);
        Assert.Equal(HttpStatusCode.NotFound, (await coordinador.GetAsync($"/api/servicios/{otroServicio}")).StatusCode);
    }

    [Fact]
    public async Task La_carga_inicial_crea_las_filas_correctas_y_devuelve_los_errores()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var nombreCategoria = (await e.C.GetFromJsonAsync<List<JsonElement>>("/api/categorias-profesionales", AyudaSesion.Json))!
            .First(c => c.GetProperty("id").GetGuid() == e.Adjunto).GetProperty("nombre").GetString();
        var r = await e.C.PostAsJsonAsync("/api/profesionales/importar", new
        {
            filas = new object[]
            {
                new { nombre = "Ana", apellidos = "Ruiz", categoria = nombreCategoria?.ToUpperInvariant(), email = "ana@x.es" },
                new { nombre = "", apellidos = "Sin nombre", categoria = nombreCategoria },
                new { nombre = "Luis", apellidos = "Gil", categoria = "Inexistente" },
            }
        });
        var res = await Planif.LeerAsync<JsonElement>(r);
        Assert.Equal(1, res.GetProperty("creados").GetInt32());
        Assert.Equal(2, res.GetProperty("errores").GetArrayLength());
    }

    [Fact]
    public async Task El_dni_se_valida_y_solo_lo_ve_el_administrador_general()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var solicitud = Planif.Profesional(e.Adjunto, servicios: [e.Servicio]);
        var id = await Planif.CrearProfesionalAsync(e.C, solicitud);
        var ficha = JsonSerializer.SerializeToElement(solicitud, AyudaSesion.Json);
        Dictionary<string, object?> Cuerpo(string doc)
        {
            var c = new Dictionary<string, object?>();
            foreach (var p in ficha.EnumerateObject()) c[p.Name] = p.Value;
            c["documento"] = doc;
            return c;
        }
        Assert.Equal(HttpStatusCode.UnprocessableEntity, (await e.C.PutAsJsonAsync($"/api/profesionales/{id}", Cuerpo("12345678A"))).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/profesionales/{id}", Cuerpo("12345678-z"))).StatusCode);
        var admin = await e.C.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}", AyudaSesion.Json);
        Assert.Equal("12345678Z", admin.GetProperty("documento").GetString());
        var (_, coord) = await e.UsuarioAsync("CoordinadorMedico");
        var visto = await coord.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}", AyudaSesion.Json);
        Assert.Equal(JsonValueKind.Null, visto.GetProperty("documento").ValueKind);
    }

    [Fact]
    public async Task El_saldo_de_vacaciones_descuenta_lo_aprobado_y_lo_pendiente()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var id = await e.ProfesionalAsync();
        var saldo = await e.C.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}/saldo-ausencias?anio=2027", AyudaSesion.Json);
        Assert.Equal(22, saldo.GetProperty("diasVacacionesAnio").GetInt32());
        Assert.Equal(22, saldo.GetProperty("vacacionesRestantes").GetInt32());
    }
}
