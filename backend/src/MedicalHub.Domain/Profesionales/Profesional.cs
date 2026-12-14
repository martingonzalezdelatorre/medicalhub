using MedicalHub.Domain.Comun;
using MedicalHub.Domain.Estructura;

namespace MedicalHub.Domain.Profesionales;

public enum SituacionProfesional { Activo = 1, DeBaja = 2, Excedencia = 3 }

/// <summary>Autónomo = cuenta propia (cobra por turnos); contratado = contrato de trabajo, por cuenta ajena (cobra un salario).</summary>
public enum RegimenProfesional { Autonomo = 1, Contratado = 2 }

public sealed class ProfesionalEspecialidad
{
    private ProfesionalEspecialidad() { }
    public ProfesionalEspecialidad(Guid id) => EspecialidadId = id;
    public Guid EspecialidadId { get; private set; }
}

public sealed class ProfesionalCompetencia
{
    private ProfesionalCompetencia() { }
    public ProfesionalCompetencia(Guid competenciaId, DateOnly? vigenteHasta)
    {
        CompetenciaId = competenciaId;
        VigenteHasta = vigenteHasta;
    }

    public Guid CompetenciaId { get; private set; }
    /// <summary>Fecha de caducidad de la habilitación (inclusive). null = sin caducidad.</summary>
    public DateOnly? VigenteHasta { get; private set; }

    public bool VigenteEn(DateOnly fecha) => VigenteHasta is null || VigenteHasta >= fecha;
}

public sealed class ProfesionalServicio
{
    private ProfesionalServicio() { }
    public ProfesionalServicio(Guid servicioId) => ServicioId = servicioId;
    public Guid ServicioId { get; private set; }
}

/// <summary>
/// Profesional sanitario. Solo se guardan los datos de contacto estrictamente necesarios.
/// No tiene por qué tener usuario de acceso (UsuarioId opcional).
/// </summary>
public sealed class Profesional : EntidadDeOrganizacion, IAuditable
{
    private readonly List<ProfesionalEspecialidad> _especialidades = [];
    private readonly List<ProfesionalCompetencia> _competencias = [];
    private readonly List<ProfesionalServicio> _servicios = [];

    public Guid? UsuarioId { get; private set; }
    public string Nombre { get; private set; } = "";
    public string Apellidos { get; private set; } = "";
    public string? Email { get; private set; }
    public string? Telefono { get; private set; }
    public string? NumeroColegiado { get; private set; }
    public Guid CategoriaId { get; private set; }
    public bool Activo { get; private set; } = true;
    public DateOnly? FechaIncorporacion { get; private set; }
    public SituacionProfesional Situacion { get; private set; } = SituacionProfesional.Activo;
    /// <summary>Tipo de contrato o vínculo (texto libre: plantilla, autónomo, colaborador…).</summary>
    public string? TipoContrato { get; private set; }
    public decimal? JornadaHorasSemana { get; private set; }
    public int? HorasObjetivoMes { get; private set; }
    public string? Preferencias { get; private set; }
    public string? Observaciones { get; private set; }
    /// <summary>DNI o NIE (opcional). Dato personal: solo lo ve y edita el administrador general.</summary>
    public string? Documento { get; private set; }
    /// <summary>Días de vacaciones que le corresponden por año natural.</summary>
    public int DiasVacacionesAnio { get; private set; } = 22;
    /// <summary>Autónomo o contratado. null = sin clasificar (los profesionales anteriores a este campo).</summary>
    public RegimenProfesional? Regimen { get; private set; }
    public const decimal SalarioMaximo = 1_000_000m;
    /// <summary>Salario bruto mensual en euros. Solo lo tienen los contratados; dato reservado al administrador general.</summary>
    public decimal? SalarioBrutoMensual { get; private set; }
    public DateTimeOffset FechaCreacion { get; private set; }

    public IReadOnlyCollection<ProfesionalEspecialidad> Especialidades => _especialidades;
    public IReadOnlyCollection<ProfesionalCompetencia> Competencias => _competencias;
    public IReadOnlyCollection<ProfesionalServicio> ServiciosAutorizados => _servicios;

    public string NombreCompleto => $"{Nombre} {Apellidos}".Trim();

    private Profesional() { }

    public Profesional(Guid organizacionId, string nombre, string apellidos, Guid categoriaId, DateTimeOffset ahora)
        : base(organizacionId)
    {
        Nombre = Texto(nombre, "El nombre", 100);
        Apellidos = Texto(apellidos, "Los apellidos", 150);
        CategoriaId = ValidarCategoria(categoriaId);
        FechaCreacion = ahora;
    }

    private static Guid ValidarCategoria(Guid id)
        => id == Guid.Empty ? throw new ExcepcionDominio("La categoría profesional es obligatoria.") : id;

    public void ActualizarDatos(string nombre, string apellidos, string? email, string? telefono, string? numeroColegiado, Guid categoriaId)
    {
        Nombre = Texto(nombre, "El nombre", 100);
        Apellidos = Texto(apellidos, "Los apellidos", 150);
        Email = TextoOpcional(email, "El correo", 254)?.ToLowerInvariant();
        if (Email is not null && !Email.Contains('@')) throw new ExcepcionDominio("El correo de contacto no es válido.");
        Telefono = TextoOpcional(telefono, "El teléfono", 30);
        NumeroColegiado = TextoOpcional(numeroColegiado, "El número de colegiado", 30);
        CategoriaId = ValidarCategoria(categoriaId);
    }

    public void ActualizarLaboral(DateOnly? fechaIncorporacion, SituacionProfesional situacion, string? tipoContrato,
        decimal? jornadaHorasSemana, int? horasObjetivoMes, string? preferencias, string? observaciones)
    {
        if (!Enum.IsDefined(situacion)) throw new ExcepcionDominio("La situación del profesional no es válida.");
        if (jornadaHorasSemana is < 0 or > 80) throw new ExcepcionDominio("La jornada semanal debe estar entre 0 y 80 horas.");
        if (horasObjetivoMes is < 0 or > 400) throw new ExcepcionDominio("Las horas objetivo del mes deben estar entre 0 y 400.");
        FechaIncorporacion = fechaIncorporacion;
        Situacion = situacion;
        TipoContrato = TextoOpcional(tipoContrato, "El tipo de contrato", 100);
        JornadaHorasSemana = jornadaHorasSemana;
        HorasObjetivoMes = horasObjetivoMes;
        Preferencias = TextoOpcional(preferencias, "Las preferencias", 1000);
        Observaciones = TextoOpcional(observaciones, "Las observaciones", 2000);
    }

    public void EstablecerDocumento(string? documento)
    {
        if (string.IsNullOrWhiteSpace(documento)) { Documento = null; return; }
        var d = documento.Trim().ToUpperInvariant().Replace("-", "").Replace(" ", "");
        if (!System.Text.RegularExpressions.Regex.IsMatch(d, @"^([0-9]{8}|[XYZ][0-9]{7})[A-Z]$"))
            throw new ExcepcionDominio("El DNI o NIE no tiene un formato válido.");
        const string letras = "TRWAGMYFPDXBNJZSQVHLCKE";
        var numero = int.Parse((d[0] switch { 'X' => "0", 'Y' => "1", 'Z' => "2", _ => d[0].ToString() }) + d[1..8]);
        if (letras[numero % 23] != d[8]) throw new ExcepcionDominio("La letra del DNI o NIE no es correcta.");
        Documento = d;
    }

    /// <summary>Cambiar a autónomo borra el salario: quien cobra por cuenta propia no tiene salario.</summary>
    public void EstablecerRegimen(RegimenProfesional regimen)
    {
        if (!Enum.IsDefined(regimen)) throw new ExcepcionDominio("El régimen del profesional no es válido.");
        Regimen = regimen;
        if (regimen == RegimenProfesional.Autonomo) SalarioBrutoMensual = null;
    }

    /// <summary>null quita el salario. Un importe solo se admite si el profesional es contratado.</summary>
    public void EstablecerSalario(decimal? salarioBrutoMensual)
    {
        if (salarioBrutoMensual is not { } salario) { SalarioBrutoMensual = null; return; }
        if (Regimen != RegimenProfesional.Contratado) throw new ExcepcionDominio("Solo un profesional contratado puede tener salario.");
        if (salario is < 0 or > SalarioMaximo) throw new ExcepcionDominio($"El salario debe estar entre 0 y {SalarioMaximo:N0} euros.");
        SalarioBrutoMensual = decimal.Round(salario, 2);
    }

    public void EstablecerDiasVacaciones(int dias)
    {
        if (dias is < 0 or > 60) throw new ExcepcionDominio("Los días de vacaciones deben estar entre 0 y 60.");
        DiasVacacionesAnio = dias;
    }

    /// <summary>El propio profesional solo puede cambiar su teléfono y sus preferencias.</summary>
    public void ActualizarContactoPropio(string? telefono, string? preferencias)
    {
        Telefono = TextoOpcional(telefono, "El teléfono", 30);
        Preferencias = TextoOpcional(preferencias, "Las preferencias", 1000);
    }

    public void VincularUsuario(Guid? usuarioId) => UsuarioId = usuarioId;

    public void EstablecerEspecialidades(IEnumerable<Guid> ids)
    {
        var nuevos = ids.Distinct().ToList();
        _especialidades.RemoveAll(e => !nuevos.Contains(e.EspecialidadId));
        foreach (var id in nuevos.Where(n => _especialidades.All(e => e.EspecialidadId != n)))
            _especialidades.Add(new ProfesionalEspecialidad(id));
    }

    public void EstablecerCompetencias(IEnumerable<(Guid CompetenciaId, DateOnly? VigenteHasta)> competencias)
    {
        var nuevas = competencias.GroupBy(c => c.CompetenciaId).Select(g => g.Last()).ToList();
        _competencias.RemoveAll(c => nuevas.All(n => n.CompetenciaId != c.CompetenciaId)
                                     || nuevas.First(n => n.CompetenciaId == c.CompetenciaId).VigenteHasta != c.VigenteHasta);
        foreach (var n in nuevas.Where(n => _competencias.All(c => c.CompetenciaId != n.CompetenciaId)))
            _competencias.Add(new ProfesionalCompetencia(n.CompetenciaId, n.VigenteHasta));
    }

    public void EstablecerServiciosAutorizados(IEnumerable<Guid> ids)
    {
        var nuevos = ids.Distinct().ToList();
        _servicios.RemoveAll(s => !nuevos.Contains(s.ServicioId));
        foreach (var id in nuevos.Where(n => _servicios.All(s => s.ServicioId != n)))
            _servicios.Add(new ProfesionalServicio(id));
    }

    public void Activar() => Activo = true;
    public void Desactivar() => Activo = false;
}

public sealed record ResultadoElegibilidad(bool Elegible, IReadOnlyList<string> Motivos);

/// <summary>
/// Condición de dominio: un profesional solo puede ser asignado a un servicio si cumple estas condiciones.
/// </summary>
public static class EvaluadorElegibilidad
{
    public static ResultadoElegibilidad Evaluar(Profesional profesional, Servicio servicio, DateOnly fecha,
        IReadOnlyDictionary<Guid, string>? nombresCompetencias = null)
    {
        var motivos = new List<string>();
        if (!profesional.Activo) motivos.Add("El profesional está inactivo.");
        else if (profesional.Situacion == SituacionProfesional.DeBaja) motivos.Add("El profesional está de baja.");
        else if (profesional.Situacion == SituacionProfesional.Excedencia) motivos.Add("El profesional está en excedencia.");
        if (!servicio.Activo) motivos.Add("El servicio está inactivo.");
        if (profesional.ServiciosAutorizados.All(s => s.ServicioId != servicio.Id))
            motivos.Add("No está autorizado para este servicio.");
        if (servicio.CategoriasAdmitidas.Count > 0
            && servicio.CategoriasAdmitidas.All(c => c.CategoriaProfesionalId != profesional.CategoriaId))
            motivos.Add("Su categoría profesional no está admitida en este servicio.");

        foreach (var req in servicio.CompetenciasRequeridas)
        {
            var nombre = nombresCompetencias?.GetValueOrDefault(req.CompetenciaId) ?? req.CompetenciaId.ToString();
            var tiene = profesional.Competencias.FirstOrDefault(c => c.CompetenciaId == req.CompetenciaId);
            if (tiene is null) motivos.Add($"Falta la competencia «{nombre}».");
            else if (!tiene.VigenteEn(fecha)) motivos.Add($"La competencia «{nombre}» está caducada.");
        }
        return new ResultadoElegibilidad(motivos.Count == 0, motivos);
    }
}
