/* =====================================================================================
   CitaSalud - Usuarios y autenticación
   Compatible con SQL Server 2019+ y con la base existente CitaSaludDB.

   IMPORTANTE:
   - Realiza un backup de CitaSaludDB antes de ejecutarlo.
   - El script es transaccional e idempotente.
   - No modifica ni elimina datos de Doctores, Consultas, HistoriasClinicas ni Recetas.
   - NO inserta usuarios ni contraseñas por defecto.
   - La contraseña de cada usuario debe crearse mediante UsuarioService (PBKDF2).
   ===================================================================================== */

USE CitaSaludDB;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;
GO

-- -----------------------------------------------------------------------------
-- 1. Preflight: verificar que existe el esquema clínico esperado.
-- -----------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.Doctores', N'U') IS NULL
BEGIN
    THROW 52001, N'CitaSaludDB no contiene la tabla Doctores. Restaure el backup y revise la instalación.', 1;
END;
GO

-- -----------------------------------------------------------------------------
-- 2. Crear la tabla de usuarios. No se crea ningún usuario por defecto.
-- -----------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.Usuarios', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Usuarios] (
        [Id] int NOT NULL IDENTITY(1,1),
        [NombreUsuario] nvarchar(80) NOT NULL,
        [NombreUsuarioNormalizado] nvarchar(80) NOT NULL,
        [NombreCompleto] nvarchar(150) NOT NULL,
        [Correo] nvarchar(150) NULL,
        [Telefono] nvarchar(20) NULL,
        [ContrasenaHash] nvarchar(128) NOT NULL,
        [ContrasenaSalt] nvarchar(64) NOT NULL,
        [Rol] int NOT NULL,
        [DoctorId] int NOT NULL,
        [Estado] bit NOT NULL CONSTRAINT [DF_Usuarios_Estado] DEFAULT (1),
        [FechaRegistro] datetime2 NOT NULL,
        [UltimoAcceso] datetime2 NULL,
        [RequiereCambiarContrasena] bit NOT NULL CONSTRAINT [DF_Usuarios_RequiereCambiarContrasena] DEFAULT (0),
        CONSTRAINT [PK_Usuarios] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Usuarios_Doctores_DoctorId]
            FOREIGN KEY ([DoctorId]) REFERENCES [dbo].[Doctores] ([Id]) ON DELETE NO ACTION
    );
END;
GO

-- Derivar la clave canónica solamente en la columna técnica. No se altera el
-- nombre de usuario mostrado ni ningún otro dato de la cuenta.
IF COL_LENGTH(N'dbo.Usuarios', N'NombreUsuarioNormalizado') IS NOT NULL
BEGIN
    UPDATE [dbo].[Usuarios]
    SET [NombreUsuarioNormalizado] = UPPER(LTRIM(RTRIM([NombreUsuario])))
    WHERE [NombreUsuarioNormalizado] IS NULL
       OR [NombreUsuarioNormalizado] <> UPPER(LTRIM(RTRIM([NombreUsuario])));
END;
GO

IF EXISTS (
    SELECT 1
    FROM [dbo].[Usuarios]
    WHERE [NombreUsuario] IS NULL
       OR LTRIM(RTRIM([NombreUsuario])) = N''
)
BEGIN
    THROW 52002, N'Existe un usuario con nombre de usuario vacío. Resuélvalo antes de continuar.', 1;
END;
GO

IF EXISTS (
    SELECT 1
    FROM [dbo].[Usuarios]
    GROUP BY [NombreUsuarioNormalizado]
    HAVING COUNT(*) > 1
)
BEGIN
    THROW 52003, N'Existen nombres de usuario normalizados duplicados. Resuélvalos antes de continuar.', 1;
END;
GO

IF EXISTS (
    SELECT 1
    FROM [dbo].[Usuarios] AS [u]
    WHERE NOT EXISTS (
        SELECT 1
        FROM [dbo].[Doctores] AS [d]
        WHERE [d].[Id] = [u].[DoctorId]
    )
)
BEGIN
    THROW 52004, N'Existe un usuario vinculado a un doctor inexistente. Resuélvalo antes de continuar.', 1;
END;
GO

-- -----------------------------------------------------------------------------
-- 3. Crear los índices. Se eliminan definiciones no únicas preexistentes
--    con el mismo nombre para dejar el resultado determinista.
-- -----------------------------------------------------------------------------
IF EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] = N'IX_Usuarios_NombreUsuario'
      AND [is_unique] = 0
)
BEGIN
    DROP INDEX [IX_Usuarios_NombreUsuario] ON [dbo].[Usuarios];
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] = N'IX_Usuarios_NombreUsuario'
      AND [is_unique] = 1
)
BEGIN
    CREATE UNIQUE INDEX [IX_Usuarios_NombreUsuario]
        ON [dbo].[Usuarios] ([NombreUsuario]);
END;
GO

IF EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] = N'IX_Usuarios_NombreUsuarioNormalizado'
      AND [is_unique] = 0
)
BEGIN
    DROP INDEX [IX_Usuarios_NombreUsuarioNormalizado] ON [dbo].[Usuarios];
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] = N'IX_Usuarios_NombreUsuarioNormalizado'
      AND [is_unique] = 1
)
BEGIN
    CREATE UNIQUE INDEX [IX_Usuarios_NombreUsuarioNormalizado]
        ON [dbo].[Usuarios] ([NombreUsuarioNormalizado]);
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] = N'IX_Usuarios_DoctorId'
)
BEGIN
    CREATE INDEX [IX_Usuarios_DoctorId]
        ON [dbo].[Usuarios] ([DoctorId]);
END;
GO

-- -----------------------------------------------------------------------------
-- 4. Asegurar la FK restrictiva hacia Doctores.
-- -----------------------------------------------------------------------------
IF NOT EXISTS (
    SELECT 1
    FROM [sys].[foreign_keys]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] = N'FK_Usuarios_Doctores_DoctorId'
)
BEGIN
    ALTER TABLE [dbo].[Usuarios]
        ADD CONSTRAINT [FK_Usuarios_Doctores_DoctorId]
        FOREIGN KEY ([DoctorId]) REFERENCES [dbo].[Doctores] ([Id]) ON DELETE NO ACTION;
END;
GO

-- -----------------------------------------------------------------------------
-- 5. Registrar el historial de migraciones sin aplicar la migración a la base.
--    El esquema creado por este script es el mismo que representa la migración.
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

IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261107155025_InitialCreate')
    INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261107155025_InitialCreate', N'9.0.22');

IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261107175415_AddAseguradora')
    INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261107175415_AddAseguradora', N'9.0.22');

IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples')
    INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261120174953_AddRecetasMedicasYEspecialidadesMultiples', N'9.0.22');

IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261122042527_AddUsuariosAutenticacion')
    INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261122042527_AddUsuariosAutenticacion', N'9.0.22');
GO

COMMIT TRANSACTION;
GO

PRINT 'Actualización completada: usuarios y autenticación.';
PRINT 'No se insertó ningún usuario. Cree el administrador inicial mediante la aplicación.';
PRINT 'Verifique el resultado con SQL_Verificar_Usuarios_Autenticacion.sql.';
GO
