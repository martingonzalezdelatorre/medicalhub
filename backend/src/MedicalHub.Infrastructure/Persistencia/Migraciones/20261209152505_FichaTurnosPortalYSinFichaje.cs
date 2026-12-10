using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MedicalHub.Infrastructure.Persistencia.Migraciones
{
    /// <inheritdoc />
    public partial class FichaTurnosPortalYSinFichaje : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_TurnosExtra_Fichajes_FichajeId",
                table: "TurnosExtra");

            migrationBuilder.DropTable(
                name: "PausasFichaje");

            migrationBuilder.DropTable(
                name: "Fichajes");

            migrationBuilder.DropIndex(
                name: "IX_TurnosExtra_FichajeId",
                table: "TurnosExtra");

            migrationBuilder.DropColumn(
                name: "FichajeId",
                table: "TurnosExtra");

            migrationBuilder.DropColumn(
                name: "MinutosDescontados",
                table: "TurnosExtra");

            migrationBuilder.DropColumn(
                name: "Latitud",
                table: "Centros");

            migrationBuilder.DropColumn(
                name: "Longitud",
                table: "Centros");

            migrationBuilder.DropColumn(
                name: "RadioMetros",
                table: "Centros");

            migrationBuilder.AddColumn<string>(
                name: "Color",
                table: "TiposTurno",
                type: "nvarchar(7)",
                maxLength: 7,
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "DescansoMinutos",
                table: "TiposTurno",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<int>(
                name: "DiasSemana",
                table: "TiposTurno",
                type: "int",
                nullable: false,
                defaultValue: 127);

            migrationBuilder.AddColumn<string>(
                name: "Naturaleza",
                table: "TiposTurno",
                type: "nvarchar(30)",
                maxLength: 30,
                nullable: false,
                defaultValue: "Ordinario");

            // Los tipos que ya estaban marcados como guardia pasan a guardia de presencia (se puede cambiar a localizada).
            migrationBuilder.Sql("EXEC(N'UPDATE TiposTurno SET Naturaleza = ''GuardiaPresencia'' WHERE EsGuardia = 1')");

            migrationBuilder.AddColumn<DateOnly>(
                name: "FechaIncorporacion",
                table: "Profesionales",
                type: "date",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "HorasObjetivoMes",
                table: "Profesionales",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "JornadaHorasSemana",
                table: "Profesionales",
                type: "decimal(5,2)",
                precision: 5,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Observaciones",
                table: "Profesionales",
                type: "nvarchar(2000)",
                maxLength: 2000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Preferencias",
                table: "Profesionales",
                type: "nvarchar(1000)",
                maxLength: 1000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Situacion",
                table: "Profesionales",
                type: "nvarchar(20)",
                maxLength: 20,
                nullable: false,
                defaultValue: "Activo");

            migrationBuilder.AddColumn<string>(
                name: "TipoContrato",
                table: "Profesionales",
                type: "nvarchar(100)",
                maxLength: 100,
                nullable: true);

            migrationBuilder.CreateTable(
                name: "LecturasCuadrante",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    CuadranteId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ProfesionalId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Version = table.Column<int>(type: "int", nullable: false),
                    Fecha = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true)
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

            migrationBuilder.CreateIndex(
                name: "IX_LecturasCuadrante_CuadranteId_ProfesionalId_Version",
                table: "LecturasCuadrante",
                columns: new[] { "CuadranteId", "ProfesionalId", "Version" },
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "LecturasCuadrante");

            migrationBuilder.DropColumn(
                name: "Color",
                table: "TiposTurno");

            migrationBuilder.DropColumn(
                name: "DescansoMinutos",
                table: "TiposTurno");

            migrationBuilder.DropColumn(
                name: "DiasSemana",
                table: "TiposTurno");

            migrationBuilder.DropColumn(
                name: "Naturaleza",
                table: "TiposTurno");

            migrationBuilder.DropColumn(
                name: "FechaIncorporacion",
                table: "Profesionales");

            migrationBuilder.DropColumn(
                name: "HorasObjetivoMes",
                table: "Profesionales");

            migrationBuilder.DropColumn(
                name: "JornadaHorasSemana",
                table: "Profesionales");

            migrationBuilder.DropColumn(
                name: "Observaciones",
                table: "Profesionales");

            migrationBuilder.DropColumn(
                name: "Preferencias",
                table: "Profesionales");

            migrationBuilder.DropColumn(
                name: "Situacion",
                table: "Profesionales");

            migrationBuilder.DropColumn(
                name: "TipoContrato",
                table: "Profesionales");

            migrationBuilder.AddColumn<Guid>(
                name: "FichajeId",
                table: "TurnosExtra",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "MinutosDescontados",
                table: "TurnosExtra",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<double>(
                name: "Latitud",
                table: "Centros",
                type: "float",
                nullable: true);

            migrationBuilder.AddColumn<double>(
                name: "Longitud",
                table: "Centros",
                type: "float",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "RadioMetros",
                table: "Centros",
                type: "int",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "Fichajes",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    AsignacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    EntradaFueraDeZona = table.Column<bool>(type: "bit", nullable: true),
                    EntradaLatitud = table.Column<double>(type: "float", nullable: true),
                    EntradaLongitud = table.Column<double>(type: "float", nullable: true),
                    EntradaPrecisionMetros = table.Column<double>(type: "float", nullable: true),
                    Estado = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    FinUtc = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: true),
                    InicioUtc = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    ProfesionalId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    SalidaFueraDeZona = table.Column<bool>(type: "bit", nullable: true),
                    SalidaLatitud = table.Column<double>(type: "float", nullable: true),
                    SalidaLongitud = table.Column<double>(type: "float", nullable: true),
                    SalidaPrecisionMetros = table.Column<double>(type: "float", nullable: true),
                    ServicioId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Fichajes", x => x.Id);
                    table.ForeignKey(
                        name: "FK_Fichajes_Asignaciones_AsignacionId",
                        column: x => x.AsignacionId,
                        principalTable: "Asignaciones",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_Fichajes_Profesionales_ProfesionalId",
                        column: x => x.ProfesionalId,
                        principalTable: "Profesionales",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "PausasFichaje",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    FichajeId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FinUtc = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: true),
                    InicioUtc = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_PausasFichaje", x => x.Id);
                    table.ForeignKey(
                        name: "FK_PausasFichaje_Fichajes_FichajeId",
                        column: x => x.FichajeId,
                        principalTable: "Fichajes",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_TurnosExtra_FichajeId",
                table: "TurnosExtra",
                column: "FichajeId",
                unique: true,
                filter: "[FichajeId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_Fichajes_AsignacionId",
                table: "Fichajes",
                column: "AsignacionId");

            migrationBuilder.CreateIndex(
                name: "IX_Fichajes_OrganizacionId_ProfesionalId_InicioUtc",
                table: "Fichajes",
                columns: new[] { "OrganizacionId", "ProfesionalId", "InicioUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_Fichajes_ProfesionalId",
                table: "Fichajes",
                column: "ProfesionalId",
                unique: true,
                filter: "[Estado] IN ('EnCurso', 'EnPausa')");

            migrationBuilder.CreateIndex(
                name: "IX_PausasFichaje_FichajeId",
                table: "PausasFichaje",
                column: "FichajeId");

            migrationBuilder.AddForeignKey(
                name: "FK_TurnosExtra_Fichajes_FichajeId",
                table: "TurnosExtra",
                column: "FichajeId",
                principalTable: "Fichajes",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);
        }
    }
}
