using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;

namespace MedicalHub.Api.IntegrationTests;

[Collection(ColeccionApi.Nombre)]
public class CostesTests(FabricaApi fabrica)
{
    private static string Dia(int atras) => $"{DateTime.UtcNow.AddDays(-atras):yyyy-MM-dd}";

    private sealed record Caso(Escenario E, Guid ServicioA, Guid ServicioB);

    /// <summary>
    /// Dos servicios del mismo hospital. A: Mañana (08–15, 7 h) a 300 € y Refuerzo (16–20, 4 h) a 100,01 € para Adjunto; el Residente no tiene tarifa.
    /// B: Mañana B (08–15) a 250 € para Adjunto. Precio por hora de Adjunto: 20 €.
    /// Ana (solo A), Luis (trabaja en A y en B) y Rosa (Residente, solo A, sin tarifa).
    /// </summary>
    private async Task<Caso> CasoAsync()
    {
        var e = await Escenario.CrearAsync(fabrica);
        var servicioB = await Planif.CrearServicioAsync(e.C, e.Centro, [e.Adjunto, e.Residente], [e.Competencia]);
        async Task<Guid> Tipo(Guid servicio, string nombre, string inicio, string fin)
            => (await Planif.LeerAsync<IdDto>(await e.C.PostAsJsonAsync($"/api/servicios/{servicio}/tipos-turno",
                new { nombre, horaInicio = inicio, horaFin = fin, esGuardia = false }), HttpStatusCode.Created)).Id;
        var refuerzo = await Tipo(e.Servicio, "Refuerzo", "16:00", "20:00");
        var mananaB = await Tipo(servicioB, "Mañana B", "08:00", "15:00");

        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/servicios/{e.Servicio}/requisitos", new
        {
            requisitos = new object[]
            {
                new { tipoTurnoId = e.Manana, numeroProfesionales = 4, categoriaProfesionalId = (Guid?)null },
                new { tipoTurnoId = refuerzo, numeroProfesionales = 2, categoriaProfesionalId = (Guid?)null }
            }
        })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/servicios/{servicioB}/requisitos", new
        {
            requisitos = new object[] { new { tipoTurnoId = mananaB, numeroProfesionales = 2, categoriaProfesionalId = (Guid?)null } }
        })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/servicios/{e.Servicio}/tarifas", new
        {
            tarifas = new[]
            {
                new { tipoTurnoId = e.Manana, categoriaProfesionalId = e.Adjunto, importe = 300m },
                new { tipoTurnoId = refuerzo, categoriaProfesionalId = e.Adjunto, importe = 100.01m }
            }
        })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/servicios/{servicioB}/tarifas", new
        {
            tarifas = new[] { new { tipoTurnoId = mananaB, categoriaProfesionalId = e.Adjunto, importe = 250m } }
        })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await e.C.PutAsJsonAsync($"/api/tarifas-hora/{e.Adjunto}", new { importePorHora = 20m })).StatusCode);

        await e.GenerarTurnosAsync(Dia(10), Dia(4));
        await e.GenerarTurnosAsync(Dia(10), Dia(4), servicioB);
        object[] competencias = [new { competenciaId = e.Competencia, vigenteHasta = (string?)null }];
        Task<Guid> Crear(Guid categoria, Guid[] servicios, string nombre)
            => Planif.CrearProfesionalAsync(e.C, Planif.Profesional(categoria, null, competencias, servicios, nombre: nombre));
        var ana = await Crear(e.Adjunto, [e.Servicio], "Ana");
        var luis = await Crear(e.Adjunto, [e.Servicio, servicioB], "Luis");
        var rosa = await Crear(e.Residente, [e.Servicio], "Rosa");

        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(10), e.Manana), ana);          // A: 300
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(9), refuerzo), ana);          // A: 100,01
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(8), e.Manana), luis);         // A: 300
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(5), mananaB), luis);          // B: 250
        await e.AsignarOkAsync(await e.NecesidadAsync(Dia(6), e.Manana), rosa);         // A: sin tarifa para Residente
        return new Caso(e, e.Servicio, servicioB);
    }

    private static string Periodo() => $"desde={Dia(10)}&hasta={Dia(0)}";

    [Fact]
    public async Task Los_costes_se_agrupan_por_servicio_y_el_profesional_de_varios_servicios_cuenta_una_vez_en_el_total()
    {
        var c = await CasoAsync();
        var informe = await c.E.C.GetFromJsonAsync<JsonElement>($"/api/informes/costes?{Periodo()}", AyudaSesion.Json);
        var filas = informe.GetProperty("filas").EnumerateArray().ToDictionary(f => f.GetProperty("servicioId").GetGuid());
        Assert.Equal(2, filas.Count);

        // Servicio A: Ana (7 h + 4 h), Luis (7 h) y Rosa (7 h, sin tarifa)
        var a = filas[c.ServicioA];
        Assert.Equal(3, a.GetProperty("profesionales").GetInt32());
        Assert.Equal(660 + 420 + 420, a.GetProperty("minutos").GetInt32());
        Assert.Equal(300m + 100.01m + 300m, a.GetProperty("costeTurnos").GetDecimal());
        Assert.Equal(0m, a.GetProperty("costeTurnosExtra").GetDecimal());
        Assert.Equal(1, a.GetProperty("sinTarifa").GetInt32());
        Assert.Equal(28.00m, a.GetProperty("costePorHora").GetDecimal());                    // 700,01 € / 25 h
        Assert.False(string.IsNullOrEmpty(a.GetProperty("centro").GetString()));

        // Servicio B: solo el turno de Luis
        var b = filas[c.ServicioB];
        Assert.Equal(1, b.GetProperty("profesionales").GetInt32());
        Assert.Equal(420, b.GetProperty("minutos").GetInt32());
        Assert.Equal(250m, b.GetProperty("costeTurnos").GetDecimal());
        Assert.Equal(0, b.GetProperty("sinTarifa").GetInt32());
        Assert.Equal(35.71m, b.GetProperty("costePorHora").GetDecimal());                    // 250 € / 7 h

        // Luis trabaja en A y en B: dos filas, pero un solo profesional en el total
        var total = informe.GetProperty("total");
        Assert.Equal(3, total.GetProperty("profesionales").GetInt32());
        Assert.Equal(1500 + 420, total.GetProperty("minutos").GetInt32());
        Assert.Equal(700.01m + 250m, total.GetProperty("costeTurnos").GetDecimal());
        Assert.Equal(1, total.GetProperty("sinTarifa").GetInt32());
        Assert.Equal(total.GetProperty("costeTurnos").GetDecimal() + total.GetProperty("costeTurnosExtra").GetDecimal(), total.GetProperty("costeTotal").GetDecimal());
    }

    [Fact]
    public async Task Los_turnos_extra_aprobados_se_valoran_a_su_precio_por_hora_en_su_servicio_y_los_pendientes_no_cuentan()
    {
        var c = await CasoAsync();
        var (usuario, cliente) = await c.E.UsuarioAsync("ProfesionalSanitario");
        await Planif.CrearProfesionalAsync(c.E.C, Planif.Profesional(c.E.Adjunto, null,
            [new { competenciaId = c.E.Competencia, vigenteHasta = (string?)null }], [c.ServicioA], usuarioId: usuario.Id, nombre: "Berta"));

        async Task<Guid> Solicitar(string fecha, string inicio, string fin)
            => (await Planif.LeerAsync<JsonElement>(await cliente.PostAsJsonAsync("/api/turnos-extra", new { fecha, inicio, fin, motivo = "Me quedé" }))).GetProperty("id").GetGuid();
        var aprobado = await Solicitar(Dia(2), "15:00", "19:00");     // 4 h × 20 € = 80 €
        await Solicitar(Dia(1), "10:00", "12:00");                     // pendiente: no cuenta
        Assert.Equal(HttpStatusCode.OK, (await c.E.C.PostAsync($"/api/turnos-extra/{aprobado}/aprobar", null)).StatusCode);

        var informe = await c.E.C.GetFromJsonAsync<JsonElement>($"/api/informes/costes?{Periodo()}", AyudaSesion.Json);
        var filas = informe.GetProperty("filas").EnumerateArray().ToDictionary(f => f.GetProperty("servicioId").GetGuid());
        var a = filas[c.ServicioA];
        Assert.Equal(4, a.GetProperty("profesionales").GetInt32());                            // Ana, Luis, Rosa y Berta, que solo tiene el turno extra
        Assert.Equal(1500 + 240, a.GetProperty("minutos").GetInt32());
        Assert.Equal(80m, a.GetProperty("costeTurnosExtra").GetDecimal());
        Assert.Equal(0m, filas[c.ServicioB].GetProperty("costeTurnosExtra").GetDecimal());     // el turno extra va a su servicio, no a otro
        Assert.Equal(80m, informe.GetProperty("total").GetProperty("costeTurnosExtra").GetDecimal());
        Assert.Equal(4, informe.GetProperty("total").GetProperty("profesionales").GetInt32());

        // Sin precio por hora para su perfil, el turno extra cuenta 0 € y se avisa
        Assert.Equal(HttpStatusCode.NoContent, (await c.E.C.DeleteAsync($"/api/tarifas-hora/{c.E.Adjunto}")).StatusCode);
        var sinPrecio = await c.E.C.GetFromJsonAsync<JsonElement>($"/api/informes/costes?{Periodo()}", AyudaSesion.Json);
        Assert.Equal(0m, sinPrecio.GetProperty("total").GetProperty("costeTurnosExtra").GetDecimal());
        Assert.Equal(2, sinPrecio.GetProperty("total").GetProperty("sinTarifa").GetInt32());     // el turno de Rosa + el turno extra
    }

    [Fact]
    public async Task Los_filtros_acotan_el_informe_y_otra_sociedad_no_ve_nada()
    {
        var c = await CasoAsync();
        var otroCentro = await c.E.C.GetFromJsonAsync<JsonElement>($"/api/informes/costes?{Periodo()}&centroId={Guid.NewGuid()}", AyudaSesion.Json);
        Assert.Empty(otroCentro.GetProperty("filas").EnumerateArray());
        Assert.Equal(0m, otroCentro.GetProperty("total").GetProperty("costeTotal").GetDecimal());

        var soloB = await c.E.C.GetFromJsonAsync<JsonElement>($"/api/informes/costes?{Periodo()}&servicioId={c.ServicioB}", AyudaSesion.Json);
        var filaB = Assert.Single(soloB.GetProperty("filas").EnumerateArray());
        Assert.Equal(c.ServicioB, filaB.GetProperty("servicioId").GetGuid());
        Assert.Equal(2, (await c.E.C.GetFromJsonAsync<JsonElement>($"/api/informes/costes?{Periodo()}&centroId={c.E.Centro}", AyudaSesion.Json))
            .GetProperty("filas").GetArrayLength());

        var soloUnDia = await c.E.C.GetFromJsonAsync<JsonElement>($"/api/informes/costes?desde={Dia(5)}&hasta={Dia(5)}", AyudaSesion.Json);
        var fila = Assert.Single(soloUnDia.GetProperty("filas").EnumerateArray());                  // solo el turno de Luis en B
        Assert.Equal(c.ServicioB, fila.GetProperty("servicioId").GetGuid());
        Assert.Equal(250m, fila.GetProperty("costeTurnos").GetDecimal());

        Assert.Equal(HttpStatusCode.BadRequest, (await c.E.C.GetAsync($"/api/informes/costes?desde={Dia(0)}&hasta={Dia(10)}")).StatusCode);

        var otra = await Escenario.CrearAsync(fabrica);
        Assert.Empty((await otra.C.GetFromJsonAsync<JsonElement>($"/api/informes/costes?{Periodo()}", AyudaSesion.Json)).GetProperty("filas").EnumerateArray());
    }

    [Fact]
    public async Task Los_costes_solo_los_ve_el_administrador_general_tambien_en_csv()
    {
        var c = await CasoAsync();
        foreach (var rol in new[] { "CoordinadorMedico", "ResponsableCentro", "SoloLectura", "RecursosHumanos", "ResponsableHospital", "ProfesionalSanitario" })
        {
            var (_, cliente) = await c.E.UsuarioAsync(rol);
            Assert.Equal(HttpStatusCode.Forbidden, (await cliente.GetAsync($"/api/informes/costes?{Periodo()}")).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await cliente.GetAsync($"/api/informes/costes.csv?{Periodo()}")).StatusCode);
        }
        Assert.Equal(HttpStatusCode.Unauthorized, (await fabrica.CreateClient().GetAsync($"/api/informes/costes?{Periodo()}")).StatusCode);

        var r = await c.E.C.GetAsync($"/api/informes/costes.csv?{Periodo()}");
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        var bytes = await r.Content.ReadAsByteArrayAsync();
        Assert.Equal([0xEF, 0xBB, 0xBF], bytes.Take(3).ToArray());
        var texto = Encoding.UTF8.GetString(bytes, 3, bytes.Length - 3);
        Assert.StartsWith("Centro;Servicio;Profesionales;Horas;Coste turnos;Coste turnos extra;Coste total;Coste por hora;Sin tarifa", texto);
        Assert.Contains(";3;25,00;700,01;0,00;700,01;28,00;1", texto);                             // servicio A: 1500 min = 25 h
        Assert.Contains(";1;7,00;250,00;0,00;250,00;35,71;0", texto);                              // servicio B
        Assert.Contains(";Total;3;32,00;950,01;0,00;950,01;29,69;1", texto);                       // 1920 min = 32 h (como en el CSV de cobertura, «Total» va en la columna Servicio)
    }
}
