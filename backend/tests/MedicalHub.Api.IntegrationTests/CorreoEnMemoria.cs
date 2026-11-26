using System.Collections.Concurrent;
using System.Text.RegularExpressions;
using MedicalHub.Application.Comun;

namespace MedicalHub.Api.IntegrationTests;

public sealed record CorreoEnviado(string Para, string Asunto, string Cuerpo);

/// <summary>Sustituye al servidor de correo en las pruebas: guarda los mensajes para inspeccionarlos.</summary>
public sealed partial class CorreoEnMemoria : IEnviadorCorreo
{
    private readonly ConcurrentQueue<CorreoEnviado> _enviados = new();

    public Task EnviarAsync(string destinatario, string asunto, string cuerpo, CancellationToken ct = default)
    {
        _enviados.Enqueue(new CorreoEnviado(destinatario, asunto, cuerpo));
        return Task.CompletedTask;
    }

    public IReadOnlyList<CorreoEnviado> Para(string email)
        => _enviados.Where(c => string.Equals(c.Para, email, StringComparison.OrdinalIgnoreCase)).ToList();

    /// <summary>Token del último enlace de recuperación recibido por ese correo.</summary>
    public string? UltimoToken(string email)
        => Para(email).Select(c => EnlaceRestablecer().Match(c.Cuerpo)).LastOrDefault(m => m.Success)?.Groups[1].Value;

    [GeneratedRegex(@"#/restablecer\?token=(\S+)")]
    private static partial Regex EnlaceRestablecer();
}
