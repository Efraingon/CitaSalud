using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace CitaSalud.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddRecetasMedicasYEspecialidadesMultiples : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "DoctorEspecialidades",
                columns: table => new
                {
                    DoctorId = table.Column<int>(type: "int", nullable: false),
                    EspecialidadId = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_DoctorEspecialidades", x => new { x.DoctorId, x.EspecialidadId });
                    table.ForeignKey(
                        name: "FK_DoctorEspecialidades_Doctores_DoctorId",
                        column: x => x.DoctorId,
                        principalTable: "Doctores",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                    table.ForeignKey(
                        name: "FK_DoctorEspecialidades_Especialidades_EspecialidadId",
                        column: x => x.EspecialidadId,
                        principalTable: "Especialidades",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            // Conserva la especialidad principal de cada doctor antes de retirar
            // la FK legacy. Las especialidades adicionales se gestionan desde la tabla puente.
            migrationBuilder.Sql(
                "INSERT INTO [DoctorEspecialidades] ([DoctorId], [EspecialidadId]) " +
                "SELECT [Id], [EspecialidadId] FROM [Doctores]");

            migrationBuilder.DropForeignKey(
                name: "FK_Doctores_Especialidades_EspecialidadId",
                table: "Doctores");

            migrationBuilder.DropIndex(
                name: "IX_Doctores_EspecialidadId",
                table: "Doctores");

            migrationBuilder.DropColumn(
                name: "EspecialidadId",
                table: "Doctores");

            migrationBuilder.CreateTable(
                name: "RecetasMedicas",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    ConsultaId = table.Column<int>(type: "int", nullable: false),
                    FechaEmision = table.Column<DateTime>(type: "datetime2", nullable: false),
                    Indicaciones = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: true),
                    RowVersion = table.Column<byte[]>(type: "varbinary(max)", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RecetasMedicas", x => x.Id);
                    table.ForeignKey(
                        name: "FK_RecetasMedicas_Consultas_ConsultaId",
                        column: x => x.ConsultaId,
                        principalTable: "Consultas",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "MedicamentosRecetados",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    RecetaMedicaId = table.Column<int>(type: "int", nullable: false),
                    Nombre = table.Column<string>(type: "nvarchar(150)", maxLength: 150, nullable: false),
                    Dosis = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    ViaAdministracion = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    Frecuencia = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Duracion = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: true),
                    Cantidad = table.Column<int>(type: "int", nullable: true),
                    Orden = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MedicamentosRecetados", x => x.Id);
                    table.ForeignKey(
                        name: "FK_MedicamentosRecetados_RecetasMedicas_RecetaMedicaId",
                        column: x => x.RecetaMedicaId,
                        principalTable: "RecetasMedicas",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_DoctorEspecialidades_EspecialidadId",
                table: "DoctorEspecialidades",
                column: "EspecialidadId");

            migrationBuilder.CreateIndex(
                name: "IX_MedicamentosRecetados_RecetaMedicaId",
                table: "MedicamentosRecetados",
                column: "RecetaMedicaId");

            migrationBuilder.CreateIndex(
                name: "IX_RecetasMedicas_Consulta_Fecha",
                table: "RecetasMedicas",
                columns: new[] { "ConsultaId", "FechaEmision" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "MedicamentosRecetados");

            migrationBuilder.DropTable(
                name: "RecetasMedicas");

            migrationBuilder.AddColumn<int>(
                name: "EspecialidadId",
                table: "Doctores",
                type: "int",
                nullable: true);

            // La FK legacy solo admite una especialidad: se recupera la primera
            // asignada. Las demás quedan documentadas como limitation del rollback.
            migrationBuilder.Sql(
                "UPDATE [d] SET [EspecialidadId] = (" +
                "SELECT MIN([de].[EspecialidadId]) FROM [DoctorEspecialidades] [de] " +
                "WHERE [de].[DoctorId] = [d].[Id]) FROM [Doctores] [d]");

            migrationBuilder.Sql(
                "UPDATE [Doctores] SET [EspecialidadId] = " +
                "(SELECT MIN([Id]) FROM [Especialidades]) " +
                "WHERE [EspecialidadId] IS NULL");

            migrationBuilder.AlterColumn<int>(
                name: "EspecialidadId",
                table: "Doctores",
                type: "int",
                nullable: false,
                oldClrType: typeof(int),
                oldType: "int",
                oldNullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_Doctores_EspecialidadId",
                table: "Doctores",
                column: "EspecialidadId");

            migrationBuilder.AddForeignKey(
                name: "FK_Doctores_Especialidades_EspecialidadId",
                table: "Doctores",
                column: "EspecialidadId",
                principalTable: "Especialidades",
                principalColumn: "Id",
                onDelete: ReferentialAction.Restrict);

            migrationBuilder.DropTable(
                name: "DoctorEspecialidades");
        }
    }
}
