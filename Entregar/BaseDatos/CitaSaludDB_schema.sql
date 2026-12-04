IF OBJECT_ID(N'[__EFMigrationsHistory]') IS NULL
BEGIN
    CREATE TABLE [__EFMigrationsHistory] (
        [MigrationId] nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32) NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
END;
GO

BEGIN TRANSACTION;
IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE TABLE [Especialidades] (
        [Id] int NOT NULL IDENTITY,
        [Nombre] nvarchar(150) NOT NULL,
        [Activo] bit NOT NULL DEFAULT CAST(1 AS bit),
        CONSTRAINT [PK_Especialidades] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE TABLE [Pacientes] (
        [Id] int NOT NULL IDENTITY,
        [Nombre] nvarchar(150) NOT NULL,
        [Documento] nvarchar(20) NOT NULL,
        [FechaNacimiento] date NOT NULL,
        [Telefono] nvarchar(20) NULL,
        [Correo] nvarchar(100) NULL,
        [Direccion] nvarchar(200) NULL,
        [Sexo] nvarchar(1) NOT NULL DEFAULT N'O',
        [TipoSangre] nvarchar(5) NULL,
        [Alergias] nvarchar(200) NULL,
        [ContactoEmergenciaNombre] nvarchar(max) NULL,
        [ContactoEmergenciaTelefono] nvarchar(max) NULL,
        [Aseguradora] nvarchar(100) NULL,
        [NumeroPoliza] nvarchar(30) NULL,
        [Activo] bit NOT NULL,
        [FechaRegistro] datetime2 NOT NULL,
        [RowVersion] varbinary(max) NOT NULL,
        CONSTRAINT [PK_Pacientes] PRIMARY KEY ([Id])
    );
    DECLARE @defaultSchema AS sysname;
    SET @defaultSchema = SCHEMA_NAME();
    DECLARE @description AS sql_variant;
    SET @description = N'Cédula / DNI';
    EXEC sp_addextendedproperty 'MS_Description', @description, 'SCHEMA', @defaultSchema, 'TABLE', N'Pacientes', 'COLUMN', N'Documento';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE TABLE [Doctores] (
        [Id] int NOT NULL IDENTITY,
        [Nombre] nvarchar(150) NOT NULL,
        [EspecialidadId] int NOT NULL,
        [LicenciaMedica] nvarchar(50) NOT NULL,
        [Telefono] nvarchar(20) NULL,
        [Correo] nvarchar(max) NULL,
        [Estado] bit NOT NULL DEFAULT CAST(1 AS bit),
        [FechaRegistro] datetime2 NOT NULL,
        [RowVersion] varbinary(max) NOT NULL,
        CONSTRAINT [PK_Doctores] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Doctores_Especialidades_EspecialidadId] FOREIGN KEY ([EspecialidadId]) REFERENCES [Especialidades] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE TABLE [Consultas] (
        [Id] int NOT NULL IDENTITY,
        [PacienteId] int NOT NULL,
        [DoctorId] int NOT NULL,
        [FechaHora] datetime2 NOT NULL,
        [Motivo] nvarchar(300) NULL,
        [Estado] int NULL DEFAULT 1,
        [PesoKg] DECIMAL(5,2) NULL,
        [TallaCm] DECIMAL(5,2) NULL,
        [PresionSistolica] smallint NULL,
        [PresionDiastolica] smallint NULL,
        [FrecuenciaCardiaca] smallint NULL,
        [TemperaturaC] DECIMAL(4,1) NULL,
        [SaturacionOxigeno] tinyint NULL,
        [FrecuenciaRespiratoria] tinyint NULL,
        [FechaCreacion] datetime2 NOT NULL,
        [RowVersion] varbinary(max) NOT NULL,
        CONSTRAINT [PK_Consultas] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Consultas_Doctores_DoctorId] FOREIGN KEY ([DoctorId]) REFERENCES [Doctores] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Consultas_Pacientes_PacienteId] FOREIGN KEY ([PacienteId]) REFERENCES [Pacientes] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE TABLE [HistoriasClinicas] (
        [Id] int NOT NULL IDENTITY,
        [ConsultaId] int NOT NULL,
        [PacienteId] int NOT NULL,
        [Fecha] datetime2 NOT NULL,
        [CodigoDiagnostico] nvarchar(max) NULL,
        [Diagnostico] nvarchar(max) NOT NULL,
        [Tratamiento] nvarchar(max) NULL,
        [NotasMedicas] nvarchar(max) NULL,
        [RowVersion] varbinary(max) NOT NULL,
        CONSTRAINT [PK_HistoriasClinicas] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_HistoriasClinicas_Consultas_ConsultaId] FOREIGN KEY ([ConsultaId]) REFERENCES [Consultas] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_HistoriasClinicas_Pacientes_PacienteId] FOREIGN KEY ([PacienteId]) REFERENCES [Pacientes] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE TABLE [InformesDigitales] (
        [Id] int NOT NULL IDENTITY,
        [PacienteId] int NOT NULL,
        [ConsultaId] int NULL,
        [NombreArchivo] nvarchar(250) NOT NULL,
        [ContentType] nvarchar(100) NOT NULL,
        [RutaArchivo] nvarchar(500) NULL,
        [Contenido] varbinary(max) NULL,
        [TamanoBytes] bigint NOT NULL,
        [HashSha256] nvarchar(64) NULL,
        [FechaSubida] datetime2 NOT NULL,
        [Tipo] int NOT NULL,
        [SubidoPor] nvarchar(max) NULL,
        [RowVersion] varbinary(max) NOT NULL,
        CONSTRAINT [PK_InformesDigitales] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_InformesDigitales_Consultas_ConsultaId] FOREIGN KEY ([ConsultaId]) REFERENCES [Consultas] ([Id]) ON DELETE SET NULL,
        CONSTRAINT [FK_InformesDigitales_Pacientes_PacienteId] FOREIGN KEY ([PacienteId]) REFERENCES [Pacientes] ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Consultas_Doctor_Fecha] ON [Consultas] ([DoctorId], [FechaHora]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Consultas_Paciente_Fecha] ON [Consultas] ([PacienteId], [FechaHora]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_Doctores_EspecialidadId] ON [Doctores] ([EspecialidadId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Doctores_LicenciaMedica] ON [Doctores] ([LicenciaMedica]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Especialidades_Nombre] ON [Especialidades] ([Nombre]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_HistoriasClinicas_ConsultaId] ON [HistoriasClinicas] ([ConsultaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_HistoriasClinicas_PacienteId] ON [HistoriasClinicas] ([PacienteId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_InformesDigitales_ConsultaId] ON [InformesDigitales] ([ConsultaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE INDEX [IX_InformesDigitales_Paciente_Fecha] ON [InformesDigitales] ([PacienteId], [FechaSubida]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    EXEC(N'CREATE UNIQUE INDEX [IX_Pacientes_Correo] ON [Pacientes] ([Correo]) WHERE [Correo] IS NOT NULL');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Pacientes_Documento] ON [Pacientes] ([Documento]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107155025_InitialCreate'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261107155025_InitialCreate', N'9.0.22');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107175415_AddAseguradora'
)
BEGIN
    DECLARE @var1 sysname;
    SELECT @var1 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Pacientes]') AND [c].[name] = N'Aseguradora');
    IF @var1 IS NOT NULL EXEC(N'ALTER TABLE [Pacientes] DROP CONSTRAINT [' + @var1 + '];');
    ALTER TABLE [Pacientes] DROP COLUMN [Aseguradora];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107175415_AddAseguradora'
)
BEGIN
    DECLARE @defaultSchema2 AS sysname;
    SET @defaultSchema2 = SCHEMA_NAME();
    DECLARE @description2 AS sql_variant;
    EXEC sp_dropextendedproperty 'MS_Description', 'SCHEMA', @defaultSchema2, 'TABLE', N'Pacientes', 'COLUMN', N'Documento';
    SET @description2 = N'RIF venezolano';
    EXEC sp_addextendedproperty 'MS_Description', @description2, 'SCHEMA', @defaultSchema2, 'TABLE', N'Pacientes', 'COLUMN', N'Documento';
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107175415_AddAseguradora'
)
BEGIN
    ALTER TABLE [Pacientes] ADD [AseguradoraId] int NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107175415_AddAseguradora'
)
BEGIN
    CREATE TABLE [Aseguradoras] (
        [Id] int NOT NULL IDENTITY,
        [Nombre] nvarchar(150) NOT NULL,
        [Activo] bit NOT NULL DEFAULT CAST(1 AS bit),
        [FechaRegistro] datetime2 NOT NULL,
        CONSTRAINT [PK_Aseguradoras] PRIMARY KEY ([Id])
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107175415_AddAseguradora'
)
BEGIN
    CREATE INDEX [IX_Pacientes_AseguradoraId] ON [Pacientes] ([AseguradoraId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107175415_AddAseguradora'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Aseguradoras_Nombre] ON [Aseguradoras] ([Nombre]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107175415_AddAseguradora'
)
BEGIN
    ALTER TABLE [Pacientes] ADD CONSTRAINT [FK_Pacientes_Aseguradoras_AseguradoraId] FOREIGN KEY ([AseguradoraId]) REFERENCES [Aseguradoras] ([Id]) ON DELETE SET NULL;
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261107175415_AddAseguradora'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261107175415_AddAseguradora', N'9.0.22');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    CREATE TABLE [DoctorEspecialidades] (
        [DoctorId] int NOT NULL,
        [EspecialidadId] int NOT NULL,
        CONSTRAINT [PK_DoctorEspecialidades] PRIMARY KEY ([DoctorId], [EspecialidadId]),
        CONSTRAINT [FK_DoctorEspecialidades_Doctores_DoctorId] FOREIGN KEY ([DoctorId]) REFERENCES [Doctores] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_DoctorEspecialidades_Especialidades_EspecialidadId] FOREIGN KEY ([EspecialidadId]) REFERENCES [Especialidades] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    INSERT INTO [DoctorEspecialidades] ([DoctorId], [EspecialidadId]) SELECT [Id], [EspecialidadId] FROM [Doctores]
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    ALTER TABLE [Doctores] DROP CONSTRAINT [FK_Doctores_Especialidades_EspecialidadId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    DROP INDEX [IX_Doctores_EspecialidadId] ON [Doctores];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    DECLARE @var3 sysname;
    SELECT @var3 = [d].[name]
    FROM [sys].[default_constraints] [d]
    INNER JOIN [sys].[columns] [c] ON [d].[parent_column_id] = [c].[column_id] AND [d].[parent_object_id] = [c].[object_id]
    WHERE ([d].[parent_object_id] = OBJECT_ID(N'[Doctores]') AND [c].[name] = N'EspecialidadId');
    IF @var3 IS NOT NULL EXEC(N'ALTER TABLE [Doctores] DROP CONSTRAINT [' + @var3 + '];');
    ALTER TABLE [Doctores] DROP COLUMN [EspecialidadId];
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    CREATE TABLE [RecetasMedicas] (
        [Id] int NOT NULL IDENTITY,
        [ConsultaId] int NOT NULL,
        [FechaEmision] datetime2 NOT NULL,
        [Indicaciones] nvarchar(1000) NULL,
        [RowVersion] varbinary(max) NOT NULL,
        CONSTRAINT [PK_RecetasMedicas] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RecetasMedicas_Consultas_ConsultaId] FOREIGN KEY ([ConsultaId]) REFERENCES [Consultas] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    CREATE TABLE [MedicamentosRecetados] (
        [Id] int NOT NULL IDENTITY,
        [RecetaMedicaId] int NOT NULL,
        [Nombre] nvarchar(150) NOT NULL,
        [Dosis] nvarchar(100) NOT NULL,
        [ViaAdministracion] nvarchar(50) NULL,
        [Frecuencia] nvarchar(100) NOT NULL,
        [Duracion] nvarchar(100) NULL,
        [Cantidad] int NULL,
        [Orden] int NOT NULL,
        CONSTRAINT [PK_MedicamentosRecetados] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_MedicamentosRecetados_RecetasMedicas_RecetaMedicaId] FOREIGN KEY ([RecetaMedicaId]) REFERENCES [RecetasMedicas] ([Id]) ON DELETE CASCADE
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    CREATE INDEX [IX_DoctorEspecialidades_EspecialidadId] ON [DoctorEspecialidades] ([EspecialidadId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    CREATE INDEX [IX_MedicamentosRecetados_RecetaMedicaId] ON [MedicamentosRecetados] ([RecetaMedicaId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    CREATE INDEX [IX_RecetasMedicas_Consulta_Fecha] ON [RecetasMedicas] ([ConsultaId], [FechaEmision]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples', N'9.0.22');
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122042527_AddUsuariosAutenticacion'
)
BEGIN
    CREATE TABLE [Usuarios] (
        [Id] int NOT NULL IDENTITY,
        [NombreUsuario] nvarchar(80) NOT NULL,
        [NombreUsuarioNormalizado] nvarchar(80) NOT NULL,
        [NombreCompleto] nvarchar(150) NOT NULL,
        [Correo] nvarchar(150) NULL,
        [Telefono] nvarchar(20) NULL,
        [ContrasenaHash] nvarchar(128) NOT NULL,
        [ContrasenaSalt] nvarchar(64) NOT NULL,
        [Rol] int NOT NULL,
        [DoctorId] int NOT NULL,
        [Estado] bit NOT NULL DEFAULT CAST(1 AS bit),
        [FechaRegistro] datetime2 NOT NULL,
        [UltimoAcceso] datetime2 NULL,
        [RequiereCambiarContrasena] bit NOT NULL DEFAULT CAST(0 AS bit),
        CONSTRAINT [PK_Usuarios] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Usuarios_Doctores_DoctorId] FOREIGN KEY ([DoctorId]) REFERENCES [Doctores] ([Id]) ON DELETE NO ACTION
    );
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122042527_AddUsuariosAutenticacion'
)
BEGIN
    CREATE INDEX [IX_Usuarios_DoctorId] ON [Usuarios] ([DoctorId]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122042527_AddUsuariosAutenticacion'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Usuarios_NombreUsuario] ON [Usuarios] ([NombreUsuario]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122042527_AddUsuariosAutenticacion'
)
BEGIN
    CREATE UNIQUE INDEX [IX_Usuarios_NombreUsuarioNormalizado] ON [Usuarios] ([NombreUsuarioNormalizado]);
END;

IF NOT EXISTS (
    SELECT * FROM [__EFMigrationsHistory]
    WHERE [MigrationId] = N'20261122042527_AddUsuariosAutenticacion'
)
BEGIN
    INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
    VALUES (N'20261122042527_AddUsuariosAutenticacion', N'9.0.22');
END;

COMMIT;
GO

