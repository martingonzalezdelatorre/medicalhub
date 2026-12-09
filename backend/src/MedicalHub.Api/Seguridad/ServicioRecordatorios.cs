using MedicalHub.Application.Planificacion;

namespace MedicalHub.Api.Seguridad;

/// <summary>Cada media hora comprueba si toca enviar el recordatorio del turno del día siguiente (el servicio evita duplicados).</summary>
public sealed class ServicioRecordatorios(IServiceScopeFactory ambitos, ILogger<ServicioRecordatorios> log) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        try { await Task.Delay(TimeSpan.FromMinutes(2), ct); } catch (OperationCanceledException) { return; }
        using var temporizador = new PeriodicTimer(TimeSpan.FromMinutes(30));
        do
        {
            try
            {
                using var ambito = ambitos.CreateScope();
                var enviados = await ambito.ServiceProvider.GetRequiredService<RecordatoriosServicio>().EnviarAsync(ct);
                if (enviados > 0) log.LogInformation("Recordatorios de turno enviados: {Enviados}", enviados);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                log.LogError(ex, "Fallo al enviar los recordatorios de turno");
            }
        }
        while (await SiguienteAsync(temporizador, ct));
    }

    private static async Task<bool> SiguienteAsync(PeriodicTimer t, CancellationToken ct)
    {
        try { return await t.WaitForNextTickAsync(ct); } catch (OperationCanceledException) { return false; }
    }
}
