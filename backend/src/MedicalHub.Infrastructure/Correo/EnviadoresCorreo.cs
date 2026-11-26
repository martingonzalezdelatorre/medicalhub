using System.Net;
using System.Net.Mail;
using System.Text;
using MedicalHub.Application.Comun;
using Microsoft.Extensions.Logging;

namespace MedicalHub.Infrastructure.Correo;

/// <summary>Envío por SMTP. Se usa cuando <c>Correo:Host</c> está configurado.</summary>
public sealed class EnviadorCorreoSmtp(OpcionesCorreo opciones) : IEnviadorCorreo
{
    public async Task EnviarAsync(string destinatario, string asunto, string cuerpo, CancellationToken ct = default)
    {
        using var mensaje = new MailMessage
        {
            From = new MailAddress(opciones.Remitente, opciones.NombreRemitente, Encoding.UTF8),
            Subject = asunto,
            SubjectEncoding = Encoding.UTF8,
            Body = cuerpo,
            BodyEncoding = Encoding.UTF8,
            IsBodyHtml = false
        };
        mensaje.To.Add(destinatario);

        using var cliente = new SmtpClient(opciones.Host, opciones.Puerto)
        {
            EnableSsl = opciones.UsarSsl,
            Timeout = 15_000,
            Credentials = string.IsNullOrEmpty(opciones.Usuario) ? null : new NetworkCredential(opciones.Usuario, opciones.Contrasena)
        };
        await cliente.SendMailAsync(mensaje, ct);
    }
}

/// <summary>
/// Sin servidor de correo configurado: no se envía nada. En Desarrollo el mensaje completo (con el enlace) se escribe en el log para poder probar
/// el flujo; en cualquier otro entorno el cuerpo NO se registra (contiene un token que da acceso a la cuenta) y se avisa de que falta configurar el correo.
/// </summary>
public sealed class EnviadorCorreoRegistro(bool esDesarrollo, ILogger<EnviadorCorreoRegistro> log) : IEnviadorCorreo
{
    public Task EnviarAsync(string destinatario, string asunto, string cuerpo, CancellationToken ct = default)
    {
        if (esDesarrollo)
            log.LogWarning("Correo no configurado (Correo__Host). Mensaje para {Destinatario} — {Asunto}:\n{Cuerpo}", destinatario, asunto, cuerpo);
        else
            log.LogError("Correo no configurado (Correo__Host): no se ha podido enviar «{Asunto}». Configure el servidor SMTP.", asunto);
        return Task.CompletedTask;
    }
}
