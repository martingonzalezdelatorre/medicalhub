using MedicalHub.Domain.Catalogos;
using MedicalHub.Domain.Estructura;
using MedicalHub.Domain.Planificacion;
using MedicalHub.Domain.Profesionales;

namespace MedicalHub.Application.Planificacion;

// ── Catálogos ──
/// <param name="Grupo">Solo en las categorías profesionales: médicos, enfermería o celadores.</param>
public sealed record CatalogoDto(Guid Id, string Nombre, string? Descripcion, bool Activa, GrupoProfesional? Grupo = null);
/// <param name="Grupo">Solo se usa en las categorías profesionales; null deja la categoría sin grupo.</param>
public sealed record SolicitudCatalogo(string Nombre, string? Descripcion, GrupoProfesional? Grupo = null);

// ── Centros ──
public sealed record CentroDto(Guid Id, string Nombre, TipoCentro Tipo, string? Direccion, string ZonaHoraria, bool Activo,
    IReadOnlyList<Guid> ResponsablesIds, double? Latitud = null, double? Longitud = null, int? RadioMetros = null);
/// <summary>Latitud, longitud y radio (geovalla) van juntos o ninguno; sin ellos el centro queda sin geovalla.</summary>
public sealed record SolicitudCentro(string Nombre, TipoCentro Tipo, string? Direccion, string ZonaHoraria, double? Latitud = null, double? Longitud = null, int? RadioMetros = null);
public sealed record SolicitudResponsables(IReadOnlyList<Guid> UsuariosIds);

// ── Servicios ──
public sealed record TipoTurnoDto(Guid Id, string Nombre, TimeOnly HoraInicio, TimeOnly HoraFin, bool EsGuardia, bool Activo,
    bool CruzaMedianoche, double DuracionHoras, NaturalezaTurno Naturaleza = NaturalezaTurno.Ordinario, string? Color = null,
    int DescansoMinutos = 0, int DiasSemana = 127, double DuracionComputableHoras = 0, bool EsUrgencia = false);
public sealed record RequisitoDto(Guid Id, Guid TipoTurnoId, int NumeroProfesionales, Guid? CategoriaProfesionalId);
public sealed record ServicioDto(Guid Id, Guid CentroId, string CentroNombre, string Nombre, string? Descripcion,
    Guid? CoordinadorUsuarioId, bool Activo,
    IReadOnlyList<Guid> CategoriasAdmitidasIds, IReadOnlyList<Guid> CompetenciasRequeridasIds,
    IReadOnlyList<TipoTurnoDto> TiposTurno, IReadOnlyList<RequisitoDto> Requisitos);
public sealed record SolicitudServicio(Guid CentroId, string Nombre, string? Descripcion, Guid? CoordinadorUsuarioId,
    IReadOnlyList<Guid>? CategoriasAdmitidasIds, IReadOnlyList<Guid>? CompetenciasRequeridasIds);
public sealed record SolicitudTipoTurno(string Nombre, TimeOnly HoraInicio, TimeOnly HoraFin, bool EsGuardia,
    NaturalezaTurno? Naturaleza = null, string? Color = null, int DescansoMinutos = 0, int DiasSemana = 127, bool? EsUrgencia = null);
public sealed record LineaRequisito(Guid TipoTurnoId, int NumeroProfesionales, Guid? CategoriaProfesionalId);
public sealed record SolicitudRequisitos(IReadOnlyList<LineaRequisito> Requisitos);
public sealed record ElegibilidadDto(Guid ProfesionalId, string NombreCompleto, bool Elegible, IReadOnlyList<string> Motivos);

// ── Tarifas ──
public sealed record TarifaDto(Guid TipoTurnoId, Guid CategoriaProfesionalId, decimal Importe);
public sealed record LineaTarifa(Guid TipoTurnoId, Guid CategoriaProfesionalId, decimal Importe);
public sealed record SolicitudTarifas(IReadOnlyList<LineaTarifa> Tarifas);

// ── Profesionales ──
public sealed record CompetenciaProfesionalDto(Guid CompetenciaId, DateOnly? VigenteHasta);
public sealed record ProfesionalDto(Guid Id, Guid? UsuarioId, string Nombre, string Apellidos, string? Email, string? Telefono,
    string? NumeroColegiado, Guid CategoriaId, IReadOnlyList<Guid> EspecialidadesIds,
    IReadOnlyList<CompetenciaProfesionalDto> Competencias, IReadOnlyList<Guid> ServiciosIds, bool Activo,
    DateOnly? FechaIncorporacion = null, SituacionProfesional Situacion = SituacionProfesional.Activo, string? TipoContrato = null,
    decimal? JornadaHorasSemana = null, int? HorasObjetivoMes = null, string? Preferencias = null, string? Observaciones = null, int DiasVacacionesAnio = 22, string? Documento = null,
    RegimenProfesional? Regimen = null, decimal? SalarioBrutoMensual = null);
public sealed record SolicitudProfesional(Guid? UsuarioId, string Nombre, string Apellidos, string? Email, string? Telefono,
    string? NumeroColegiado, Guid CategoriaId, IReadOnlyList<Guid>? EspecialidadesIds,
    IReadOnlyList<CompetenciaProfesionalDto>? Competencias, IReadOnlyList<Guid>? ServiciosIds,
    DateOnly? FechaIncorporacion = null, SituacionProfesional? Situacion = null, string? TipoContrato = null,
    decimal? JornadaHorasSemana = null, int? HorasObjetivoMes = null, string? Preferencias = null, string? Observaciones = null, int? DiasVacacionesAnio = null, string? Documento = null,
    RegimenProfesional? Regimen = null, decimal? SalarioBrutoMensual = null);
/// <summary>Una fila de la carga inicial de personal (p. ej. copiada desde Excel). La categoría se indica por su nombre.</summary>
public sealed record FilaImportacionProfesional(string? Nombre, string? Apellidos, string? Email, string? Telefono, string? NumeroColegiado, string? Categoria, DateOnly? FechaIncorporacion);
public sealed record SolicitudImportacionProfesionales(IReadOnlyList<FilaImportacionProfesional> Filas);
public sealed record ErrorImportacionDto(int Fila, string Motivo);
public sealed record ResultadoImportacionDto(int Creados, IReadOnlyList<ErrorImportacionDto> Errores);
public sealed record SolicitudContactoPropio(string? Telefono, string? Preferencias);
public sealed record FiltroProfesionales(bool? Activo, Guid? CategoriaId, Guid? ServicioId, string? Texto);
public sealed record CambioHistorialDto(DateTimeOffset Fecha, string? Usuario, string Entidad, string Accion, string? Cambios);

// ── Mi historial de turnos ──
public sealed record TurnoHistorialDto(Guid TurnoId, DateOnly Fecha, string InicioLocal, string FinLocal, bool CruzaMedianoche,
    double DuracionHoras, string Centro, string Servicio, string TipoTurno, bool EsGuardia, ClaseTurno Clase, bool Realizado,
    bool EsExtra, MedicalHub.Domain.Horas.EstadoTurnoExtra? EstadoExtra, decimal? Importe, MedicalHub.Domain.Horas.OrigenTurnoExtra? OrigenExtra);
