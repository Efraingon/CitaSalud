using Microsoft.EntityFrameworkCore;
using CitaSalud.Domain.Entities;
using CitaSalud.Domain.Enums;

namespace CitaSalud.Infrastructure.Persistence;

public class ApplicationDbContext : DbContext
{
    public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
        : base(options)
    {
    }

    public DbSet<Especialidad> Especialidades { get; set; }
    public DbSet<Doctor> Doctores { get; set; }
    public DbSet<Usuario> Usuarios { get; set; }
    public DbSet<DoctorEspecialidad> DoctorEspecialidades { get; set; }
    public DbSet<Paciente> Pacientes { get; set; }
    public DbSet<Aseguradora> Aseguradoras { get; set; }
    public DbSet<Consulta> Consultas { get; set; }
    public DbSet<HistoriaClinica> HistoriasClinicas { get; set; }
    public DbSet<InformeDigital> InformesDigitales { get; set; }
    public DbSet<RecetaMedica> RecetasMedicas { get; set; }
    public DbSet<MedicamentoRecetado> MedicamentosRecetados { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // === Especialidad ===
        modelBuilder.Entity<Especialidad>(entity =>
        {
            entity.ToTable("Especialidades");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Nombre)
                .HasMaxLength(150)
                .IsRequired();
            entity.Property(e => e.Activo)
                .HasDefaultValue(true);
            entity.HasIndex(e => e.Nombre, "IX_Especialidades_Nombre")
                .IsUnique();
        });

        // === Doctor ===
        modelBuilder.Entity<Doctor>(entity =>
        {
            entity.ToTable("Doctores");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Nombre)
                .HasMaxLength(150)
                .IsRequired();
            entity.Property(e => e.LicenciaMedica)
                .HasMaxLength(50)
                .IsRequired();
            entity.Property(e => e.Telefono)
                .HasMaxLength(20)
                .IsRequired(false);
            entity.Property(e => e.Estado)
                .HasDefaultValue(true);
            entity.HasIndex(e => e.LicenciaMedica, "IX_Doctores_LicenciaMedica")
                .IsUnique();

            // La relación con especialidades se configura mediante DoctorEspecialidad.
        });

        // === Usuario ===
        modelBuilder.Entity<Usuario>(entity =>
        {
            entity.ToTable("Usuarios");
            entity.HasKey(e => e.Id);

            entity.Property(e => e.NombreUsuario)
                .HasMaxLength(80)
                .IsRequired();
            entity.Property(e => e.NombreCompleto)
                .HasMaxLength(150)
                .IsRequired();
            entity.Property(e => e.Correo)
                .HasMaxLength(150)
                .IsRequired(false);
            entity.Property(e => e.Telefono)
                .HasMaxLength(20)
                .IsRequired(false);
            entity.Property(e => e.ContrasenaHash)
                .HasMaxLength(128)
                .IsRequired();
            entity.Property(e => e.ContrasenaSalt)
                .HasMaxLength(64)
                .IsRequired();
            entity.Property(e => e.Rol)
                .HasConversion<int>()
                .IsRequired();
            entity.Property(e => e.DoctorId)
                .IsRequired();
            entity.Property(e => e.Estado)
                .HasDefaultValue(true);
            entity.Property(e => e.FechaRegistro)
                .IsRequired();
            entity.Property(e => e.UltimoAcceso)
                .IsRequired(false);
            entity.Property(e => e.RequiereCambiarContrasena)
                .HasDefaultValue(false);

            // Permite una unicidad insensible a mayúsculas/minúsculas sin
            // modificar el nombre que muestra la UI.
            entity.Property(e => e.NombreUsuarioNormalizado)
                .HasMaxLength(80)
                .IsRequired();

            entity.HasIndex(e => e.NombreUsuario, "IX_Usuarios_NombreUsuario")
                .IsUnique();
            entity.HasIndex(e => e.NombreUsuarioNormalizado, "IX_Usuarios_NombreUsuarioNormalizado")
                .IsUnique();
            entity.HasIndex(e => e.DoctorId, "IX_Usuarios_DoctorId");

            entity.HasOne(e => e.Doctor)
                .WithMany(d => d.Usuarios)
                .HasForeignKey(e => e.DoctorId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // === DoctorEspecialidad ===
        modelBuilder.Entity<DoctorEspecialidad>(entity =>
        {
            entity.ToTable("DoctorEspecialidades");
            entity.HasKey(e => new { e.DoctorId, e.EspecialidadId });

            entity.HasOne(e => e.Doctor)
                .WithMany(d => d.DoctorEspecialidades)
                .HasForeignKey(e => e.DoctorId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(e => e.Especialidad)
                .WithMany(s => s.DoctorEspecialidades)
                .HasForeignKey(e => e.EspecialidadId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasIndex(e => e.EspecialidadId)
                .HasDatabaseName("IX_DoctorEspecialidades_EspecialidadId");
        });

        // === Aseguradora ===
        modelBuilder.Entity<Aseguradora>(entity =>
        {
            entity.ToTable("Aseguradoras");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Nombre)
                .HasMaxLength(150)
                .IsRequired();
            entity.Property(e => e.Activo)
                .HasDefaultValue(true);
            entity.HasIndex(e => e.Nombre, "IX_Aseguradoras_Nombre")
                .IsUnique();
        });

        // === Paciente ===
        modelBuilder.Entity<Paciente>(entity =>
        {
            entity.ToTable("Pacientes");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Nombre)
                .HasMaxLength(150)
                .IsRequired();
            entity.Property(e => e.Documento)
                .HasMaxLength(20)
                .IsRequired()
                .HasComment("RIF venezolano");
            entity.Property(e => e.Correo)
                .HasMaxLength(100)
                .IsRequired(false);
            entity.Property(e => e.Telefono)
                .HasMaxLength(20)
                .IsRequired(false);
            entity.Property(e => e.Direccion)
                .HasMaxLength(200)
                .IsRequired(false);
            entity.Property(e => e.Sexo)
                .HasMaxLength(1)
                .HasDefaultValue("O");
            entity.Property(e => e.TipoSangre)
                .HasMaxLength(5)
                .IsRequired(false);
            entity.Property(e => e.Alergias)
                .HasMaxLength(200)
                .IsRequired(false);
            entity.Property(e => e.AseguradoraId)
                .IsRequired(false);
            entity.Property(e => e.NumeroPoliza)
                .HasMaxLength(30)
                .IsRequired(false);

            // Índices para búsqueda rápida
            entity.HasIndex(e => e.Documento, "IX_Pacientes_Documento")
                .IsUnique();
            entity.HasIndex(e => e.Correo, "IX_Pacientes_Correo")
                .IsUnique();
            entity.HasIndex(e => e.AseguradoraId, "IX_Pacientes_AseguradoraId");

            // FK a Aseguradora
            entity.HasOne(p => p.AseguradoraNav)
                .WithMany(a => a.Pacientes)
                .HasForeignKey(p => p.AseguradoraId)
                .OnDelete(DeleteBehavior.SetNull);
        });

        // === Consulta ===
        modelBuilder.Entity<Consulta>(entity =>
        {
            entity.ToTable("Consultas");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Motivo)
                .HasMaxLength(300)
                .IsRequired(false);
            // La columna es "int" en la BD (ver migración/script). NO usar HasConversion<byte>()
            // porque provoca "Unable to cast object of type 'System.Int32' to type 'System.Byte'"
            // al materializar filas existentes.
            entity.Property(e => e.Estado)
                .HasDefaultValue(EstadoConsulta.Pendiente);

            entity.Property(e => e.PesoKg)
                .HasColumnType("DECIMAL(5,2)");
            entity.Property(e => e.TallaCm)
                .HasColumnType("DECIMAL(5,2)");
            entity.Property(e => e.TemperaturaC)
                .HasColumnType("DECIMAL(4,1)");

            // Índice compuesto para búsquedas por paciente y fecha
            entity.HasIndex(e => new { e.PacienteId, e.FechaHora }, "IX_Consultas_Paciente_Fecha");
            entity.HasIndex(e => new { e.DoctorId, e.FechaHora }, "IX_Consultas_Doctor_Fecha");

            entity.HasOne(d => d.Paciente)
                .WithMany(p => p.Consultas)
                .HasForeignKey(d => d.PacienteId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(d => d.Doctor)
                .WithMany(d => d.Consultas)
                .HasForeignKey(d => d.DoctorId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasMany(c => c.Recetas)
                .WithOne(r => r.Consulta)
                .HasForeignKey(r => r.ConsultaId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        // === HistoriaClinica ===
        modelBuilder.Entity<HistoriaClinica>(entity =>
        {
            entity.ToTable("HistoriasClinicas");
            entity.HasKey(e => e.Id);

            entity.HasOne(h => h.Consulta)
                .WithOne(c => c.HistoriaClinica)
                .HasForeignKey<HistoriaClinica>(h => h.ConsultaId)
                .OnDelete(DeleteBehavior.Cascade);

            entity.HasOne(h => h.Paciente)
                .WithMany(p => p.Historias)
                .HasForeignKey(h => h.PacienteId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        // === RecetaMedica ===
        modelBuilder.Entity<RecetaMedica>(entity =>
        {
            entity.ToTable("RecetasMedicas");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Indicaciones)
                .HasMaxLength(1000)
                .IsRequired(false);
            entity.HasIndex(e => new { e.ConsultaId, e.FechaEmision })
                .HasDatabaseName("IX_RecetasMedicas_Consulta_Fecha");
        });

        // === MedicamentoRecetado ===
        modelBuilder.Entity<MedicamentoRecetado>(entity =>
        {
            entity.ToTable("MedicamentosRecetados");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Nombre)
                .HasMaxLength(150)
                .IsRequired();
            entity.Property(e => e.Dosis)
                .HasMaxLength(100)
                .IsRequired();
            entity.Property(e => e.ViaAdministracion)
                .HasMaxLength(50)
                .IsRequired(false);
            entity.Property(e => e.Frecuencia)
                .HasMaxLength(100)
                .IsRequired();
            entity.Property(e => e.Duracion)
                .HasMaxLength(100)
                .IsRequired(false);
            entity.HasIndex(e => e.RecetaMedicaId)
                .HasDatabaseName("IX_MedicamentosRecetados_RecetaMedicaId");

            entity.HasOne(m => m.RecetaMedica)
                .WithMany(r => r.Medicamentos)
                .HasForeignKey(m => m.RecetaMedicaId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        // === InformeDigital ===
        modelBuilder.Entity<InformeDigital>(entity =>
        {
            entity.ToTable("InformesDigitales");
            entity.HasKey(e => e.Id);

            // Igual que Consultas.Estado: la columna es "int", sin conversión a byte.
            entity.Property(e => e.Tipo);

            entity.Property(e => e.NombreArchivo)
                .HasMaxLength(250)
                .IsRequired();

            entity.Property(e => e.ContentType)
                .HasMaxLength(100)
                .IsRequired();

            entity.Property(e => e.RutaArchivo)
                .HasMaxLength(500)
                .IsRequired(false);

            entity.Property(e => e.HashSha256)
                .HasMaxLength(64)
                .IsRequired(false);

            // Índice por paciente para listado rápido
            entity.HasIndex(e => new { e.PacienteId, e.FechaSubida }, "IX_InformesDigitales_Paciente_Fecha");

            // NoAction en Paciente->Informes para evitar "multiple cascade paths" en SQL Server:
            // Paciente->Consultas es Cascade y Consulta->Informes es SetNull; un Cascade directo
            // Paciente->Informes crea un segundo camino de acciones de borrado y SQL Server lo rechaza.
            entity.HasOne(i => i.Paciente)
                .WithMany(p => p.Informes)
                .HasForeignKey(i => i.PacienteId)
                .OnDelete(DeleteBehavior.NoAction);

            entity.HasOne(i => i.Consulta)
                .WithMany(c => c.Informes)
                .HasForeignKey(i => i.ConsultaId)
                .OnDelete(DeleteBehavior.SetNull);
        });
    }

    /// <summary>
    /// Guarda los cambios.
    /// </summary>
    public override async Task<int> SaveChangesAsync(bool acceptAllEnabled = true,
        CancellationToken cancellationToken = default)
    {
        return await base.SaveChangesAsync(acceptAllEnabled, cancellationToken);
    }
}