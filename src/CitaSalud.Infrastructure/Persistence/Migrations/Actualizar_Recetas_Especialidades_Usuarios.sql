/* ═══════════════════════════════════════════════════════════════════════════
   CitaSalud · Actualización de base de datos (idempotente)
   Agrega: DoctorEspecialidades (varias especialidades por doctor),
           RecetasMedicas + MedicamentosRecetados (recetas por consulta),
           Usuarios (acceso con usuario/contraseña).
   Ejecutar sobre la base existente CitaSaludDB (USE CitaSaludDB; o -d CitaSaludDB).
   Se puede reejecutar sin daño: cada bloque verifica si el objeto ya existe.
   ═══════════════════════════════════════════════════════════════════════════ */
SET NOCOUNT ON;
GO

/* ── 1. Tabla puente Doctor ↔ Especialidades ─────────────────────────────── */
IF OBJECT_ID(N'[dbo].[DoctorEspecialidades]', N'U') IS NULL
BEGIN
    CREATE TABLE [DoctorEspecialidades] (
        [DoctorId] int NOT NULL,
        [EspecialidadId] int NOT NULL,
        CONSTRAINT [PK_DoctorEspecialidades] PRIMARY KEY ([DoctorId], [EspecialidadId]),
        CONSTRAINT [FK_DoctorEspecialidades_Doctores_DoctorId] FOREIGN KEY ([DoctorId]) REFERENCES [Doctores] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_DoctorEspecialidades_Especialidades_EspecialidadId] FOREIGN KEY ([EspecialidadId]) REFERENCES [Especialidades] ([Id])
    );
    CREATE INDEX [IX_DoctorEspecialidades_EspecialidadId] ON [DoctorEspecialidades] ([EspecialidadId]);
    PRINT 'Tabla DoctorEspecialidades creada.';
END
ELSE
    PRINT 'Tabla DoctorEspecialidades ya existe.';
GO

/* Conserva la especialidad principal de cada doctor antes de retirar la
   columna legacy [Doctores].[EspecialidadId]. Se usa SQL dinámico para que el
   lote compile aunque la columna ya no exista (base actualizada antes). */
IF EXISTS (
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'[dbo].[Doctores]') AND name = N'EspecialidadId'
)
BEGIN
    EXEC(N'
    INSERT INTO [DoctorEspecialidades] ([DoctorId], [EspecialidadId])
    SELECT d.[Id], d.[EspecialidadId]
    FROM [Doctores] d
    WHERE d.[EspecialidadId] IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM [DoctorEspecialidades] de
          WHERE de.[DoctorId] = d.[Id] AND de.[EspecialidadId] = d.[EspecialidadId]);');

    IF OBJECT_ID(N'[dbo].[FK_Doctores_Especialidades_EspecialidadId]', N'F') IS NOT NULL
        ALTER TABLE [Doctores] DROP CONSTRAINT [FK_Doctores_Especialidades_EspecialidadId];

    IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Doctores_EspecialidadId' AND object_id = OBJECT_ID(N'[dbo].[Doctores]'))
        DROP INDEX [IX_Doctores_EspecialidadId] ON [Doctores];

    EXEC(N'ALTER TABLE [Doctores] DROP COLUMN [EspecialidadId];');
    PRINT 'Columna legacy Doctores.EspecialidadId retirada (especialidades migradas a DoctorEspecialidades).';
END
ELSE
    PRINT 'Columna legacy Doctores.EspecialidadId no existe (base ya actualizada).';
GO

/* ── 2. Recetas médicas ──────────────────────────────────────────────────── */
IF OBJECT_ID(N'[dbo].[RecetasMedicas]', N'U') IS NULL
BEGIN
    CREATE TABLE [RecetasMedicas] (
        [Id] int NOT NULL IDENTITY,
        [ConsultaId] int NOT NULL,
        [FechaEmision] datetime2 NOT NULL,
        [Indicaciones] nvarchar(1000) NULL,
        [RowVersion] varbinary(max) NOT NULL DEFAULT CONVERT(varbinary(max), 0x),
        CONSTRAINT [PK_RecetasMedicas] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RecetasMedicas_Consultas_ConsultaId] FOREIGN KEY ([ConsultaId]) REFERENCES [Consultas] ([Id]) ON DELETE CASCADE
    );
    CREATE INDEX [IX_RecetasMedicas_Consulta_Fecha] ON [RecetasMedicas] ([ConsultaId], [FechaEmision]);
    PRINT 'Tabla RecetasMedicas creada.';
END
ELSE
    PRINT 'Tabla RecetasMedicas ya existe.';
GO

IF OBJECT_ID(N'[dbo].[MedicamentosRecetados]', N'U') IS NULL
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
        [Orden] int NOT NULL DEFAULT 1,
        CONSTRAINT [PK_MedicamentosRecetados] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_MedicamentosRecetados_RecetasMedicas_RecetaMedicaId] FOREIGN KEY ([RecetaMedicaId]) REFERENCES [RecetasMedicas] ([Id]) ON DELETE CASCADE
    );
    CREATE INDEX [IX_MedicamentosRecetados_RecetaMedicaId] ON [MedicamentosRecetados] ([RecetaMedicaId]);
    PRINT 'Tabla MedicamentosRecetados creada.';
END
ELSE
    PRINT 'Tabla MedicamentosRecetados ya existe.';
GO

/* ── 3. Usuarios (acceso con usuario/contraseña) ─────────────────────────── */
IF OBJECT_ID(N'[dbo].[Usuarios]', N'U') IS NULL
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
        CONSTRAINT [FK_Usuarios_Doctores_DoctorId] FOREIGN KEY ([DoctorId]) REFERENCES [Doctores] ([Id])
    );
    CREATE UNIQUE INDEX [IX_Usuarios_NombreUsuario] ON [Usuarios] ([NombreUsuario]);
    CREATE UNIQUE INDEX [IX_Usuarios_NombreUsuarioNormalizado] ON [Usuarios] ([NombreUsuarioNormalizado]);
    CREATE INDEX [IX_Usuarios_DoctorId] ON [Usuarios] ([DoctorId]);
    PRINT 'Tabla Usuarios creada. El primer administrador se crea desde la propia aplicación (pantalla de configuración inicial).';
END
ELSE
    PRINT 'Tabla Usuarios ya existe.';
GO

/* ── 4. Verificación ─────────────────────────────────────────────────────── */
SELECT
    CASE WHEN OBJECT_ID(N'[dbo].[DoctorEspecialidades]', N'U') IS NOT NULL THEN 'OK' ELSE 'FALTA' END AS [DoctorEspecialidades],
    CASE WHEN OBJECT_ID(N'[dbo].[RecetasMedicas]', N'U') IS NOT NULL THEN 'OK' ELSE 'FALTA' END AS [RecetasMedicas],
    CASE WHEN OBJECT_ID(N'[dbo].[MedicamentosRecetados]', N'U') IS NOT NULL THEN 'OK' ELSE 'FALTA' END AS [MedicamentosRecetados],
    CASE WHEN OBJECT_ID(N'[dbo].[Usuarios]', N'U') IS NOT NULL THEN 'OK' ELSE 'FALTA' END AS [Usuarios],
    CASE WHEN EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Doctores]') AND name = N'EspecialidadId')
         THEN 'AÚN PRESENTE' ELSE 'RETIRADA' END AS [Doctores.EspecialidadId];
GO
