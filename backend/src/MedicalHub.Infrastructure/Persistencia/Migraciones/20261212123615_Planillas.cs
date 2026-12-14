using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MedicalHub.Infrastructure.Persistencia.Migraciones
{
    /// <inheritdoc />
    public partial class Planillas : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<Guid>(
                name: "EspecialidadId",
                table: "Turnos",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "PuestoId",
                table: "Turnos",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "EsUrgencia",
                table: "TiposTurno",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.CreateTable(
                name: "Puestos",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ServicioId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Nombre = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Tipo = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    Activo = table.Column<bool>(type: "bit", nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Puestos", x => x.Id);
                    table.ForeignKey(
                        name: "FK_Puestos_Servicios_ServicioId",
                        column: x => x.ServicioId,
                        principalTable: "Servicios",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "LineasPlanilla",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    ServicioId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    DiaSemana = table.Column<int>(type: "int", nullable: false),
                    TipoTurnoId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    EspecialidadId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    PuestoId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_LineasPlanilla", x => x.Id);
                    table.ForeignKey(
                        name: "FK_LineasPlanilla_Especialidades_EspecialidadId",
                        column: x => x.EspecialidadId,
                        principalTable: "Especialidades",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_LineasPlanilla_Puestos_PuestoId",
                        column: x => x.PuestoId,
                        principalTable: "Puestos",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_LineasPlanilla_Servicios_ServicioId",
                        column: x => x.ServicioId,
                        principalTable: "Servicios",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_LineasPlanilla_TiposTurno_TipoTurnoId",
                        column: x => x.TipoTurnoId,
                        principalTable: "TiposTurno",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Turnos_EspecialidadId",
                table: "Turnos",
                column: "EspecialidadId");

            migrationBuilder.CreateIndex(
                name: "IX_Turnos_PuestoId_Fecha_TipoTurnoId",
                table: "Turnos",
                columns: new[] { "PuestoId", "Fecha", "TipoTurnoId" },
                unique: true,
                filter: "[PuestoId] IS NOT NULL");

            migrationBuilder.CreateIndex(
                name: "IX_LineasPlanilla_EspecialidadId",
                table: "LineasPlanilla",
                column: "EspecialidadId");

            migrationBuilder.CreateIndex(
                name: "IX_LineasPlanilla_PuestoId",
                table: "LineasPlanilla",
                column: "PuestoId");

            migrationBuilder.CreateIndex(
                name: "IX_LineasPlanilla_ServicioId_DiaSemana",
                table: "LineasPlanilla",
                columns: new[] { "ServicioId", "DiaSemana" });

            migrationBuilder.CreateIndex(
                name: "IX_LineasPlanilla_TipoTurnoId",
                table: "LineasPlanilla",
                column: "TipoTurnoId");

            migrationBuilder.CreateIndex(
                name: "IX_Puestos_ServicioId_Nombre",
                table: "Puestos",
                columns: new[] { "ServicioId", "Nombre" },
                unique: true);

            migrationBuilder.AddForeignKey(
                name: "FK_Turnos_Especialidades_EspecialidadId",
                table: "Turnos",
                column: "EspecialidadId",
                principalTable: "Especialidades",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);

            migrationBuilder.AddForeignKey(
                name: "FK_Turnos_Puestos_PuestoId",
                table: "Turnos",
                column: "PuestoId",
                principalTable: "Puestos",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Turnos_Especialidades_EspecialidadId",
                table: "Turnos");

            migrationBuilder.DropForeignKey(
                name: "FK_Turnos_Puestos_PuestoId",
                table: "Turnos");

            migrationBuilder.DropTable(
                name: "LineasPlanilla");

            migrationBuilder.DropTable(
                name: "Puestos");

            migrationBuilder.DropIndex(
                name: "IX_Turnos_EspecialidadId",
                table: "Turnos");

            migrationBuilder.DropIndex(
                name: "IX_Turnos_PuestoId_Fecha_TipoTurnoId",
                table: "Turnos");

            migrationBuilder.DropColumn(
                name: "EspecialidadId",
                table: "Turnos");

            migrationBuilder.DropColumn(
                name: "PuestoId",
                table: "Turnos");

            migrationBuilder.DropColumn(
                name: "EsUrgencia",
                table: "TiposTurno");
        }
    }
}
