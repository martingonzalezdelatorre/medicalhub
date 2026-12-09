using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MedicalHub.Infrastructure.Persistencia.Migraciones
{
    /// <inheritdoc />
    public partial class CambiosTurno : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "AprobacionAutomaticaCambios",
                table: "Organizaciones",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.CreateTable(
                name: "CambiosTurno",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    SolicitanteId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    CompaneroId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    AsignacionOrigenId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    AsignacionDestinoId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    Estado = table.Column<string>(type: "nvarchar(24)", maxLength: 24, nullable: false),
                    Motivo = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: true),
                    FechaSolicitud = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: false),
                    FechaRespuesta = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: true),
                    MotivoRespuesta = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: true),
                    FechaDecision = table.Column<DateTimeOffset>(type: "datetimeoffset", nullable: true),
                    DecididoPorUsuarioId = table.Column<Guid>(type: "uniqueidentifier", nullable: true),
                    MotivoDecision = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: true),
                    AprobadoAutomaticamente = table.Column<bool>(type: "bit", nullable: false),
                    VersionFila = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: false),
                    OrganizacionId = table.Column<Guid>(type: "uniqueidentifier", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_CambiosTurno", x => x.Id);
                    table.ForeignKey(
                        name: "FK_CambiosTurno_Asignaciones_AsignacionDestinoId",
                        column: x => x.AsignacionDestinoId,
                        principalTable: "Asignaciones",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_CambiosTurno_Asignaciones_AsignacionOrigenId",
                        column: x => x.AsignacionOrigenId,
                        principalTable: "Asignaciones",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_CambiosTurno_Profesionales_CompaneroId",
                        column: x => x.CompaneroId,
                        principalTable: "Profesionales",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_CambiosTurno_Profesionales_SolicitanteId",
                        column: x => x.SolicitanteId,
                        principalTable: "Profesionales",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_CambiosTurno_AsignacionDestinoId",
                table: "CambiosTurno",
                column: "AsignacionDestinoId");

            migrationBuilder.CreateIndex(
                name: "IX_CambiosTurno_AsignacionOrigenId",
                table: "CambiosTurno",
                column: "AsignacionOrigenId");

            migrationBuilder.CreateIndex(
                name: "IX_CambiosTurno_CompaneroId_Estado",
                table: "CambiosTurno",
                columns: new[] { "CompaneroId", "Estado" });

            migrationBuilder.CreateIndex(
                name: "IX_CambiosTurno_OrganizacionId_Estado",
                table: "CambiosTurno",
                columns: new[] { "OrganizacionId", "Estado" });

            migrationBuilder.CreateIndex(
                name: "IX_CambiosTurno_SolicitanteId_Estado",
                table: "CambiosTurno",
                columns: new[] { "SolicitanteId", "Estado" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "CambiosTurno");

            migrationBuilder.DropColumn(
                name: "AprobacionAutomaticaCambios",
                table: "Organizaciones");
        }
    }
}
