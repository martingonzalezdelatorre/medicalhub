using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MedicalHub.Infrastructure.Persistencia.Migraciones
{
    /// <inheritdoc />
    public partial class RegimenSalarioYGrupo : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "Regimen",
                table: "Profesionales",
                type: "nvarchar(20)",
                maxLength: 20,
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "SalarioBrutoMensual",
                table: "Profesionales",
                type: "decimal(12,2)",
                precision: 12,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Grupo",
                table: "CategoriasProfesionales",
                type: "nvarchar(20)",
                maxLength: 20,
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Regimen",
                table: "Profesionales");

            migrationBuilder.DropColumn(
                name: "SalarioBrutoMensual",
                table: "Profesionales");

            migrationBuilder.DropColumn(
                name: "Grupo",
                table: "CategoriasProfesionales");
        }
    }
}
