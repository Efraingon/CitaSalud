/* =====================================================================================
   CitaSalud - Recetas médicas y especialidades múltiples para doctores
   Compatible con SQL Server 2019+ y con la base existente CitaSaludDB.

   IMPORTANTE:
   - Realiza un backup de CitaSaludDB antes de ejecutarlo.
   - El script es transaccional e idempotente.
   - Conserva la especialidad actual de cada doctor en DoctorEspecialidades.
   - Registra las migraciones EF existentes y la nueva migración 20261120174953.
   ===================================================================================== */

USE CitaSaludDB;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;

-- -----------------------------------------------------------------------------
-- 1. Preflight: verificar que existe la base funcional esperada.
-- -----------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.Doctores', N'U') IS NULL OR
   OBJECT_ID(N'dbo.Especialidades', N'U') IS NULL OR
   OBJECT_ID(N'dbo.Consultas', N'U') IS NULL OR
   OBJECT_ID(N'dbo.HistoriasClinicas', N'U') IS NULL
BEGIN
    THROW 50001, N'CitaSaludDB no contiene el esquema clínico esperado. Restaure el backup y revise la instalación.', 1;
END;
GO

-- -----------------------------------------------------------------------------
-- 2. Crear el historial de migraciones si aún no existe.
-- -----------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.__EFMigrationsHistory', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[__EFMigrationsHistory] (
        [MigrationId] nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32) NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
END;
GO

-- -----------------------------------------------------------------------------
-- 3. Normalizar Especialidades.
--    EF Core usa la columna canónica "Nombre". La base anterior también tenía
--    "NombreEspecialidad" y un trigger de sincronización. Se conserva el valor
--    en "Nombre", se elimina la columna redundante y se retira el trigger: un
--    trigger habilitado impide que EF Core use OUTPUT en los INSERT.
-- -----------------------------------------------------------------------------
IF COL_LENGTH(N'dbo.Especialidades', N'NombreEspecialidad') IS NOT NULL
BEGIN
    EXEC(N'
        UPDATE [e]
        SET [e].[Nombre] = [e].[NombreEspecialidad]
        FROM [dbo].[Especialidades] [e]
        WHERE [e].[Nombre] IS NULL OR LTRIM(RTRIM([e].[Nombre])) = N'''';
    ');
END;
GO

-- El índice único legacy impedía insertar con la columna "Nombre" de EF Core.
IF EXISTS (
    SELECT 1
    FROM [sys].[key_constraints]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Especialidades')
      AND [name] = N'UQ_Especialidades_Nombre'
)
BEGIN
    ALTER TABLE [dbo].[Especialidades]
        DROP CONSTRAINT [UQ_Especialidades_Nombre];
END;
GO

IF EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Especialidades')
      AND [name] = N'IX_Especialidades_Nombre'
      AND [is_unique_constraint] = 0
)
BEGIN
    DROP INDEX [IX_Especialidades_Nombre] ON [dbo].[Especialidades];
END;
GO

-- Retirar el trigger antes de eliminar la columna legacy. EF Core genera
-- OUTPUT para las claves generadas y SQL Server no lo permite sobre tablas
-- con triggers habilitados.
IF OBJECT_ID(N'dbo.TR_Especialidades_SyncNombre', N'TR') IS NOT NULL
    DROP TRIGGER [dbo].[TR_Especialidades_SyncNombre];
GO

-- Retirar los checks legacy que dependían de la columna duplicada.
IF EXISTS (
    SELECT 1
    FROM [sys].[check_constraints]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Especialidades')
      AND [name] = N'CHK_Especialidades_Nombre_NoVacio'
)
BEGIN
    ALTER TABLE [dbo].[Especialidades]
        DROP CONSTRAINT [CHK_Especialidades_Nombre_NoVacio];
END;
GO

IF EXISTS (
    SELECT 1
    FROM [sys].[check_constraints]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Especialidades')
      AND [name] = N'CHK_Especialidades_Nombre_Longitud'
)
BEGIN
    ALTER TABLE [dbo].[Especialidades]
        DROP CONSTRAINT [CHK_Especialidades_Nombre_Longitud];
END;
GO

IF COL_LENGTH(N'dbo.Especialidades', N'NombreEspecialidad') IS NOT NULL
    EXEC(N'ALTER TABLE [dbo].[Especialidades] DROP COLUMN [NombreEspecialidad];');
GO

-- Reexpresar las validaciones sobre la columna canónica que usa EF Core.
IF NOT EXISTS (
    SELECT 1
    FROM [sys].[check_constraints]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Especialidades')
      AND [name] = N'CHK_Especialidades_Nombre_NoVacio'
)
BEGIN
    ALTER TABLE [dbo].[Especialidades]
        ADD CONSTRAINT [CHK_Especialidades_Nombre_NoVacio]
        CHECK ([Nombre] IS NOT NULL AND LEN(LTRIM(RTRIM([Nombre]))) > 0);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[check_constraints]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Especialidades')
      AND [name] = N'CHK_Especialidades_Nombre_Longitud'
)
BEGIN
    ALTER TABLE [dbo].[Especialidades]
        ADD CONSTRAINT [CHK_Especialidades_Nombre_Longitud]
        CHECK (LEN([Nombre]) <= 150);
END;
GO

IF EXISTS (
    SELECT 1
    FROM [dbo].[Especialidades]
    WHERE [Nombre] IS NULL OR LTRIM(RTRIM([Nombre])) = N''
)
BEGIN
    THROW 50002, N'Existen especialidades sin nombre. Resuélvalas antes de continuar.', 1;
END;
GO

IF EXISTS (
    SELECT 1
    FROM [dbo].[Especialidades]
    GROUP BY [Nombre]
    HAVING COUNT(*) > 1
)
BEGIN
    THROW 50005, N'Existen nombres de especialidad duplicados. Resuélvalos antes de continuar.', 1;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Especialidades')
      AND [name] = N'IX_Especialidades_Nombre'
      AND [is_unique] = 1
)
BEGIN
    CREATE UNIQUE INDEX [IX_Especialidades_Nombre]
        ON [dbo].[Especialidades] ([Nombre]);
END;
GO

-- -----------------------------------------------------------------------------
-- 4. Hacer único el índice de HistoriasClinicas por ConsultaId.
-- -----------------------------------------------------------------------------
IF EXISTS (
    SELECT 1
    FROM [dbo].[HistoriasClinicas]
    GROUP BY [ConsultaID]
    HAVING COUNT(*) > 1
)
BEGIN
    THROW 50003, N'Existen historias clínicas duplicadas para una consulta. Resuélvalas antes de continuar.', 1;
END;
GO

IF EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.HistoriasClinicas')
      AND [name] = N'IX_HistoriasClinicas_Consulta'
)
BEGIN
    DROP INDEX [IX_HistoriasClinicas_Consulta] ON [dbo].[HistoriasClinicas];
END;
GO

IF EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.HistoriasClinicas')
      AND [name] = N'IX_HistoriasClinicas_ConsultaId'
)
BEGIN
    DROP INDEX [IX_HistoriasClinicas_ConsultaId] ON [dbo].[HistoriasClinicas];
END;
GO

CREATE UNIQUE INDEX [IX_HistoriasClinicas_ConsultaId]
    ON [dbo].[HistoriasClinicas] ([ConsultaID]);
GO

-- -----------------------------------------------------------------------------
-- 5. Registrar como aplicadas las dos migraciones que ya representa el esquema.
-- -----------------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261107155025_InitialCreate')
    INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261107155025_InitialCreate', N'9.0.22');

IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261107175415_AddAseguradora')
    INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261107175415_AddAseguradora', N'9.0.22');
GO

-- -----------------------------------------------------------------------------
-- 6. Crear la tabla puente DoctorEspecialidades.
-- -----------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.DoctorEspecialidades', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[DoctorEspecialidades] (
        [DoctorId] int NOT NULL,
        [EspecialidadId] int NOT NULL,
        CONSTRAINT [PK_DoctorEspecialidades] PRIMARY KEY ([DoctorId], [EspecialidadId]),
        CONSTRAINT [FK_DoctorEspecialidades_Doctores_DoctorId]
            FOREIGN KEY ([DoctorId]) REFERENCES [dbo].[Doctores] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_DoctorEspecialidades_Especialidades_EspecialidadId]
            FOREIGN KEY ([EspecialidadId]) REFERENCES [dbo].[Especialidades] ([Id]) ON DELETE NO ACTION
    );

    CREATE INDEX [IX_DoctorEspecialidades_EspecialidadId]
        ON [dbo].[DoctorEspecialidades] ([EspecialidadId]);
END;
GO

-- Copiar la especialidad legacy antes de retirar la columna. Se usa SQL dinámico
-- con texto literal para que el lote siga compilando si la columna ya fue retirada.
IF COL_LENGTH(N'dbo.Doctores', N'EspecialidadID') IS NOT NULL
BEGIN
    EXEC(N'
        INSERT INTO [dbo].[DoctorEspecialidades] ([DoctorId], [EspecialidadId])
        SELECT [d].[Id], [d].[EspecialidadID]
        FROM [dbo].[Doctores] [d]
        WHERE NOT EXISTS (
            SELECT 1
            FROM [dbo].[DoctorEspecialidades] [de]
            WHERE [de].[DoctorId] = [d].[Id]
              AND [de].[EspecialidadId] = [d].[EspecialidadID]
        );
    ');
END;
GO

-- -----------------------------------------------------------------------------
-- 7. Retirar la FK, el índice y la columna legacy del doctor.
-- -----------------------------------------------------------------------------
IF EXISTS (
    SELECT 1
    FROM [sys].[foreign_keys]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Doctores')
      AND [name] = N'FK_Doctores_Especialidades'
)
BEGIN
    ALTER TABLE [dbo].[Doctores]
        DROP CONSTRAINT [FK_Doctores_Especialidades];
END;
GO

IF EXISTS (
    SELECT 1
    FROM [sys].[foreign_keys]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Doctores')
      AND [name] = N'FK_Doctores_Especialidades_EspecialidadId'
)
BEGIN
    ALTER TABLE [dbo].[Doctores]
        DROP CONSTRAINT [FK_Doctores_Especialidades_EspecialidadId];
END;
GO

IF EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Doctores')
      AND [name] = N'IX_Doctores_Especialidad'
)
BEGIN
    DROP INDEX [IX_Doctores_Especialidad] ON [dbo].[Doctores];
END;
GO

IF EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Doctores')
      AND [name] = N'IX_Doctores_EspecialidadId'
)
BEGIN
    DROP INDEX [IX_Doctores_EspecialidadId] ON [dbo].[Doctores];
END;
GO

IF COL_LENGTH(N'dbo.Doctores', N'EspecialidadID') IS NOT NULL
    EXEC(N'ALTER TABLE [dbo].[Doctores] DROP COLUMN [EspecialidadID];');
GO

-- Todos los doctores deben conservar al menos una especialidad.
IF EXISTS (
    SELECT 1
    FROM [dbo].[Doctores] [d]
    WHERE NOT EXISTS (
        SELECT 1
        FROM [dbo].[DoctorEspecialidades] [de]
        WHERE [de].[DoctorId] = [d].[Id]
    )
)
BEGIN
    THROW 50004, N'No se pudo conservar la especialidad de uno o más doctores.', 1;
END;
GO

-- -----------------------------------------------------------------------------
-- 8. Crear las tablas de recetas médicas.
-- -----------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.RecetasMedicas', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[RecetasMedicas] (
        [Id] int NOT NULL IDENTITY(1,1),
        [ConsultaId] int NOT NULL,
        [FechaEmision] datetime2 NOT NULL,
        [Indicaciones] nvarchar(1000) NULL,
        [RowVersion] varbinary(max) NOT NULL,
        CONSTRAINT [PK_RecetasMedicas] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_RecetasMedicas_Consultas_ConsultaId]
            FOREIGN KEY ([ConsultaId]) REFERENCES [dbo].[Consultas] ([Id]) ON DELETE CASCADE
    );
END;
GO

IF OBJECT_ID(N'dbo.MedicamentosRecetados', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[MedicamentosRecetados] (
        [Id] int NOT NULL IDENTITY(1,1),
        [RecetaMedicaId] int NOT NULL,
        [Nombre] nvarchar(150) NOT NULL,
        [Dosis] nvarchar(100) NOT NULL,
        [ViaAdministracion] nvarchar(50) NULL,
        [Frecuencia] nvarchar(100) NOT NULL,
        [Duracion] nvarchar(100) NULL,
        [Cantidad] int NULL,
        [Orden] int NOT NULL,
        CONSTRAINT [PK_MedicamentosRecetados] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_MedicamentosRecetados_RecetasMedicas_RecetaMedicaId]
            FOREIGN KEY ([RecetaMedicaId]) REFERENCES [dbo].[RecetasMedicas] ([Id]) ON DELETE CASCADE
    );
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.MedicamentosRecetados')
      AND [name] = N'IX_MedicamentosRecetados_RecetaMedicaId'
)
BEGIN
    CREATE INDEX [IX_MedicamentosRecetados_RecetaMedicaId]
        ON [dbo].[MedicamentosRecetados] ([RecetaMedicaId]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.RecetasMedicas')
      AND [name] = N'IX_RecetasMedicas_Consulta_Fecha'
)
BEGIN
    CREATE INDEX [IX_RecetasMedicas_Consulta_Fecha]
        ON [dbo].[RecetasMedicas] ([ConsultaId], [FechaEmision]);
END;
GO

-- -----------------------------------------------------------------------------
-- 9. Registrar la nueva migración EF.
-- -----------------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples')
    INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples', N'9.0.22');
GO

COMMIT TRANSACTION;
GO

PRINT 'Actualización completada: recetas médicas y especialidades múltiples.';
PRINT 'Verifique el resultado con SQL_Verificar_Recetas_Especialidades_Multiples.sql.';
GO
