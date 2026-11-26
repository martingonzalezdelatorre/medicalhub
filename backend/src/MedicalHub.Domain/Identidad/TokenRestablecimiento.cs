using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Identidad;

/// <summary>
/// Token de un solo uso para restablecer la contraseña olvidada. Solo se guarda su hash (como los tokens de refresco):
/// quien lea la base de datos no puede usarlo. Caduca y se invalida al usarse.
/// </summary>
public sealed class TokenRestablecimiento : Entidad
{
    public Guid UsuarioId { get; private set; }
    public string HashToken { get; private set; }
    public DateTimeOffset FechaCreacion { get; private set; }
    public DateTimeOffset Expira { get; private set; }
    public DateTimeOffset? UsadoEn { get; private set; }

    private TokenRestablecimiento() { HashToken = ""; }

    public TokenRestablecimiento(Guid usuarioId, string hashToken, DateTimeOffset ahora, TimeSpan duracion)
    {
        UsuarioId = usuarioId;
        HashToken = hashToken;
        FechaCreacion = ahora;
        Expira = ahora + duracion;
    }

    public bool EstaUsado => UsadoEn is not null;
    public bool HaExpirado(DateTimeOffset ahora) => Expira <= ahora;
    public bool EsValido(DateTimeOffset ahora) => !EstaUsado && !HaExpirado(ahora);

    public void Usar(DateTimeOffset ahora) => UsadoEn ??= ahora;
}
