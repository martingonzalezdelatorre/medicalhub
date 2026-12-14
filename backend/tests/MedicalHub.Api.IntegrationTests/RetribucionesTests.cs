using System.Net;
using System.Net.Http.Json;
using System.Text.Json;

namespace MedicalHub.Api.IntegrationTests;

[Collection(ColeccionApi.Nombre)]
public class RetribucionesTests(FabricaApi fabrica)
{
    private static string Dia(int atras) => $"{DateTime.UtcNow.AddDays(-atras):yyyy-MM-dd}";
    private static string Periodo() => $"desde={Dia(10)}&hasta={Dia(0)}";

    private static async Task PonerGrupoAsync(HttpClient c, Guid categoria, string? grupo)
    {
        var lista = await c.GetFromJsonAsync<JsonElement>("/api/categorias-profesionales", AyudaSesion.Json);
        var nombre = lista.EnumerateArray().Single(x => x.GetProperty("id").GetGuid() == categoria).GetProperty("nombre").GetString();
        Assert.Equal(HttpStatusCode.OK, (await c.PutAsJsonAsync($"/api/categorias-profesionales/{categoria}", new { nombre, descripcion = (string?)null, grupo })).StatusCode);
    }

    private static async Task<Guid> CategoriaAsync(HttpClient c, string nombre, string? grupo)
        => (await Planif.LeerAsync<IdDto>(await c.PostAsJsonAsync("/api/categorias-profesionales", new { nombre = Planif.Unico(nombre), descripcion = (string?)null, grupo }),
            HttpStatusCode.Created)).Id;

    private static JsonElement Bloque(JsonElement informe, string nombre)
        => informe.GetProperty("bloques").EnumerateArray().Single(b => b.GetProperty("nombre").GetString() == nombre);

    private static JsonElement Grupo(JsonElement bloque, string nombre)
        => bloque.GetProperty("grupos").EnumerateArray().Single(g => g.GetProperty("nombre").GetString() == nombre);

    private static IEnumerable<string> Nombres(JsonElement fuente, string propiedad)
        => fuente.GetProperty(propiedad).EnumerateArray().Select(x => x.GetProperty("nombre").GetString()!);

    private static JsonElement Fila(JsonElement informe, string nombre)
        => informe.GetProperty("bloques").EnumerateArray().SelectMany(b => b.GetProperty("grupos").EnumerateArray())
            .SelectMany(g => g.GetProperty("filas").EnumerateArray()).Single(f => f.GetProperty("profesional").GetString()!.StartsWith(nombre + " "));

    private static decimal? Valor(JsonElement fila, string propiedad)
        => fila.GetProperty(propiedad) is { ValueKind: not JsonValueKind.Null } v ? v.GetDecimal() : null;

    /// <summary>
    /// Médicos = Adjunto, enfermeras = Residente, celadores y una categoría sin grupo. Tarifa de Mañana: 300 € para Adjunto; el Residente no tiene.
    /// Autónomos: Ana (médica, un turno), Rosa (enfermera, un turno sin tarifa), Carla (celadora) y Tomás (sin grupo).
    /// Contratados: Luis (médico, 4.000 € y un turno), Hugo (médico, sin salario), Marta (enfermera, 2.500,50 €) y Pepe (celador, 1.800 €).
    /// Sin clasificar: Sara (médica, un turno).
    /// </summary>
    private async Task<Escenario> CasoAsync()
    {
        var e = await Escenario.CrearAsync(fabrica);
        await PonerGrupoAsync(e.C, e.Adjunto, "Medico");
        await PonerGrupoAsync(e.C, e.Residente, "Enfermeria");
        var celador = await CategoriaAsync(e.C, "Celador", "Celador");
        var tecnico = await CategoriaAsync(e.C, "Tecnico", null);
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/servicios/{e.Servicio}/tarifas", new
        {
            tarifas = new[] { new { tipoTurnoId = e.Manana, categoriaProfesionalId = e.Adjunto, importe = 300m } }
        })).StatusCode);
        await e.GenerarTurnosAsync(Dia(10), Dia(4));

        object[] competencias = [new { competenciaId = e.Competencia, vigenteHasta = (string?)null }];
        Task<Guid> Crear(Guid categoria, string nombre, string? regimen, decimal? salario = null)
            => Planif.CrearProfesionalAsync(e.C, Planif.Profesional(categoria, null, competencias, [e.Servicio], nombre: nombre, regimen: regimen, salario: salario));
        var ana = await Crear(e.Adjunto, "Ana", "Autonomo");
        var rosa = await Crear(e.Residente, "Rosa", "Autonomo");
        await Crear(celador, "Carla", "Autonomo");
        await Crear(tecnico, "Tomas", "Autonomo");
        var luis = await Crear(e.Adjunto, "Luis", "Contratado", 4000m);
        await Crear(e.Adjunto, "Hugo", "Contratado");
        await Crear(e.Residente, "Marta", "Contratado", 2500.50m);
        await Crear(celador, "Pepe", "Contratado", 1800m);
        var sara = await Crear(e.Adjunto, "Sara", null);

        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(10), e.Manana), ana);
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(9), e.Manana), rosa);
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(8), e.Manana), luis);
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(7), e.Manana), sara);
        return e;
    }

    [Fact]
    public async Task Salen_primero_los_autonomos_y_despues_los_contratados_y_en_cada_bloque_medicos_enfermeras_y_celadores()
    {
        var e = await CasoAsync();
        var informe = await e.C.GetFromJsonAsync<JsonElement>($"/api/informes/retribuciones?{Periodo()}", AyudaSesion.Json);

        Assert.Equal(["Autónomos", "Contratados", "Sin clasificar"], Nombres(informe, "bloques"));
        Assert.Equal(["Médicos", "Enfermeras", "Celadores", "Otros"], Nombres(Bloque(informe, "Autónomos"), "grupos"));
        Assert.Equal(["Médicos", "Enfermeras", "Celadores"], Nombres(Bloque(informe, "Contratados"), "grupos"));
        Assert.Equal(["Médicos"], Nombres(Bloque(informe, "Sin clasificar"), "grupos"));

        var medicosContratados = Grupo(Bloque(informe, "Contratados"), "Médicos").GetProperty("filas").EnumerateArray()
            .Select(f => f.GetProperty("profesional").GetString()!.Split(' ')[0]).Order().ToList();
        Assert.Equal(["Hugo", "Luis"], medicosContratados);
    }

    [Fact]
    public async Task Los_autonomos_cobran_por_turnos_y_los_contratados_por_su_salario_sin_valorar_sus_turnos()
    {
        var e = await CasoAsync();
        var informe = await e.C.GetFromJsonAsync<JsonElement>($"/api/informes/retribuciones?{Periodo()}", AyudaSesion.Json);

        var ana = Fila(informe, "Ana");                                          // autónoma: 1 turno de 7 h a 300 €
        Assert.Equal(1, ana.GetProperty("turnos").GetInt32());
        Assert.Equal(420, ana.GetProperty("minutos").GetInt32());
        Assert.Equal(300m, Valor(ana, "importeTurnos"));
        Assert.Null(Valor(ana, "salarioMensual"));
        Assert.Equal(300m, Valor(ana, "total"));

        var rosa = Fila(informe, "Rosa");                                        // autónoma sin tarifa: 0 € y aviso
        Assert.Equal(0m, Valor(rosa, "importeTurnos"));
        Assert.Equal(1, rosa.GetProperty("sinTarifa").GetInt32());

        var carla = Fila(informe, "Carla");                                      // autónoma sin turnos: aparece igualmente
        Assert.Equal(0, carla.GetProperty("turnos").GetInt32());
        Assert.Equal(0m, Valor(carla, "total"));

        var luis = Fila(informe, "Luis");                                        // contratado con un turno: se cuentan las horas pero no se valoran
        Assert.Equal(1, luis.GetProperty("turnos").GetInt32());
        Assert.Equal(420, luis.GetProperty("minutos").GetInt32());
        Assert.Null(Valor(luis, "importeTurnos"));
        Assert.Equal(4000m, Valor(luis, "salarioMensual"));
        Assert.Equal(4000m, Valor(luis, "total"));
        Assert.Equal(0, luis.GetProperty("sinTarifa").GetInt32());               // los contratados no necesitan tarifa por turno

        Assert.Equal(2500.50m, Valor(Fila(informe, "Marta"), "salarioMensual"));
        Assert.Null(Valor(Fila(informe, "Hugo"), "salarioMensual"));             // contratado sin salario informado
        Assert.Null(Valor(Fila(informe, "Hugo"), "total"));

        var sara = Fila(informe, "Sara");                                        // sin clasificar: sin importes
        Assert.Equal(420, sara.GetProperty("minutos").GetInt32());
        Assert.Null(Valor(sara, "importeTurnos"));
        Assert.Null(Valor(sara, "salarioMensual"));
        Assert.Null(Valor(sara, "total"));
    }

    [Fact]
    public async Task Los_totales_de_cada_bloque_y_el_total_general_cuadran()
    {
        var e = await CasoAsync();
        var informe = await e.C.GetFromJsonAsync<JsonElement>($"/api/informes/retribuciones?{Periodo()}", AyudaSesion.Json);

        var autonomos = Bloque(informe, "Autónomos").GetProperty("totales");
        Assert.Equal(4, autonomos.GetProperty("profesionales").GetInt32());
        Assert.Equal(2, autonomos.GetProperty("turnos").GetInt32());
        Assert.Equal(840, autonomos.GetProperty("minutos").GetInt32());
        Assert.Equal(300m, autonomos.GetProperty("importeTurnos").GetDecimal());
        Assert.Equal(0m, autonomos.GetProperty("salarios").GetDecimal());
        Assert.Equal(1, autonomos.GetProperty("sinTarifa").GetInt32());
        Assert.Equal(0, autonomos.GetProperty("sinSalario").GetInt32());

        var contratados = Bloque(informe, "Contratados").GetProperty("totales");
        Assert.Equal(4, contratados.GetProperty("profesionales").GetInt32());
        Assert.Equal(420, contratados.GetProperty("minutos").GetInt32());
        Assert.Equal(0m, contratados.GetProperty("importeTurnos").GetDecimal());
        Assert.Equal(4000m + 2500.50m + 1800m, contratados.GetProperty("salarios").GetDecimal());
        Assert.Equal(1, contratados.GetProperty("sinSalario").GetInt32());       // Hugo
        Assert.Equal(8300.50m, contratados.GetProperty("total").GetDecimal());

        var medicosContratados = Grupo(Bloque(informe, "Contratados"), "Médicos").GetProperty("totales");
        Assert.Equal(2, medicosContratados.GetProperty("profesionales").GetInt32());
        Assert.Equal(4000m, medicosContratados.GetProperty("salarios").GetDecimal());

        var total = informe.GetProperty("total");
        Assert.Equal(9, total.GetProperty("profesionales").GetInt32());
        Assert.Equal(4, total.GetProperty("turnos").GetInt32());
        Assert.Equal(1680, total.GetProperty("minutos").GetInt32());                  // 4 turnos de 7 h
        Assert.Equal(8600.50m, total.GetProperty("total").GetDecimal());
        Assert.Equal(1, total.GetProperty("sinTarifa").GetInt32());
        Assert.Equal(1, total.GetProperty("sinSalario").GetInt32());
    }

    [Fact]
    public async Task Los_turnos_extra_aprobados_se_valoran_a_su_precio_por_hora_tanto_en_autonomos_como_en_contratados()
    {
        var e = await CasoAsync();
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/tarifas-hora/{e.Adjunto}", new { importePorHora = 20m })).StatusCode);
        object[] competencias = [new { competenciaId = e.Competencia, vigenteHasta = (string?)null }];
        var (uBerta, cBerta) = await e.UsuarioAsync("ProfesionalSanitario");
        var (uCarlos, cCarlos) = await e.UsuarioAsync("ProfesionalSanitario");
        await Planif.CrearProfesionalAsync(e.C, Planif.Profesional(e.Adjunto, null, competencias, [e.Servicio], usuarioId: uBerta.Id, nombre: "Berta",
            regimen: "Contratado", salario: 3000m));
        await Planif.CrearProfesionalAsync(e.C, Planif.Profesional(e.Adjunto, null, competencias, [e.Servicio], usuarioId: uCarlos.Id, nombre: "Carlos",
            regimen: "Autonomo"));

        async Task<Guid> Solicitar(HttpClient cliente, string fecha)
            => (await Planif.LeerAsync<JsonElement>(await cliente.PostAsJsonAsync("/api/turnos-extra",
                new { fecha, inicio = "15:00", fin = "19:00", motivo = "Me quedé" }))).GetProperty("id").GetGuid();
        foreach (var id in new[] { await Solicitar(cBerta, Dia(2)), await Solicitar(cCarlos, Dia(2)) })       // 4 h × 20 € = 80 € cada uno
            Assert.Equal(HttpStatusCode.OK, (await e.C.PostAsync($"/api/turnos-extra/{id}/aprobar", null)).StatusCode);
        await Solicitar(cBerta, Dia(1));                                                                         // pendiente: no cuenta

        var informe = await e.C.GetFromJsonAsync<JsonElement>($"/api/informes/retribuciones?{Periodo()}", AyudaSesion.Json);
        var berta = Fila(informe, "Berta");
        Assert.Null(Valor(berta, "importeTurnos"));
        Assert.Equal(80m, Valor(berta, "importeTurnosExtra"));
        Assert.Equal(3000m, Valor(berta, "salarioMensual"));
        Assert.Equal(3080m, Valor(berta, "total"));
        Assert.Equal(240, berta.GetProperty("minutos").GetInt32());

        var carlos = Fila(informe, "Carlos");
        Assert.Equal(0m, Valor(carlos, "importeTurnos"));
        Assert.Equal(80m, Valor(carlos, "importeTurnosExtra"));
        Assert.Equal(80m, Valor(carlos, "total"));

        // Sin precio por hora el turno extra cuenta 0 € y se avisa
        Assert.Equal(HttpStatusCode.NoContent, (await e.C.DeleteAsync($"/api/tarifas-hora/{e.Adjunto}")).StatusCode);
        var sinPrecio = await e.C.GetFromJsonAsync<JsonElement>($"/api/informes/retribuciones?{Periodo()}", AyudaSesion.Json);
        Assert.Equal(0m, Valor(Fila(sinPrecio, "Berta"), "importeTurnosExtra"));
        Assert.Equal(1, Fila(sinPrecio, "Berta").GetProperty("sinTarifa").GetInt32());
    }

    [Fact]
    public async Task Solo_el_administrador_general_ve_el_informe_y_se_valida_el_periodo_y_la_sociedad()
    {
        var e = await CasoAsync();
        foreach (var rol in new[] { "CoordinadorMedico", "ResponsableCentro", "SoloLectura", "RecursosHumanos", "ResponsableHospital", "ProfesionalSanitario" })
        {
            var (_, cliente) = await e.UsuarioAsync(rol);
            Assert.Equal(HttpStatusCode.Forbidden, (await cliente.GetAsync($"/api/informes/retribuciones?{Periodo()}")).StatusCode);
        }
        Assert.Equal(HttpStatusCode.Unauthorized, (await fabrica.CreateClient().GetAsync($"/api/informes/retribuciones?{Periodo()}")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await e.C.GetAsync($"/api/informes/retribuciones?desde={Dia(0)}&hasta={Dia(10)}")).StatusCode);

        var otra = await Escenario.CrearAsync(fabrica);
        Assert.Empty((await otra.C.GetFromJsonAsync<JsonElement>($"/api/informes/retribuciones?{Periodo()}", AyudaSesion.Json)).GetProperty("bloques").EnumerateArray());
    }

    [Fact]
    public async Task El_salario_solo_lo_ve_el_administrador_general_y_solo_lo_tiene_un_contratado()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var id = await Planif.CrearProfesionalAsync(e.C, Planif.Profesional(e.Adjunto, nombre: "Luis", regimen: "Contratado", salario: 3200.456m));

        var ficha = await e.C.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}", AyudaSesion.Json);
        Assert.Equal("Contratado", ficha.GetProperty("regimen").GetString());
        Assert.Equal(3200.46m, ficha.GetProperty("salarioBrutoMensual").GetDecimal());

        var (_, lectura) = await e.UsuarioAsync("SoloLectura");
        var vista = await lectura.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}", AyudaSesion.Json);
        Assert.Equal("Contratado", vista.GetProperty("regimen").GetString());
        Assert.Equal(JsonValueKind.Null, vista.GetProperty("salarioBrutoMensual").ValueKind);
        var lista = await lectura.GetFromJsonAsync<JsonElement>("/api/profesionales", AyudaSesion.Json);
        Assert.All(lista.EnumerateArray(), p => Assert.Equal(JsonValueKind.Null, p.GetProperty("salarioBrutoMensual").ValueKind));

        // Sin régimen o como autónomo no hay salario; tampoco valores absurdos
        foreach (var solicitud in new[]
                 {
                     Planif.Profesional(e.Adjunto, salario: 1000m),
                     Planif.Profesional(e.Adjunto, regimen: "Autonomo", salario: 1000m),
                     Planif.Profesional(e.Adjunto, regimen: "Contratado", salario: -1m),
                     Planif.Profesional(e.Adjunto, regimen: "Contratado", salario: 2_000_000m)
                 })
            Assert.Equal(HttpStatusCode.UnprocessableEntity, (await e.C.PostAsJsonAsync("/api/profesionales", solicitud)).StatusCode);

        // Con el régimen en la petición, un salario vacío lo borra; sin régimen, la ficha conserva el que tenía
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/profesionales/{id}", Planif.Profesional(e.Adjunto, nombre: "Luis"))).StatusCode);
        Assert.Equal(3200.46m, (await e.C.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}", AyudaSesion.Json)).GetProperty("salarioBrutoMensual").GetDecimal());
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/profesionales/{id}", Planif.Profesional(e.Adjunto, nombre: "Luis", regimen: "Contratado"))).StatusCode);
        Assert.Equal(JsonValueKind.Null, (await e.C.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}", AyudaSesion.Json)).GetProperty("salarioBrutoMensual").ValueKind);
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/profesionales/{id}", Planif.Profesional(e.Adjunto, nombre: "Luis", regimen: "Contratado", salario: 2800m))).StatusCode);

        // Pasar a autónomo borra el salario
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/profesionales/{id}", Planif.Profesional(e.Adjunto, nombre: "Luis", regimen: "Autonomo"))).StatusCode);
        var autonomo = await e.C.GetFromJsonAsync<JsonElement>($"/api/profesionales/{id}", AyudaSesion.Json);
        Assert.Equal("Autonomo", autonomo.GetProperty("regimen").GetString());
        Assert.Equal(JsonValueKind.Null, autonomo.GetProperty("salarioBrutoMensual").ValueKind);
    }

    [Fact]
    public async Task El_grupo_se_asigna_a_las_categorias_profesionales_y_no_a_otros_catalogos()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var enfermeria = await CategoriaAsync(e.C, "Enfermera", "Enfermeria");
        var lista = await e.C.GetFromJsonAsync<JsonElement>("/api/categorias-profesionales", AyudaSesion.Json);
        Assert.Equal("Enfermeria", lista.EnumerateArray().Single(c => c.GetProperty("id").GetGuid() == enfermeria).GetProperty("grupo").GetString());
        Assert.Equal(JsonValueKind.Null, lista.EnumerateArray().Single(c => c.GetProperty("id").GetGuid() == e.Adjunto).GetProperty("grupo").ValueKind);

        await PonerGrupoAsync(e.C, enfermeria, null);
        lista = await e.C.GetFromJsonAsync<JsonElement>("/api/categorias-profesionales", AyudaSesion.Json);
        Assert.Equal(JsonValueKind.Null, lista.EnumerateArray().Single(c => c.GetProperty("id").GetGuid() == enfermeria).GetProperty("grupo").ValueKind);

        Assert.Equal(HttpStatusCode.BadRequest, (await e.C.PostAsJsonAsync("/api/categorias-profesionales",
            new { nombre = Planif.Unico("Rara"), descripcion = (string?)null, grupo = "Pediatra" })).StatusCode);

        var competencia = await Planif.LeerAsync<JsonElement>(await e.C.PostAsJsonAsync("/api/competencias",
            new { nombre = Planif.Unico("Eco"), descripcion = (string?)null, grupo = "Medico" }), HttpStatusCode.Created);
        Assert.Equal(JsonValueKind.Null, competencia.GetProperty("grupo").ValueKind);
    }
}
