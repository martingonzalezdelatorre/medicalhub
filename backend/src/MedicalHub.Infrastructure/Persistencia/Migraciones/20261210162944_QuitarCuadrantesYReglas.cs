using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MedicalHub.Infrastructure.Persistencia.Migraciones
{
    /// <inheritdoc />
    public partial class QuitarCuadrantesYReglas : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // Los avisos de «cuadrante publicado» ya no tienen tipo válido en el modelo.
            migrationBuilder.Sql("DELETE FROM [Notificaciones] WHERE [Tipo] = N'CuadrantePublicado';");

            migrationBuilder.DropForeignKey(
                name: "FK_Turnos_Cuadrantes_CuadranteId",
                table: "Turnos");

            migrationBuilder.DropTable(
                name: "ExcepcionesRegla");

            migrationBuilder.DropTable(
                name: "LecturasCuadrante");

            migrationBuilder.DropTable(
                name: "PlantillaLineas");

            migrationBuilder.DropTable(
                name: "ReglasPlanificacion");

            migrationBuilder.DropTable(
                name: "VersionesCuadrante");

            migrationBuilder.DropTable(
                name: "PlantillasCuadrante");

            migrationBuilder.DropTable(
                name: "Cuadrantes");

            migrationBuilder.DropIndex(
                name: "IX_Turnos_CuadranteId_TipoTurnoId_Fecha",
                table: "Turnos");

            migrationBuilder.DropColumn(
                name: "CuadranteId",
                table: "Turnos");

            migrationBuilder.DropColumn(
                name: "ConfiguracionReglas",
                table: "Servicios");

            migrationBuilder.CreateIndex(
                name: "IX_Turnos_ServicioId_TipoTurnoId_Fecha",
                table: "Turnos",
                columns: new[] { "ServicioId", "TipoTurnoId", "Fecha" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Turnos_ServicioId_TipoTurnoId_Fecha",
                table: "Turnos");

            migrationBuilder.AddColumn<Guid>(
                name: "CuadranteId",
                table: "Turnos",
                type: "uniqueidentifier",
                nullable: false,
                defaultValue: new Guid("00000000-0000-0000-0000-000000000000"));

            migrationBuilder.AddColumn<string>(
                name: "ConfiguracionReglas",
                table: "Servicios",
                type: "nvarchar(4000)",
                maxLength: 4000,
                nullable: true);

            migrationBuilder.CreateTable(
                name: "Cuadrantes",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Desde = table.Column<DateOnly>(type: "date", nullable: false),
                    Estado = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    FechaCreacion = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    FechaPublicacion = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: true),
                    Hasta = table.Column<DateOnly>(type: "date", nullable: false),
                    Nombre = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    PublicadoPorUsuarioId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    ServicioId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Version = table.Column<int>(type: "int", nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Cuadrantes", x => x.Id);
                    table.ForeignKey(
                        name: "FK_Cuadrantes_Servicios_ServicioId",
                        column: x => x.ServicioId,
                        principalTable: "Servicios",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "ExcepcionesRegla",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    AsignacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    AutorizadaPorUsuarioId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ClaveRegla = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    Codigo = table.Column<string>(type: "nvarchar(60)", maxLength: 60, nullable: false),
                    Fecha = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    Justificacion = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: false),
                    Mensaje = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    ProfesionalId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ReglaId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    TurnoId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ExcepcionesRegla", x => x.Id);
                    table.ForeignKey(
                        name: "FK_ExcepcionesRegla_Asignaciones_AsignacionId",
                        column: x => x.AsignacionId,
                        principalTable: "Asignaciones",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_ExcepcionesRegla_Profesionales_ProfesionalId",
                        column: x => x.ProfesionalId,
                        principalTable: "Profesionales",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_ExcepcionesRegla_Turnos_TurnoId",
                        column: x => x.TurnoId,
                        principalTable: "Turnos",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "PlantillasCuadrante",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    DiasPeriodo = table.Column<int>(type: "int", nullable: false),
                    FechaCreacion = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    Nombre = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    ServicioId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_PlantillasCuadrante", x => x.Id);
                    table.ForeignKey(
                        name: "FK_PlantillasCuadrante_Servicios_ServicioId",
                        column: x => x.ServicioId,
                        principalTable: "Servicios",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "ReglasPlanificacion",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Activa = table.Column<bool>(type: "bit", nullable: false),
                    Descripcion = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true),
                    ExcepcionRequiereAdministrador = table.Column<bool>(type: "bit", nullable: false),
                    FechaCreacion = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    Fundamento = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: true),
                    Nombre = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    ParametrosJson = table.Column<string>(type: "nvarchar(2000)", maxLength: 2000, nullable: true),
                    PermiteExcepcion = table.Column<bool>(type: "bit", nullable: false),
                    RevisadaEl = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: true),
                    RevisadaPorUsuarioId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    ServicioId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    Severidad = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    Tipo = table.Column<string>(type: "nvarchar(40)", maxLength: 40, nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_ReglasPlanificacion", x => x.Id);
                    table.ForeignKey(
                        name: "FK_ReglasPlanificacion_Servicios_ServicioId",
                        column: x => x.ServicioId,
                        principalTable: "Servicios",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "LecturasCuadrante",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    CuadranteId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Fecha = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    ProfesionalId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Version = table.Column<int>(type: "int", nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_LecturasCuadrante", x => x.Id);
                    table.ForeignKey(
                        name: "FK_LecturasCuadrante_Cuadrantes_CuadranteId",
                        column: x => x.CuadranteId,
                        principalTable: "Cuadrantes",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "VersionesCuadrante",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ContenidoJson = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    CuadranteId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FechaPublicacion = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    Numero = table.Column<int>(type: "int", nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    PlazasCubiertas = table.Column<int>(type: "int", nullable: false),
                    PlazasTotales = table.Column<int>(type: "int", nullable: false),
                    TotalTurnos = table.Column<int>(type: "int", nullable: false),
                    UsuarioId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_VersionesCuadrante", x => x.Id);
                    table.ForeignKey(
                        name: "FK_VersionesCuadrante_Cuadrantes_CuadranteId",
                        column: x => x.CuadranteId,
                        principalTable: "Cuadrantes",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "PlantillaLineas",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    CategoriaProfesionalId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    DiaOffset = table.Column<int>(type: "int", nullable: false),
                    NumeroPlazas = table.Column<int>(type: "int", nullable: false),
                    PlantillaId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    TipoTurnoId = table.Column<Guid>(type: "uniqueidentifier", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_PlantillaLineas", x => x.Id);
                    table.ForeignKey(
                        name: "FK_PlantillaLineas_CategoriasProfesionales_CategoriaProfesionalId",
                        column: x => x.CategoriaProfesionalId,
                        principalTable: "CategoriasProfesionales",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_PlantillaLineas_PlantillasCuadrante_PlantillaId",
                        column: x => x.PlantillaId,
                        principalTable: "PlantillasCuadrante",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_PlantillaLineas_TiposTurno_TipoTurnoId",
                        column: x => x.TipoTurnoId,
                        principalTable: "TiposTurno",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Turnos_CuadranteId_TipoTurnoId_Fecha",
                table: "Turnos",
                columns: new[] { "CuadranteId", "TipoTurnoId", "Fecha" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Cuadrantes_ServicioId_Desde_Hasta",
                table: "Cuadrantes",
                columns: new[] { "ServicioId", "Desde", "Hasta" });

            migrationBuilder.CreateIndex(
                name: "IX_ExcepcionesRegla_AsignacionId_ClaveRegla",
                table: "ExcepcionesRegla",
                columns: new[] { "AsignacionId", "ClaveRegla" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_ExcepcionesRegla_OrganizacionId_Fecha",
                table: "ExcepcionesRegla",
                columns: new[] { "OrganizacionId", "Fecha" });

            migrationBuilder.CreateIndex(
                name: "IX_ExcepcionesRegla_ProfesionalId",
                table: "ExcepcionesRegla",
                column: "ProfesionalId");

            migrationBuilder.CreateIndex(
                name: "IX_ExcepcionesRegla_TurnoId",
                table: "ExcepcionesRegla",
                column: "TurnoId");

            migrationBuilder.CreateIndex(
                name: "IX_LecturasCuadrante_CuadranteId_ProfesionalId_Version",
                table: "LecturasCuadrante",
                columns: new[] { "CuadranteId", "ProfesionalId", "Version" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_PlantillaLineas_CategoriaProfesionalId",
                table: "PlantillaLineas",
                column: "CategoriaProfesionalId");

            migrationBuilder.CreateIndex(
                name: "IX_PlantillaLineas_PlantillaId",
                table: "PlantillaLineas",
                column: "PlantillaId");

            migrationBuilder.CreateIndex(
                name: "IX_PlantillaLineas_TipoTurnoId",
                table: "PlantillaLineas",
                column: "TipoTurnoId");

            migrationBuilder.CreateIndex(
                name: "IX_PlantillasCuadrante_ServicioId_Nombre",
                table: "PlantillasCuadrante",
                columns: new[] { "ServicioId", "Nombre" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_ReglasPlanificacion_OrganizacionId_Tipo",
                table: "ReglasPlanificacion",
                columns: new[] { "OrganizacionId", "Tipo" });

            migrationBuilder.CreateIndex(
                name: "IX_ReglasPlanificacion_ServicioId",
                table: "ReglasPlanificacion",
                column: "ServicioId");

            migrationBuilder.CreateIndex(
                name: "IX_VersionesCuadrante_CuadranteId_Numero",
                table: "VersionesCuadrante",
                columns: new[] { "CuadranteId", "Numero" },
                unique: true);

            migrationBuilder.AddForeignKey(
                name: "FK_Turnos_Cuadrantes_CuadranteId",
                table: "Turnos",
                column: "CuadranteId",
                principalTable: "Cuadrantes",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);
        }
    }
}
