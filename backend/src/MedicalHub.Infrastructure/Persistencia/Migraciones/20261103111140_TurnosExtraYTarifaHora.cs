using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MedicalHub.Infrastructure.Persistencia.Migraciones
{
    /// <inheritdoc />
    public partial class TurnosExtraYTarifaHora : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AlterColumn<Guid>(
                name: "AsignacionId",
                table: "Fichajes",
                type: "uniqueidentifier",
                nullable: true,
                oldClrType: typeof(Guid),
                oldType: "uniqueidentifier");

            migrationBuilder.AddColumn<Guid>(
                name: "ServicioId",
                table: "Fichajes",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "TarifasHora",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    CategoriaProfesionalId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ImportePorHora = table.Column<decimal>(type: "decimal(10,2)", precision: 10, scale: 2, nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_TarifasHora", x => x.Id);
                    table.ForeignKey(
                        name: "FK_TarifasHora_CategoriasProfesionales_CategoriaProfesionalId",
                        column: x => x.CategoriaProfesionalId,
                        principalTable: "CategoriasProfesionales",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "TurnosExtra",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ProfesionalId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ServicioId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Fecha = table.Column<DateOnly>(type: "date", nullable: false),
                    InicioUtc = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    FinUtc = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    MinutosDescontados = table.Column<int>(type: "int", nullable: false),
                    Origen = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    Estado = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    Motivo = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: true),
                    FichajeId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    SolicitadoPorUsuarioId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FechaSolicitud = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    ResueltoPorUsuarioId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    FechaResolucion = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: true),
                    MotivoResolucion = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: true),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_TurnosExtra", x => x.Id);
                    table.ForeignKey(
                        name: "FK_TurnosExtra_Fichajes_FichajeId",
                        column: x => x.FichajeId,
                        principalTable: "Fichajes",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_TurnosExtra_Profesionales_ProfesionalId",
                        column: x => x.ProfesionalId,
                        principalTable: "Profesionales",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_TurnosExtra_Servicios_ServicioId",
                        column: x => x.ServicioId,
                        principalTable: "Servicios",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_TarifasHora_CategoriaProfesionalId",
                table: "TarifasHora",
                column: "CategoriaProfesionalId");

            migrationBuilder.CreateIndex(
                name: "IX_TarifasHora_OrganizacionId_CategoriaProfesionalId",
                table: "TarifasHora",
                columns: new[] { "OrganizacionId", "CategoriaProfesionalId" },
                unique: true,
                filter: "[OrganizacionId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_TurnosExtra_FichajeId",
                table: "TurnosExtra",
                column: "FichajeId",
                unique: true,
                filter: "[FichajeId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_TurnosExtra_OrganizacionId_Estado",
                table: "TurnosExtra",
                columns: new[] { "OrganizacionId", "Estado" });

            migrationBuilder.CreateIndex(
                name: "IX_TurnosExtra_OrganizacionId_ProfesionalId_InicioUtc",
                table: "TurnosExtra",
                columns: new[] { "OrganizacionId", "ProfesionalId", "InicioUtc" });

            migrationBuilder.CreateIndex(
                name: "IX_TurnosExtra_ProfesionalId",
                table: "TurnosExtra",
                column: "ProfesionalId");

            migrationBuilder.CreateIndex(
                name: "IX_TurnosExtra_ServicioId",
                table: "TurnosExtra",
                column: "ServicioId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "TarifasHora");

            migrationBuilder.DropTable(
                name: "TurnosExtra");

            migrationBuilder.DropColumn(
                name: "ServicioId",
                table: "Fichajes");

            migrationBuilder.AlterColumn<Guid>(
                name: "AsignacionId",
                table: "Fichajes",
                type: "uniqueidentifier",
                nullable: false,
                defaultValue: new Guid("00000000-0000-0000-0000-000000000000"),
                oldClrType: typeof(Guid),
                oldType: "uniqueidentifier",
                oldNullable: true);
        }
    }
}
