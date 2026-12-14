using MedicalHub.Domain.Catalogos;
using MedicalHub.Domain.Estructura;
using MedicalHub.Domain.Planificacion;
using MedicalHub.Domain.Profesionales;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace MedicalHub.Infrastructure.Persistencia.Configuraciones;

internal sealed class TurnoConfiguracion : IEntityTypeConfiguration<Turno>
{
    public void Configure(EntityTypeBuilder<Turno> b)
    {
        b.ToTable("Turnos");
        b.HasKey(x => x.Id);
        b.Property(x => x.Id).ValueGeneratedNever();
        b.Ignore(x => x.DuracionHoras);
        b.HasOne<Servicio>().WithMany().HasForeignKey(x => x.ServicioId).OnDelete(DeleteBehavior.Restrict);
        b.HasOne<TipoTurno>().WithMany().HasForeignKey(x => x.TipoTurnoId).OnDelete(DeleteBehavior.Restrict);
        b.HasIndex(x => new { x.ServicioId, x.TipoTurnoId, x.Fecha });
        b.HasIndex(x => new { x.ServicioId, x.InicioUtc });
        b.HasIndex(x => new { x.OrganizacionId, x.Fecha });
        b.HasOne<Puesto>().WithMany().HasForeignKey(x => x.PuestoId).OnDelete(DeleteBehavior.Restrict);
        b.HasOne<Especialidad>().WithMany().HasForeignKey(x => x.EspecialidadId).OnDelete(DeleteBehavior.Restrict);
        // Respaldo: una sala no tiene dos turnos del mismo tipo el mismo día.
        b.HasIndex(x => new { x.PuestoId, x.Fecha, x.TipoTurnoId }).IsUnique().HasFilter("[PuestoId] IS NOT NULL");
    }
}

internal sealed class NecesidadConfiguracion : IEntityTypeConfiguration<NecesidadCobertura>
{
    public void Configure(EntityTypeBuilder<NecesidadCobertura> b)
    {
        b.ToTable("NecesidadesCobertura");
        b.HasKey(x => x.Id);
        b.Property(x => x.Id).ValueGeneratedNever();
        b.HasOne<Turno>().WithMany().HasForeignKey(x => x.TurnoId).OnDelete(DeleteBehavior.Restrict);
        b.HasOne<CategoriaProfesional>().WithMany().HasForeignKey(x => x.CategoriaProfesionalId).OnDelete(DeleteBehavior.Restrict);
        b.HasIndex(x => new { x.TurnoId, x.CategoriaProfesionalId }).IsUnique();
    }
}

internal sealed class AsignacionConfiguracion : IEntityTypeConfiguration<Asignacion>
{
    public void Configure(EntityTypeBuilder<Asignacion> b)
    {
        b.ToTable("Asignaciones");
        b.HasKey(x => x.Id);
        b.Property(x => x.Id).ValueGeneratedNever();
        b.Property(x => x.Estado).HasConversion<string>().HasMaxLength(25);
        b.Ignore(x => x.EstaActiva);
        b.Property(x => x.MotivoCancelacion).HasMaxLength(200);
        b.HasOne<NecesidadCobertura>().WithMany().HasForeignKey(x => x.NecesidadId).OnDelete(DeleteBehavior.Restrict);
        b.HasOne<Turno>().WithMany().HasForeignKey(x => x.TurnoId).OnDelete(DeleteBehavior.Restrict);
        b.HasOne<Profesional>().WithMany().HasForeignKey(x => x.ProfesionalId).OnDelete(DeleteBehavior.Restrict);
        // Respaldo: un profesional no ocupa dos veces la misma necesidad (las canceladas no cuentan).
        b.HasIndex(x => new { x.NecesidadId, x.ProfesionalId }).IsUnique().HasFilter("[Estado] <> 'Cancelada'");
        b.HasIndex(x => new { x.ProfesionalId, x.InicioUtc, x.FinUtc });
        b.HasIndex(x => x.TurnoId);
    }
}

internal sealed class PuestoConfiguracion : IEntityTypeConfiguration<Puesto>
{
    public void Configure(EntityTypeBuilder<Puesto> b)
    {
        b.ToTable("Puestos");
        b.HasKey(x => x.Id);
        b.Property(x => x.Id).ValueGeneratedNever();
        b.Property(x => x.Nombre).HasMaxLength(100).IsRequired();
        b.Property(x => x.Tipo).HasConversion<string>().HasMaxLength(20);
        b.HasOne<Servicio>().WithMany().HasForeignKey(x => x.ServicioId).OnDelete(DeleteBehavior.Restrict);
        b.HasIndex(x => new { x.ServicioId, x.Nombre }).IsUnique();
    }
}

internal sealed class LineaPlanillaConfiguracion : IEntityTypeConfiguration<LineaPlanilla>
{
    public void Configure(EntityTypeBuilder<LineaPlanilla> b)
    {
        b.ToTable("LineasPlanilla");
        b.HasKey(x => x.Id);
        b.Property(x => x.Id).ValueGeneratedNever();
        b.HasOne<Servicio>().WithMany().HasForeignKey(x => x.ServicioId).OnDelete(DeleteBehavior.Restrict);
        b.HasOne<TipoTurno>().WithMany().HasForeignKey(x => x.TipoTurnoId).OnDelete(DeleteBehavior.Restrict);
        b.HasOne<Especialidad>().WithMany().HasForeignKey(x => x.EspecialidadId).OnDelete(DeleteBehavior.Restrict);
        b.HasOne<Puesto>().WithMany().HasForeignKey(x => x.PuestoId).OnDelete(DeleteBehavior.Restrict);
        b.HasIndex(x => new { x.ServicioId, x.DiaSemana });
    }
}
