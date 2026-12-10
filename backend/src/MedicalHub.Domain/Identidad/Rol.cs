namespace MedicalHub.Domain.Identidad;

public enum Rol
{
    AdministradorPlataforma = 1,
    AdministradorSociedad = 2,
    CoordinadorMedico = 3,
    ProfesionalSanitario = 4,
    ResponsableCentro = 5,
    /// <summary>RRHH y Administración: gestiona perfiles, turnos y tarifas de la sociedad.</summary>
    RecursosHumanos = 6,
    /// <summary>Responsable de un hospital (puede ser también profesional sanitario): aprueba los turnos extra de sus centros.</summary>
    ResponsableHospital = 7,
    /// <summary>Solo lectura: ve la planificación e informes permitidos sin poder modificar nada.</summary>
    SoloLectura = 8
}

public static class RolExtensiones
{
    /// <summary>Roles con capacidad de gestión para los que se exige MFA.</summary>
    public static bool ExigeMfa(this Rol rol)
        => rol is Rol.AdministradorPlataforma or Rol.AdministradorSociedad or Rol.CoordinadorMedico or Rol.RecursosHumanos or Rol.ResponsableHospital;
}
