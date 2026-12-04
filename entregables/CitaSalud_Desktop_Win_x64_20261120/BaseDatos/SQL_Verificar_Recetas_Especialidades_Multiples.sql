/* =====================================================================================
   CitaSalud - Verificación de recetas médicas y especialidades múltiples.
   Devuelve error (THROW) si detecta una inconsistencia de esquema o datos.
   ===================================================================================== */
USE CitaSaludDB;
GO

SET NOCOUNT ON;

SELECT [MigrationId], [ProductVersion]
FROM [dbo].[__EFMigrationsHistory]
ORDER BY [MigrationId];
GO

SELECT [d].[Id] AS DoctorId,
       [d].[Nombre] AS Doctor,
       [de].[EspecialidadId],
       [e].[Nombre] AS Especialidad
FROM [dbo].[Doctores] [d]
INNER JOIN [dbo].[DoctorEspecialidades] [de] ON [de].[DoctorId] = [d].[Id]
INNER JOIN [dbo].[Especialidades] [e] ON [e].[Id] = [de].[EspecialidadId]
ORDER BY [d].[Nombre], [e].[Nombre];
GO

SELECT [Id], [ConsultaId], [FechaEmision], [Indicaciones]
FROM [dbo].[RecetasMedicas]
ORDER BY [Id] DESC;
GO

SELECT [Id], [RecetaMedicaId], [Nombre], [Dosis], [ViaAdministracion],
       [Frecuencia], [Duracion], [Cantidad], [Orden]
FROM [dbo].[MedicamentosRecetados]
ORDER BY [RecetaMedicaId] DESC, [Orden];
GO

IF COL_LENGTH(N'dbo.Doctores', N'EspecialidadID') IS NOT NULL
    THROW 51001, N'Doctores.EspecialidadID todavía existe.', 1;

IF COL_LENGTH(N'dbo.Especialidades', N'NombreEspecialidad') IS NOT NULL
    THROW 51002, N'Especialidades.NombreEspecialidad todavía existe.', 1;

IF OBJECT_ID(N'dbo.TR_Especialidades_SyncNombre', N'TR') IS NOT NULL
    THROW 51003, N'El trigger legacy de Especialidades todavía está habilitado.', 1;

IF OBJECT_ID(N'dbo.DoctorEspecialidades', N'U') IS NULL
    THROW 51004, N'DoctorEspecialidades no existe.', 1;

IF OBJECT_ID(N'dbo.RecetasMedicas', N'U') IS NULL
    THROW 51005, N'RecetasMedicas no existe.', 1;

IF OBJECT_ID(N'dbo.MedicamentosRecetados', N'U') IS NULL
    THROW 51006, N'MedicamentosRecetados no existe.', 1;

IF EXISTS (
    SELECT 1
    FROM [dbo].[Doctores] [d]
    WHERE NOT EXISTS (
        SELECT 1
        FROM [dbo].[DoctorEspecialidades] [de]
        WHERE [de].[DoctorId] = [d].[Id]
    )
)
    THROW 51007, N'Existe al menos un doctor sin especialidades.', 1;

IF EXISTS (
    SELECT 1
    FROM [dbo].[Especialidades]
    WHERE [Nombre] IS NULL OR LTRIM(RTRIM([Nombre])) = N''
)
    THROW 51008, N'Existe al menos una especialidad sin nombre.', 1;

IF EXISTS (
    SELECT 1
    FROM [dbo].[Especialidades]
    GROUP BY [Nombre]
    HAVING COUNT(*) > 1
)
    THROW 51009, N'Existen nombres de especialidad duplicados.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM [sys].[indexes]
    WHERE [object_id] = OBJECT_ID(N'dbo.HistoriasClinicas')
      AND [name] = N'IX_HistoriasClinicas_ConsultaId'
      AND [is_unique] = 1
)
    THROW 51010, N'No existe el índice único IX_HistoriasClinicas_ConsultaId.', 1;

PRINT 'OK: recetas médicas y especialidades múltiples verificadas.';
GO
