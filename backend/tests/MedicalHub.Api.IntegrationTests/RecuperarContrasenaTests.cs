using System.Net;
using System.Net.Http.Json;
using MedicalHub.Application.Comun;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace MedicalHub.Api.IntegrationTests;

[Collection(ColeccionApi.Nombre)]
public class RecuperarContrasenaTests(FabricaApi fabrica)
{
    private const string NuevaContrasena = "Otra-Contrasena-Nueva-2027!";

    private static Task<HttpResponseMessage> Pedir(HttpClient http, string email)
        => http.PostAsJsonAsync("/api/autenticacion/olvide-contrasena", new { email });

    private static Task<HttpResponseMessage> Restablecer(HttpClient http, string? token, string contrasena = NuevaContrasena)
        => http.PostAsJsonAsync("/api/autenticacion/restablecer-contrasena", new { token, contrasenaNueva = contrasena });

    [Fact]
    public async Task Recorrido_completo_el_enlace_cambia_la_contrasena_y_cierra_las_sesiones()
    {
        var (_, email, antigua, admin) = await Ayudas.CrearSociedadAsync(fabrica);
        var http = fabrica.CreateClient();

        Assert.Equal(HttpStatusCode.NoContent, (await Pedir(http, email)).StatusCode);
        var correos = fabrica.Correo.Para(email);
        var correo = Assert.Single(correos);
        Assert.Contains("http://localhost:8080/#/restablecer?token=", correo.Cuerpo);
        var token = fabrica.Correo.UltimoToken(email)!;

        Assert.Equal(HttpStatusCode.NoContent, (await Restablecer(http, token)).StatusCode);

        // La contraseña antigua ya no sirve, la nueva sí, y las sesiones abiertas se han cerrado
        Assert.Equal(HttpStatusCode.Unauthorized, (await AyudaSesion.LoginCrudoAsync(http, email, antigua)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await AyudaSesion.LoginCrudoAsync(http, email, NuevaContrasena)).StatusCode);
        Assert.Equal(HttpStatusCode.Unauthorized,
            (await http.PostAsJsonAsync("/api/autenticacion/refrescar", new { tokenRefresco = admin.Sesion.TokenRefresco })).StatusCode);

        // Aviso de cambio al propietario de la cuenta
        Assert.Equal(2, fabrica.Correo.Para(email).Count);

        // El enlace es de un solo uso
        Assert.Equal(HttpStatusCode.BadRequest, (await Restablecer(http, token, "Y-otra-mas-distinta-2028!")).StatusCode);
    }

    [Fact]
    public async Task La_respuesta_es_la_misma_para_un_correo_inexistente_y_no_se_envia_nada()
    {
        var http = fabrica.CreateClient();
        var inexistente = $"nadie-{Guid.NewGuid():N}@no-existe.test";

        var r = await Pedir(http, inexistente);

        Assert.Equal(HttpStatusCode.NoContent, r.StatusCode);
        Assert.Empty(fabrica.Correo.Para(inexistente));
        Assert.Equal(HttpStatusCode.NoContent, (await Pedir(http, "esto-no-es-un-correo")).StatusCode);
    }

    [Fact]
    public async Task Un_token_inventado_o_vacio_es_rechazado_con_400()
    {
        var http = fabrica.CreateClient();
        Assert.Equal(HttpStatusCode.BadRequest, (await Restablecer(http, "inventado-123")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await Restablecer(http, "")).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await Restablecer(http, null)).StatusCode);
    }

    [Fact]
    public async Task Una_contrasena_rechazada_por_la_politica_no_gasta_el_enlace()
    {
        var (_, email, _, _) = await Ayudas.CrearSociedadAsync(fabrica);
        var http = fabrica.CreateClient();
        await Pedir(http, email);
        var token = fabrica.Correo.UltimoToken(email)!;

        Assert.Equal(HttpStatusCode.BadRequest, (await Restablecer(http, token, "corta")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await Restablecer(http, token)).StatusCode);
    }

    [Fact]
    public async Task Un_enlace_nuevo_invalida_el_anterior()
    {
        var (_, email, _, _) = await Ayudas.CrearSociedadAsync(fabrica);
        var http = fabrica.CreateClient();
        await Pedir(http, email);
        var primero = fabrica.Correo.UltimoToken(email)!;
        await Pedir(http, email);
        var segundo = fabrica.Correo.UltimoToken(email)!;
        Assert.NotEqual(primero, segundo);

        Assert.Equal(HttpStatusCode.BadRequest, (await Restablecer(http, primero)).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await Restablecer(http, segundo)).StatusCode);
    }

    [Fact]
    public async Task Un_enlace_caducado_es_rechazado()
    {
        var (_, email, _, _) = await Ayudas.CrearSociedadAsync(fabrica);
        var http = fabrica.CreateClient();
        await Pedir(http, email);
        var token = fabrica.Correo.UltimoToken(email)!;

        using (var ambito = fabrica.Services.CreateScope())
        {
            var db = ambito.ServiceProvider.GetRequiredService<IAppDbContext>();
            var pasado = DateTimeOffset.UtcNow.AddMinutes(-1);
            await db.TokensRestablecimiento.ExecuteUpdateAsync(u => u.SetProperty(t => t.Expira, pasado));
        }

        Assert.Equal(HttpStatusCode.BadRequest, (await Restablecer(http, token)).StatusCode);
    }

    [Fact]
    public async Task Restablecer_levanta_el_bloqueo_por_intentos_fallidos()
    {
        var (_, email, _, _) = await Ayudas.CrearSociedadAsync(fabrica);
        var http = fabrica.CreateClient();
        for (var i = 0; i < 5; i++) await AyudaSesion.LoginCrudoAsync(http, email, "Mala-contrasena-1!");
        Assert.Equal(HttpStatusCode.Unauthorized, (await AyudaSesion.LoginCrudoAsync(http, email, NuevaContrasena)).StatusCode);

        await Pedir(http, email);
        Assert.Equal(HttpStatusCode.NoContent, (await Restablecer(http, fabrica.Correo.UltimoToken(email))).StatusCode);

        Assert.Equal(HttpStatusCode.OK, (await AyudaSesion.LoginCrudoAsync(http, email, NuevaContrasena)).StatusCode);
    }

    [Fact]
    public async Task Restablecer_no_salta_el_segundo_factor()
    {
        var (_, email, _, admin) = await Ayudas.CrearSociedadAsync(fabrica);
        await admin.ActivarMfaAsync(fabrica.CreateClient());
        var http = fabrica.CreateClient();

        await Pedir(http, email);
        Assert.Equal(HttpStatusCode.NoContent, (await Restablecer(http, fabrica.Correo.UltimoToken(email))).StatusCode);

        var sinCodigo = await AyudaSesion.LoginCrudoAsync(http, email, NuevaContrasena);
        Assert.Equal(HttpStatusCode.Unauthorized, sinCodigo.StatusCode);
        Assert.Equal("mfa_requerido", await AyudaSesion.CodigoErrorAsync(sinCodigo));
        await admin.RelanzarLoginAsync(http, email, NuevaContrasena); // con el código de su app sí entra
    }

    [Fact]
    public async Task Hay_un_maximo_de_correos_por_cuenta_y_hora()
    {
        var (_, email, _, _) = await Ayudas.CrearSociedadAsync(fabrica);
        var http = fabrica.CreateClient();

        for (var i = 0; i < 6; i++) Assert.Equal(HttpStatusCode.NoContent, (await Pedir(http, email)).StatusCode);

        Assert.Equal(new OpcionesSeguridad().MaxRestablecimientosPorHora, fabrica.Correo.Para(email).Count);
    }
}
