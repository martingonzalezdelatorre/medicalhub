using MedicalHub.Domain.Ausencias;
using MedicalHub.Domain.Catalogos;
using MedicalHub.Domain.Estructura;
using MedicalHub.Domain.Horas;
using MedicalHub.Domain.Identidad;
using MedicalHub.Domain.Notificaciones;
using MedicalHub.Domain.Planificacion;
using MedicalHub.Domain.Reglas;
using MedicalHub.Domain.Profesionales;
using MedicalHub.Domain.Organizaciones;
using MedicalHub.Domain.Seguridad;
using Microsoft.EntityFrameworkCore;

namespace MedicalHub.Application.Comun;

/// <summary>Acceso a datos. Lo implementa el DbContext de Infrastructure (decisión: Application referencia EF Core).</summary>
public interface IAppDbContext
{
    DbSet<Organizacion> Organizaciones { get; }
    DbSet<Usuario> Usuarios { get; }
    DbSet<TokenRefresco> TokensRefresco { get; }
    DbSet<TokenRestablecimiento> TokensRestablecimiento { get; }
    DbSet<EventoSeguridad> EventosSeguridad { get; }
    DbSet<RegistroAuditoria> RegistrosAuditoria { get; }
    DbSet<Especialidad> Especialidades { get; }
    DbSet<CategoriaProfesional> CategoriasProfesionales { get; }
    DbSet<Competencia> Competencias { get; }
    DbSet<Centro> Centros { get; }
    DbSet<Servicio> Servicios { get; }
    DbSet<TipoTurno> TiposTurno { get; }
    DbSet<RequisitoCobertura> RequisitosCobertura { get; }
    DbSet<TarifaTurno> TarifasTurno { get; }
    DbSet<TarifaHora> TarifasHora { get; }
    DbSet<Profesional> Profesionales { get; }
    DbSet<Cuadrante> Cuadrantes { get; }
    DbSet<Turno> Turnos { get; }
    DbSet<NecesidadCobertura> Necesidades { get; }
    DbSet<Asignacion> Asignaciones { get; }
    DbSet<VersionCuadrante> VersionesCuadrante { get; }
    DbSet<LecturaCuadrante> LecturasCuadrante { get; }
    DbSet<PlantillaCuadrante> Plantillas { get; }
    DbSet<ReglaPlanificacion> Reglas { get; }
    DbSet<ExcepcionRegla> Excepciones { get; }
    DbSet<Ausencia> Ausencias { get; }
    DbSet<DecisionAusencia> DecisionesAusencia { get; }
    DbSet<Disponibilidad> Disponibilidades { get; }
    DbSet<Vacante> Vacantes { get; }
    DbSet<OfertaSustitucion> Ofertas { get; }
    DbSet<CambioTurno> CambiosTurno { get; }
    DbSet<Incidencia> Incidencias { get; }
    DbSet<RegistroHoras> RegistrosHoras { get; }
    DbSet<AjusteHoras> AjustesHoras { get; }
    DbSet<TurnoExtra> TurnosExtra { get; }
    DbSet<Notificacion> Notificaciones { get; }
    DbSet<T> Set<T>() where T : class;

    /// <summary>
    /// Ejecuta la operación en una transacción (con reintentos del proveedor). Todo lo que la operación necesite
    /// debe cargarse DENTRO de ella: el rastreador se limpia al empezar cada intento.
    /// </summary>
    Task<T> EnTransaccionAsync<T>(Func<CancellationToken, Task<T>> operacion, CancellationToken ct = default);

    /// <summary>Bloqueo exclusivo hasta el fin de la transacción actual (sp_getapplock). Serializa operaciones concurrentes sobre un recurso.</summary>
    Task BloquearAsync(string recurso, CancellationToken ct = default);
    Task<int> SaveChangesAsync(CancellationToken ct = default);
}

/// <summary>Usuario y organización de la petición actual, tomados SIEMPRE del token validado, nunca del cliente.</summary>
public interface IContextoActual
{
    bool EstaAutenticado { get; }
    Guid? UsuarioId { get; }
    Guid? OrganizacionId { get; }
    IReadOnlySet<Rol> Roles { get; }
    bool MfaPendiente { get; }
    string? Ip { get; }
    string? IdCorrelacion { get; }
    bool TieneRol(Rol rol) => Roles.Contains(rol);
}

public interface IHasherContrasena
{
    string Hash(string contrasena);
    bool Verificar(string hash, string contrasena);
}

public sealed record TokenAcceso(string Token, DateTimeOffset Expira);

public interface IEmisorTokens
{
    TokenAcceso CrearTokenAcceso(Usuario usuario, bool mfaPendiente, DateTimeOffset ahora);
    /// <summary>Genera un token de refresco opaco y su hash (solo el hash se persiste).</summary>
    (string Token, string Hash) GenerarTokenRefresco();
    string HashearTokenRefresco(string token);
}

public interface IServicioTotp
{
    string GenerarSecreto();
    string ConstruirUri(string emisor, string cuenta, string secreto);
    /// <summary>Valida el código admitiendo ±1 paso y rechazando pasos ya usados. Devuelve el paso aceptado.</summary>
    bool Validar(string secreto, string codigo, DateTimeOffset ahora, long ultimoPasoUsado, out long paso);
}

public interface IProtectorSecretos
{
    string Proteger(string texto);
    string Desproteger(string protegido);
}

/// <summary>Envío de correo transaccional (recuperación de contraseña). Lo implementa Infrastructure: SMTP o, sin configurar, registro en log.</summary>
public interface IEnviadorCorreo
{
    Task EnviarAsync(string destinatario, string asunto, string cuerpo, CancellationToken ct = default);
}

public sealed class OpcionesCorreo
{
    public const string Seccion = "Correo";

    /// <summary>Servidor SMTP. Vacío = no hay correo configurado: los mensajes solo se escriben en el log (y el cuerpo, solo en Desarrollo).</summary>
    public string? Host { get; set; }
    public int Puerto { get; set; } = 587;
    public bool UsarSsl { get; set; } = true;
    public string? Usuario { get; set; }
    /// <summary>Por variable de entorno o user-secrets (Correo__Contrasena), nunca en el repositorio.</summary>
    public string? Contrasena { get; set; }
    public string Remitente { get; set; } = "no-responder@medicalhub.local";
    public string NombreRemitente { get; set; } = "MedicalHub";
    /// <summary>Dirección pública de la aplicación web (p. ej. https://app.midominio.es). Si falta, el correo lleva solo el código.</summary>
    public string? UrlBaseApp { get; set; }
}

public sealed class OpcionesSeguridad
{
    public const string Seccion = "Seguridad";

    /// <summary>Validez del enlace de recuperación de contraseña.</summary>
    public int MinutosTokenRestablecimiento { get; set; } = 60;
    /// <summary>Máximo de correos de recuperación por cuenta y hora (evita usar la API para acosar a un usuario con correos).</summary>
    public int MaxRestablecimientosPorHora { get; set; } = 3;

    public int MaxIntentosFallidos { get; set; } = 5;
    public int MinutosBloqueo { get; set; } = 15;
    public int MinutosTokenAcceso { get; set; } = 15;
    public int DiasTokenRefresco { get; set; } = 7;
    public int LongitudMinimaContrasena { get; set; } = 12;
    public int LimiteLoginPorMinuto { get; set; } = 10;
    /// <summary>Peticiones por minuto y usuario (o IP si no hay sesión) para toda la API. Protege frente a abuso y bucles de cliente.</summary>
    /// <summary>Marca Secure la cookie de refresco de la web (solo se envía por HTTPS). Desactívelo únicamente en desarrollo local con HTTP.</summary>
    public bool CookieRefrescoSegura { get; set; } = true;
    public int LimiteGlobalPorMinuto { get; set; } = 600;
    /// <summary>Tamaño máximo del cuerpo de una petición, en bytes (la API solo recibe JSON pequeño).</summary>
    public int TamanoMaximoPeticionBytes { get; set; } = 1_048_576;
    public string Emisor { get; set; } = "MedicalHub";
    public string Audiencia { get; set; } = "MedicalHub.Clientes";
    /// <summary>Clave HMAC (≥ 32 bytes) en variable de entorno Seguridad__ClaveJwt. En Desarrollo, si falta, se genera una efímera.</summary>
    public string? ClaveJwt { get; set; }
}
