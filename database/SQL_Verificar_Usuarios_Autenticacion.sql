/* =====================================================================================
   CitaSalud - Verificación de usuarios y autenticación.
   Devuelve error (THROW) si detecta una inconsistencia de esquema o datos.
   No muestra hashes ni sales de contraseña.
   ===================================================================================== */

USE CitaSaludDB;
GO

SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.Usuarios', N'U') IS NULL
    THROW 53001, N'Usuarios no existe.', 1;

IF EXISTS (
    SELECT 1
    FROM (
        VALUES
            (N'Id'),
            (N'NombreUsuario'),
            (N'NombreUsuarioNormalizado'),
            (N'NombreCompleto'),
            (N'Correo'),
            (N'Telefono'),
            (N'ContrasenaHash'),
            (N'ContrasenaSalt'),
            (N'Rol'),
            (N'DoctorId'),
            (N'Estado'),
            (N'FechaRegistro'),
            (N'UltimoAcceso'),
            (N'RequiereCambiarContrasena')
    ) AS [requeridas]([NombreColumna])
    WHERE COL_LENGTH(N'dbo.Usuarios', [NombreColumna]) IS NULL
)
    THROW 53002, N'Faltan columnas obligatorias en Usuarios.', 1;

IF EXISTS (
    SELECT 1
    FROM [sys].[columns]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] IN (
          N'Id', N'NombreUsuario', N'NombreUsuarioNormalizado', N'NombreCompleto',
          N'ContrasenaHash', N'ContrasenaSalt', N'Rol', N'DoctorId',
          N'Estado', N'FechaRegistro', N'RequiereCambiarContrasena')
      AND [is_nullable] = 1
)
    THROW 53003, N'Existe una columna obligatoria nullable en Usuarios.', 1;

IF EXISTS (
    SELECT 1
    FROM [sys].[columns]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] IN (N'Correo', N'Telefono', N'UltimoAcceso')
      AND [is_nullable] = 0
)
    THROW 53004, N'Existe una columna opcional que no admite NULL en Usuarios.', 1;

IF EXISTS (
    SELECT 1
    FROM [sys].[columns]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND (
          ([name] = N'NombreUsuario' AND [max_length] <> 160)
          OR ([name] = N'NombreUsuarioNormalizado' AND [max_length] <> 160)
          OR ([name] = N'NombreCompleto' AND [max_length] <> 300)
          OR ([name] = N'Correo' AND [max_length] <> 300)
          OR ([name] = N'Telefono' AND [max_length] <> 40)
          OR ([name] = N'ContrasenaHash' AND [max_length] <> 256)
          OR ([name] = N'ContrasenaSalt' AND [max_length] <> 128)
      )
)
    THROW 53005, N'Una longitud de columna de Usuarios no coincide con el modelo EF.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[columns]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] = N'Id'
      AND [is_identity] = 1
)
    THROW 53006, N'Usuarios.Id no es una identidad.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[foreign_keys]
    WHERE [parent_object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [referenced_object_id] = OBJECT_ID(N'dbo.Doctores')
      AND [delete_referential_action] = 0
)
    THROW 53007, N'No existe la FK restrictiva de Usuarios a Doctores.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes] AS [i]
    INNER JOIN [sys].[index_columns] AS [ic]
        ON [ic].[object_id] = [i].[object_id]
       AND [ic].[index_id] = [i].[index_id]
    INNER JOIN [sys].[columns] AS [c]
        ON [c].[object_id] = [ic].[object_id]
       AND [c].[column_id] = [ic].[column_id]
    WHERE [i].[object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [i].[name] = N'IX_Usuarios_NombreUsuario'
      AND [i].[is_unique] = 1
      AND [c].[name] = N'NombreUsuario'
)
    THROW 53008, N'No existe el índice único IX_Usuarios_NombreUsuario.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes] AS [i]
    INNER JOIN [sys].[index_columns] AS [ic]
        ON [ic].[object_id] = [i].[object_id]
       AND [ic].[index_id] = [i].[index_id]
    INNER JOIN [sys].[columns] AS [c]
        ON [c].[object_id] = [ic].[object_id]
       AND [c].[column_id] = [ic].[column_id]
    WHERE [i].[object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [i].[name] = N'IX_Usuarios_NombreUsuarioNormalizado'
      AND [i].[is_unique] = 1
      AND [c].[name] = N'NombreUsuarioNormalizado'
)
    THROW 53009, N'No existe el índice único IX_Usuarios_NombreUsuarioNormalizado.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.Usuarios')
      AND [name] = N'IX_Usuarios_DoctorId'
)
    THROW 53010, N'No existe el índice IX_Usuarios_DoctorId.', 1;

IF EXISTS (
    SELECT 1
    FROM [dbo].[Usuarios]
    WHERE [NombreUsuario] IS NULL
       OR LTRIM(RTRIM([NombreUsuario])) = N''
       OR [NombreCompleto] IS NULL
       OR LTRIM(RTRIM([NombreCompleto])) = N''
       OR [ContrasenaHash] IS NULL
       OR LTRIM(RTRIM([ContrasenaHash])) = N''
       OR [ContrasenaSalt] IS NULL
       OR LTRIM(RTRIM([ContrasenaSalt])) = N''
)
    THROW 53011, N'Existe un usuario con datos obligatorios vacíos.', 1;

IF EXISTS (
    SELECT 1
    FROM [dbo].[Usuarios]
    WHERE [Rol] NOT IN (1, 2)
)
    THROW 53012, N'Existe un usuario con un rol no válido.', 1;

IF EXISTS (
    SELECT 1
    FROM [dbo].[Usuarios] AS [u]
    WHERE NOT EXISTS (
        SELECT 1
        FROM [dbo].[Doctores] AS [d]
        WHERE [d].[Id] = [u].[DoctorId]
    )
)
    THROW 53013, N'Existe un usuario vinculado a un doctor inexistente.', 1;

IF EXISTS (
    SELECT 1
    FROM [dbo].[Usuarios]
    GROUP BY [NombreUsuarioNormalizado]
    HAVING COUNT(*) > 1
)
    THROW 53014, N'Existen nombres de usuario normalizados duplicados.', 1;

IF EXISTS (
    SELECT 1
    FROM [dbo].[Usuarios]
    WHERE [NombreUsuarioNormalizado] <> UPPER(LTRIM(RTRIM([NombreUsuario])))
)
    THROW 53015, N'Existe un nombre de usuario normalizado inconsistente.', 1;

IF COL_LENGTH(N'dbo.Usuarios', N'Contrasena') IS NOT NULL
    THROW 53016, N'Existe una columna de contraseña que podría almacenar texto plano.', 1;

IF OBJECT_ID(N'dbo.__EFMigrationsHistory', N'U') IS NOT NULL
   AND NOT EXISTS (
       SELECT 1
       FROM [dbo].[__EFMigrationsHistory]
       WHERE [MigrationId] = N'20261122042527_AddUsuariosAutenticacion'
   )
    THROW 53017, N'La migración AddUsuariosAutenticacion no está registrada en __EFMigrationsHistory.', 1;

SELECT [Id],
       [NombreUsuario],
       [NombreCompleto],
       [Rol],
       [DoctorId],
       [Estado],
       [FechaRegistro],
       [UltimoAcceso],
       [RequiereCambiarContrasena]
FROM [dbo].[Usuarios]
ORDER BY [NombreCompleto], [NombreUsuario];
GO

PRINT 'OK: usuarios y autenticación verificados.';
GO
