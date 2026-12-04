using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace CitaSalud.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddAseguradora : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Aseguradora",
                table: "Pacientes");

            migrationBuilder.AlterColumn<string>(
                name: "Documento",
                table: "Pacientes",
                type: "nvarchar(20)",
                maxLength: 20,
                nullable: false,
                comment: "RIF venezolano",
                oldClrType: typeof(string),
                oldType: "nvarchar(20)",
                oldMaxLength: 20,
                oldComment: "Cédula / DNI");

            migrationBuilder.AddColumn<int>(
                name: "AseguradoraId",
                table: "Pacientes",
                type: "int",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "Aseguradoras",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    Nombre = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    Activo = table.Column<bool>(type: "bit", nullable: false, defaultValue: true),
                    FechaRegistro = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Aseguradoras", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Pacientes_AseguradoraId",
                table: "Pacientes",
                column: "AseguradoraId");

            migrationBuilder.CreateIndex(
                name: "IX_Aseguradoras_Nombre",
                table: "Aseguradoras",
                column: "Nombre",
                unique: true);

            migrationBuilder.AddForeignKey(
                name: "FK_Pacientes_Aseguradoras_AseguradoraId",
                table: "Pacientes",
                column: "AseguradoraId",
                principalTable: "Aseguradoras",
                principalColumn: "Id",
                onDelete: ReferentialAction.SetNull);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Pacientes_Aseguradoras_AseguradoraId",
                table: "Pacientes");

            migrationBuilder.DropTable(
                name: "Aseguradoras");

            migrationBuilder.DropIndex(
                name: "IX_Pacientes_AseguradoraId",
                table: "Pacientes");

            migrationBuilder.DropColumn(
                name: "AseguradoraId",
                table: "Pacientes");

            migrationBuilder.AlterColumn<string>(
                name: "Documento",
                table: "Pacientes",
                type: "nvarchar(20)",
                maxLength: 20,
                nullable: false,
                comment: "Cédula / DNI",
                oldClrType: typeof(string),
                oldType: "nvarchar(20)",
                oldMaxLength: 20,
                oldComment: "RIF venezolano");

            migrationBuilder.AddColumn<string>(
                name: "Aseguradora",
                table: "Pacientes",
                type: "nvarchar(100)",
                maxLength: 100,
                nullable: true);
        }
    }
}
