using MedicalHub.Application.Comun;
using MedicalHub.Domain.Comun;
using MedicalHub.Domain.Identidad;
using MedicalHub.Domain.Seguridad;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;

namespace MedicalHub.Application.Identidad;

public sealed class AutenticacionServicio(
    IAppDbContext db,
    IHasherContrasena hasher,
    IEmisorTokens emisor,
    IServicioTotp totp,
    IProtectorSecretos protector,
    IContextoActual contexto,
    TimeProvider reloj,
    OpcionesSeguridad opciones,
    IEnviadorCorreo correo,
    OpcionesCorreo opcionesCorreo,
    ILogger<AutenticacionServicio> log)
{
    private const string MensajeCredenciales = "Credenciales no válidas o cuenta bloqueada temporalmente.";
    private string? _hashFicticio;

    // ───────────── Inicio de sesión ─────────────

    public async Task<RespuestaSesion> LoginAsync(SolicitudLogin s, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow();
        string email;
        try { email = Usuario.NormalizarEmail(s.Email); }
        catch (ExcepcionDominio) { throw await Fallo(null, s.Email, "Correo con formato no válido", ct); }

        // Búsqueda previa a la autenticación: no hay organización todavía, por eso se ignoran los filtros.
        var usuario = await db.Usuarios.IgnoreQueryFilters().FirstOrDefaultAsync(u => u.Email == email, ct);
        if (usuario is null)
        {
            // Igualar el coste temporal para no revelar si el correo existe.
            hasher.Verificar(HashFicticio(), s.Contrasena ?? "");
            throw await Fallo(null, email, "Usuario inexistente", ct);
        }

        var org = usuario.OrganizacionId is { } oid
            ? await db.Organizaciones.FirstOrDefaultAsync(o => o.Id == oid, ct) : null;

        if (!usuario.Activo || (usuario.OrganizacionId is not null && org is not { Activa: true }))
            throw await Fallo(usuario, email, "Cuenta o sociedad inactiva", ct);

        if (usuario.EstaBloqueado(ahora))
            throw await Fallo(usuario, email, "Cuenta bloqueada", ct, contarFallo: false);

        if (!hasher.Verificar(usuario.HashContrasena, s.Contrasena ?? ""))
            throw await Fallo(usuario, email, "Contraseña incorrecta", ct);

        if (usuario.MfaActivado)
        {
            if (string.IsNullOrWhiteSpace(s.CodigoMfa))
            {
                Registrar(TipoEventoSeguridad.MfaRequerido, usuario, email);
                await db.SaveChangesAsync(ct);
                throw new ExcepcionNoAutenticado("Introduzca el código de autenticación en dos pasos.", "mfa_requerido");
            }
            var secreto = protector.Desproteger(usuario.MfaSecretoProtegido!);
            if (!totp.Validar(secreto, s.CodigoMfa, ahora, usuario.MfaUltimoPaso, out var paso))
            {
                Registrar(TipoEventoSeguridad.MfaFallido, usuario, email);
                throw await Fallo(usuario, email, "Código MFA incorrecto", ct);
            }
            usuario.RegistrarPasoMfa(paso);
        }

        usuario.RegistrarAccesoCorrecto();
        Registrar(TipoEventoSeguridad.InicioSesionCorrecto, usuario, email);
        return await CrearSesionAsync(usuario, org, Guid.NewGuid(), ct);
    }

    private async Task<Exception> Fallo(Usuario? usuario, string email, string detalle, CancellationToken ct, bool contarFallo = true)
    {
        var ahora = reloj.GetUtcNow();
        if (usuario is not null && contarFallo)
        {
            var estabaBloqueado = usuario.EstaBloqueado(ahora);
            usuario.RegistrarFallo(ahora, opciones.MaxIntentosFallidos, TimeSpan.FromMinutes(opciones.MinutosBloqueo));
            if (!estabaBloqueado && usuario.EstaBloqueado(ahora))
                Registrar(TipoEventoSeguridad.CuentaBloqueada, usuario, email);
        }
        Registrar(TipoEventoSeguridad.InicioSesionFallido, usuario, email, detalle);
        await db.SaveChangesAsync(ct);
        return new ExcepcionNoAutenticado(MensajeCredenciales);
    }

    // ───────────── Refresco y cierre de sesión ─────────────

    public async Task<RespuestaSesion> RefrescarAsync(SolicitudRefresco s, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow();
        if (string.IsNullOrWhiteSpace(s.TokenRefresco)) throw new ExcepcionNoAutenticado("Sesión no válida.");

        var hash = emisor.HashearTokenRefresco(s.TokenRefresco);
        var token = await db.TokensRefresco.FirstOrDefaultAsync(t => t.HashToken == hash, ct)
            ?? throw new ExcepcionNoAutenticado("Sesión no válida.");

        if (token.EstaRevocado)
        {
            // Reutilización de un token ya rotado: posible robo. Se invalida toda la sesión.
            await RevocarFamiliaAsync(token.FamiliaId, ct);
            Registrar(TipoEventoSeguridad.TokenRefrescoReutilizado, null, null, $"Familia {token.FamiliaId}", token.UsuarioId);
            await db.SaveChangesAsync(ct);
            throw new ExcepcionNoAutenticado("Sesión no válida.");
        }
        if (token.HaExpirado(ahora)) throw new ExcepcionNoAutenticado("La sesión ha caducado.");

        var usuario = await db.Usuarios.IgnoreQueryFilters().FirstOrDefaultAsync(u => u.Id == token.UsuarioId, ct);
        var org = usuario?.OrganizacionId is { } oid
            ? await db.Organizaciones.FirstOrDefaultAsync(o => o.Id == oid, ct) : null;
        if (usuario is null || !usuario.Activo || (usuario.OrganizacionId is not null && org is not { Activa: true }))
            throw new ExcepcionNoAutenticado("Sesión no válida.");

        token.Revocar(ahora); // la concurrencia optimista (rowversion) impide dos refrescos simultáneos del mismo token
        return await CrearSesionAsync(usuario, org, token.FamiliaId, ct);
    }

    public async Task CerrarSesionAsync(SolicitudRefresco s, CancellationToken ct)
    {
        var usuarioId = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        var hash = emisor.HashearTokenRefresco(s.TokenRefresco ?? "");
        var token = await db.TokensRefresco.FirstOrDefaultAsync(t => t.HashToken == hash && t.UsuarioId == usuarioId, ct);
        if (token is not null) await RevocarFamiliaAsync(token.FamiliaId, ct);
        Registrar(TipoEventoSeguridad.CierreSesion, null, null, null, usuarioId);
        await db.SaveChangesAsync(ct);
    }

    private async Task RevocarFamiliaAsync(Guid familiaId, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow();
        var activos = await db.TokensRefresco.Where(t => t.FamiliaId == familiaId && t.RevocadoEn == null).ToListAsync(ct);
        foreach (var t in activos) t.Revocar(ahora);
    }

    private async Task RevocarTodosAsync(Guid usuarioId, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow();
        var activos = await db.TokensRefresco.Where(t => t.UsuarioId == usuarioId && t.RevocadoEn == null).ToListAsync(ct);
        foreach (var t in activos) t.Revocar(ahora);
    }

    // ───────────── Perfil y contraseña ─────────────

    public async Task<PerfilUsuario> ObtenerPerfilAsync(CancellationToken ct)
    {
        var usuario = await UsuarioActualAsync(ct);
        var org = await OrganizacionDeAsync(usuario, ct);
        return Perfil(usuario, org);
    }

    public async Task CambiarContrasenaAsync(SolicitudCambioContrasena s, CancellationToken ct)
    {
        var usuario = await UsuarioActualAsync(ct);
        var v = new Validador();
        PoliticaContrasena.Validar(v, nameof(s.ContrasenaNueva), s.ContrasenaNueva, usuario.Email, opciones.LongitudMinimaContrasena);
        v.LanzarSiHayErrores();

        if (!hasher.Verificar(usuario.HashContrasena, s.ContrasenaActual ?? ""))
        {
            Registrar(TipoEventoSeguridad.InicioSesionFallido, usuario, usuario.Email, "Cambio de contraseña con contraseña actual incorrecta");
            await db.SaveChangesAsync(ct);
            throw new ExcepcionNoAutenticado("La contraseña actual no es correcta.");
        }

        usuario.CambiarContrasena(hasher.Hash(s.ContrasenaNueva));
        await RevocarTodosAsync(usuario.Id, ct);
        Registrar(TipoEventoSeguridad.ContrasenaCambiada, usuario, usuario.Email);
        await db.SaveChangesAsync(ct);
    }

    // ───────────── Contraseña olvidada ─────────────

    /// <summary>
    /// Envía por correo un enlace de un solo uso para elegir una contraseña nueva. La respuesta es siempre la misma exista o no la cuenta
    /// (y esté o no activa o limitada), para que no sirva para averiguar qué correos están registrados. El motivo real queda en los eventos de seguridad.
    /// </summary>
    public async Task SolicitarRestablecimientoAsync(SolicitudOlvidoContrasena s, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow();
        string email;
        try { email = Usuario.NormalizarEmail(s.Email); }
        catch (ExcepcionDominio) { return; }

        // Sin sesión ni organización todavía: se ignoran los filtros, como en el inicio de sesión.
        var usuario = await db.Usuarios.IgnoreQueryFilters().FirstOrDefaultAsync(u => u.Email == email, ct);
        if (usuario is null)
        {
            Registrar(TipoEventoSeguridad.RestablecimientoSolicitado, null, email, "Cuenta inexistente");
            await db.SaveChangesAsync(ct);
            return;
        }

        var org = await OrganizacionDeAsync(usuario, ct);
        if (!usuario.Activo || (usuario.OrganizacionId is not null && org is not { Activa: true }))
        {
            Registrar(TipoEventoSeguridad.RestablecimientoSolicitado, usuario, email, "Cuenta o sociedad inactiva");
            await db.SaveChangesAsync(ct);
            return;
        }

        var desde = ahora.AddHours(-1);
        if (await db.TokensRestablecimiento.CountAsync(t => t.UsuarioId == usuario.Id && t.FechaCreacion > desde, ct) >= opciones.MaxRestablecimientosPorHora)
        {
            Registrar(TipoEventoSeguridad.RestablecimientoSolicitado, usuario, email, "Límite por hora alcanzado");
            await db.SaveChangesAsync(ct);
            return;
        }

        // Solo vale el último enlace pedido: los anteriores se invalidan (UsadoEn los deja inservibles).
        foreach (var anterior in await db.TokensRestablecimiento.Where(t => t.UsuarioId == usuario.Id && t.UsadoEn == null).ToListAsync(ct))
            anterior.Usar(ahora);

        var (token, hash) = emisor.GenerarTokenRefresco(); // mismo formato: 256 bits aleatorios; en base de datos solo el hash
        db.TokensRestablecimiento.Add(new TokenRestablecimiento(usuario.Id, hash, ahora, TimeSpan.FromMinutes(opciones.MinutosTokenRestablecimiento)));
        Registrar(TipoEventoSeguridad.RestablecimientoSolicitado, usuario, email);
        await db.SaveChangesAsync(ct);

        await EnviarSinFallarAsync(usuario, "Restablecer su contraseña de MedicalHub", CuerpoRestablecimiento(usuario, token), ct);
    }

    /// <summary>Fija una contraseña nueva con el token recibido por correo. Cierra todas las sesiones y levanta el bloqueo; el MFA se mantiene.</summary>
    public async Task RestablecerContrasenaAsync(SolicitudRestablecerContrasena s, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow();
        ExcepcionValidacion Invalido() => new(new Dictionary<string, string[]>
        {
            [nameof(s.Token)] = ["El enlace no es válido o ha caducado. Solicite uno nuevo."]
        });

        if (string.IsNullOrWhiteSpace(s.Token)) throw Invalido();
        var hash = emisor.HashearTokenRefresco(s.Token.Trim());
        var token = await db.TokensRestablecimiento.FirstOrDefaultAsync(t => t.HashToken == hash, ct);
        if (token is null || !token.EsValido(ahora)) throw Invalido();

        var usuario = await db.Usuarios.IgnoreQueryFilters().FirstOrDefaultAsync(u => u.Id == token.UsuarioId, ct);
        var org = usuario is null ? null : await OrganizacionDeAsync(usuario, ct);
        if (usuario is null || !usuario.Activo || (usuario.OrganizacionId is not null && org is not { Activa: true })) throw Invalido();

        // Primero el token y después la contraseña: una contraseña rechazada por la política no gasta el enlace.
        var v = new Validador();
        PoliticaContrasena.Validar(v, nameof(s.ContrasenaNueva), s.ContrasenaNueva, usuario.Email, opciones.LongitudMinimaContrasena);
        v.LanzarSiHayErrores();

        usuario.RestablecerContrasena(hasher.Hash(s.ContrasenaNueva));
        token.Usar(ahora); // la concurrencia optimista (rowversion) impide gastar el mismo enlace dos veces a la vez
        foreach (var otro in await db.TokensRestablecimiento.Where(t => t.UsuarioId == usuario.Id && t.UsadoEn == null).ToListAsync(ct))
            otro.Usar(ahora);
        await RevocarTodosAsync(usuario.Id, ct);
        Registrar(TipoEventoSeguridad.ContrasenaRestablecida, usuario, usuario.Email);
        await db.SaveChangesAsync(ct);

        await EnviarSinFallarAsync(usuario, "Su contraseña de MedicalHub ha cambiado",
            "Hola " + usuario.NombreCompleto + ",\n\nLa contraseña de su cuenta de MedicalHub se acaba de restablecer y se han cerrado todas sus sesiones.\n\n" +
            "Si no ha sido usted, póngase en contacto con el administrador de su sociedad de inmediato.", ct);
    }

    private string CuerpoRestablecimiento(Usuario usuario, string token)
    {
        var enlace = string.IsNullOrWhiteSpace(opcionesCorreo.UrlBaseApp)
            ? null
            // La aplicación web usa rutas con # (el token en el fragmento no se envía al servidor ni queda en sus registros).
            : $"{opcionesCorreo.UrlBaseApp.TrimEnd('/')}/#/restablecer?token={Uri.EscapeDataString(token)}";
        var sb = new System.Text.StringBuilder();
        sb.Append("Hola ").Append(usuario.NombreCompleto).Append(",\n\n")
          .Append("Hemos recibido una solicitud para restablecer la contraseña de su cuenta de MedicalHub.\n\n");
        if (enlace is not null) sb.Append("Abra este enlace para elegir una contraseña nueva:\n").Append(enlace).Append("\n\n");
        sb.Append("También puede pegar este código en la pantalla «Restablecer contraseña» de la aplicación:\n").Append(token).Append("\n\n")
          .Append("Es válido durante ").Append(opciones.MinutosTokenRestablecimiento).Append(" minutos y solo puede usarse una vez.\n\n")
          .Append("Si no ha pedido este cambio, ignore este mensaje: su contraseña actual sigue siendo válida.");
        return sb.ToString();
    }

    /// <summary>Un fallo del servidor de correo no debe cambiar la respuesta al cliente (revelaría que la cuenta existe): se registra y se sigue.</summary>
    private async Task EnviarSinFallarAsync(Usuario usuario, string asunto, string cuerpo, CancellationToken ct)
    {
        try { await correo.EnviarAsync(usuario.Email, asunto, cuerpo, ct); }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            log.LogError(ex, "No se pudo enviar el correo «{Asunto}» a la cuenta {UsuarioId}", asunto, usuario.Id);
        }
    }

    // ───────────── MFA ─────────────

    public async Task<ConfiguracionMfa> ConfigurarMfaAsync(CancellationToken ct)
    {
        var usuario = await UsuarioActualAsync(ct);
        var secreto = totp.GenerarSecreto();
        usuario.IniciarConfiguracionMfa(protector.Proteger(secreto));
        await db.SaveChangesAsync(ct);
        return new ConfiguracionMfa(secreto, totp.ConstruirUri("MedicalHub", usuario.Email, secreto));
    }

    public async Task<RespuestaSesion> ActivarMfaAsync(SolicitudActivarMfa s, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow();
        var usuario = await UsuarioActualAsync(ct);
        if (usuario.MfaSecretoProtegido is null || usuario.MfaActivado)
            throw new ExcepcionConflicto("No hay una configuración de autenticación en dos pasos pendiente.");

        var secreto = protector.Desproteger(usuario.MfaSecretoProtegido);
        if (!totp.Validar(secreto, s.Codigo ?? "", ahora, usuario.MfaUltimoPaso, out var paso))
        {
            Registrar(TipoEventoSeguridad.MfaFallido, usuario, usuario.Email, "Activación");
            await db.SaveChangesAsync(ct);
            throw new ExcepcionValidacion(new Dictionary<string, string[]> { [nameof(s.Codigo)] = ["El código no es correcto."] });
        }

        usuario.ActivarMfa(paso);
        await RevocarTodosAsync(usuario.Id, ct);
        Registrar(TipoEventoSeguridad.MfaActivado, usuario, usuario.Email);
        var org = await OrganizacionDeAsync(usuario, ct);
        return await CrearSesionAsync(usuario, org, Guid.NewGuid(), ct);
    }

    // ───────────── Utilidades ─────────────

    private async Task<RespuestaSesion> CrearSesionAsync(Usuario usuario, Domain.Organizaciones.Organizacion? org, Guid familiaId, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow();
        var mfaPendiente = usuario.RequiereMfa(org?.MfaObligatorio ?? true) && !usuario.MfaActivado;
        var acceso = emisor.CrearTokenAcceso(usuario, mfaPendiente, ahora);
        var (refresco, hash) = emisor.GenerarTokenRefresco();
        var duracion = TimeSpan.FromDays(opciones.DiasTokenRefresco);
        db.TokensRefresco.Add(new TokenRefresco(usuario.Id, familiaId, hash, ahora, duracion));
        await db.SaveChangesAsync(ct);
        return new RespuestaSesion(acceso.Token, acceso.Expira, refresco, ahora + duracion, mfaPendiente, Perfil(usuario, org, mfaPendiente));
    }

    private static PerfilUsuario Perfil(Usuario u, Domain.Organizaciones.Organizacion? org, bool? mfaPendiente = null)
        => new(u.Id, u.OrganizacionId, org?.Nombre, u.Email, u.NombreCompleto, u.ListaRoles.ToList(),
               u.MfaActivado, mfaPendiente ?? (u.RequiereMfa(org?.MfaObligatorio ?? true) && !u.MfaActivado), org?.ZonaHoraria);

    private async Task<Usuario> UsuarioActualAsync(CancellationToken ct)
    {
        var id = contexto.UsuarioId ?? throw new ExcepcionNoAutenticado("No autenticado.");
        return await db.Usuarios.FirstOrDefaultAsync(u => u.Id == id, ct)
            ?? throw new ExcepcionNoAutenticado("Sesión no válida.");
    }

    private Task<Domain.Organizaciones.Organizacion?> OrganizacionDeAsync(Usuario u, CancellationToken ct)
        => u.OrganizacionId is { } oid
            ? db.Organizaciones.FirstOrDefaultAsync(o => o.Id == oid, ct)
            : Task.FromResult<Domain.Organizaciones.Organizacion?>(null);

    private string HashFicticio() => _hashFicticio ??= hasher.Hash("contrasena-ficticia-para-igualar-tiempos");

    private void Registrar(TipoEventoSeguridad tipo, Usuario? usuario, string? email, string? detalle = null, Guid? usuarioId = null)
        => db.EventosSeguridad.Add(new EventoSeguridad(tipo, reloj.GetUtcNow(),
            usuario?.OrganizacionId ?? contexto.OrganizacionId, usuario?.Id ?? usuarioId, email, contexto.Ip, detalle));
}
