using MedicalHub.Domain.Comun;

namespace MedicalHub.Domain.Planificacion;

/// <summary>
/// PendienteCompanero: esperando que el compañero acepte. PendienteAutorizacion: aceptado, falta que lo autorice la planificación.
/// Aprobado: ya aplicado en la planificación. RechazadoCompanero / Denegado: no se hace. Cancelado: lo retiró quien lo pidió.
/// </summary>
public enum EstadoCambioTurno { PendienteCompanero = 1, PendienteAutorizacion = 2, Aprobado = 3, RechazadoCompanero = 4, Denegado = 5, Cancelado = 6 }

/// <summary>
/// Cambio de turno entre dos compañeros: el solicitante cede su turno (<see cref="AsignacionOrigenId"/>) al compañero y, si se indica
/// <see cref="AsignacionDestinoId"/>, recibe a cambio el turno de este (intercambio). Nada cambia en la planificación hasta que se aprueba.
/// </summary>
public sealed class CambioTurno : EntidadDeOrganizacion, IAuditable
{
    public const int MaxMotivo = 300;

    public Guid SolicitanteId { get; private set; }
    public Guid CompaneroId { get; private set; }
    public Guid AsignacionOrigenId { get; private set; }
    public Guid? AsignacionDestinoId { get; private set; }
    public EstadoCambioTurno Estado { get; private set; } = EstadoCambioTurno.PendienteCompanero;
    public string? Motivo { get; private set; }
    public DateTimeOffset FechaSolicitud { get; private set; }
    public DateTimeOffset? FechaRespuesta { get; private set; }
    public string? MotivoRespuesta { get; private set; }
    public DateTimeOffset? FechaDecision { get; private set; }
    public Guid? DecididoPorUsuarioId { get; private set; }
    public string? MotivoDecision { get; private set; }
    /// <summary>Se aprobó solo, sin intervención de la planificación (la sociedad tiene activada la aprobación automática).</summary>
    public bool AprobadoAutomaticamente { get; private set; }

    private CambioTurno() { }

    public CambioTurno(Guid organizacionId, Guid solicitanteId, Guid companeroId, Guid asignacionOrigenId, Guid? asignacionDestinoId,
        string? motivo, DateTimeOffset ahora) : base(organizacionId)
    {
        if (solicitanteId == companeroId) throw new ExcepcionDominio("No puede pedir un cambio consigo mismo.");
        SolicitanteId = solicitanteId;
        CompaneroId = companeroId;
        AsignacionOrigenId = asignacionOrigenId;
        AsignacionDestinoId = asignacionDestinoId;
        Motivo = TextoOpcional(motivo, "El motivo", MaxMotivo);
        FechaSolicitud = ahora;
    }

    public bool EstaAbierto => Estado is EstadoCambioTurno.PendienteCompanero or EstadoCambioTurno.PendienteAutorizacion;

    public void Aceptar(DateTimeOffset ahora, string? motivo)
    {
        if (Estado != EstadoCambioTurno.PendienteCompanero) throw new ExcepcionDominio("La solicitud ya fue respondida.");
        Estado = EstadoCambioTurno.PendienteAutorizacion;
        FechaRespuesta = ahora;
        MotivoRespuesta = TextoOpcional(motivo, "El motivo", MaxMotivo);
    }

    public void Rechazar(DateTimeOffset ahora, string? motivo)
    {
        if (Estado != EstadoCambioTurno.PendienteCompanero) throw new ExcepcionDominio("La solicitud ya fue respondida.");
        Estado = EstadoCambioTurno.RechazadoCompanero;
        FechaRespuesta = ahora;
        MotivoRespuesta = TextoOpcional(motivo, "El motivo", MaxMotivo);
    }

    public void Aprobar(Guid? usuarioId, DateTimeOffset ahora)
    {
        if (Estado != EstadoCambioTurno.PendienteAutorizacion) throw new ExcepcionDominio("Solo se puede aprobar un cambio aceptado por el compañero.");
        Estado = EstadoCambioTurno.Aprobado;
        AprobadoAutomaticamente = usuarioId is null;
        DecididoPorUsuarioId = usuarioId;
        FechaDecision = ahora;
    }

    public void Denegar(Guid usuarioId, DateTimeOffset ahora, string motivo)
    {
        if (Estado != EstadoCambioTurno.PendienteAutorizacion) throw new ExcepcionDominio("Solo se puede denegar un cambio aceptado por el compañero.");
        if (string.IsNullOrWhiteSpace(motivo)) throw new ExcepcionDominio("Indique el motivo.");
        Estado = EstadoCambioTurno.Denegado;
        DecididoPorUsuarioId = usuarioId;
        FechaDecision = ahora;
        MotivoDecision = TextoOpcional(motivo, "El motivo", MaxMotivo);
    }

    public void Cancelar(DateTimeOffset ahora)
    {
        if (!EstaAbierto) throw new ExcepcionDominio("La solicitud ya no está abierta.");
        Estado = EstadoCambioTurno.Cancelado;
        FechaDecision = ahora;
    }
}
