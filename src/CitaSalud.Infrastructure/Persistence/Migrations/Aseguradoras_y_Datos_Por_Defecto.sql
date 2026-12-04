USE CitaSaludDB;
GO

-- ============================================
-- 1. CREAR TABLA DE ASEGURADORAS (si no existe)
-- ============================================

IF NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = 'Aseguradoras')
BEGIN
    CREATE TABLE [Aseguradoras] (
        [Id] int NOT NULL IDENTITY,
        [Nombre] nvarchar(150) NOT NULL,
        [Activo] bit NOT NULL DEFAULT 1,
        [FechaRegistro] datetime2 NOT NULL DEFAULT GETUTCDATE(),
        CONSTRAINT [PK_Aseguradoras] PRIMARY KEY ([Id])
    );
    CREATE UNIQUE INDEX [IX_Aseguradoras_Nombre] ON [Aseguradoras] ([Nombre]);
    PRINT 'Tabla Aseguradoras creada.';
END
ELSE
BEGIN
    PRINT 'Tabla Aseguradoras ya existe.';
END

-- ============================================
-- 2. AGREGAR COLUMNA AseguradoraId A Pacientes
-- ============================================

IF NOT EXISTS (SELECT * FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME = 'Pacientes' AND COLUMN_NAME = 'AseguradoraId')
BEGIN
    ALTER TABLE [Pacientes] ADD [AseguradoraId] int NULL;
    ALTER TABLE [Pacientes] ADD CONSTRAINT [FK_Pacientes_Aseguradoras_AseguradoraId] 
        FOREIGN KEY ([AseguradoraId]) REFERENCES [Aseguradoras] ([Id]) ON DELETE SET NULL;
    CREATE INDEX [IX_Pacientes_AseguradoraId] ON [Pacientes] ([AseguradoraId]);
    PRINT 'Columna AseguradoraId agregada a Pacientes.';
END
ELSE
BEGIN
    PRINT 'Columna AseguradoraId ya existe en Pacientes.';
END

-- ============================================
-- 3. INSERTAR ASEGURADORAS VENEZOLANAS POR DEFECTO
-- ============================================

INSERT INTO [Aseguradoras] ([Nombre], [Activo])
SELECT v.[Nombre], 1
FROM (VALUES
    ('Seguros Venezuela'),
    ('Mercantil Seguros'),
    ('Provincial Seguros'),
    ('Banco de Venezuela Seguros'),
    ('Corporación de Seguros'),
    ('HDI Seguros'),
    ('Mapfre Venezuela'),
    ('Zurich Venezuela'),
    ('AXA Seguros'),
    ('Quala Seguros'),
    ('Royal & Sun Alliance'),
    ('Chubb Seguros'),
    ('Liberty Seguros'),
    ('Prevencionista'),
    ('Seguros La Previsora'),
    ('Asisa Venezuela'),
    ('FonSeguros')
) AS v([Nombre])
WHERE NOT EXISTS (
    SELECT 1 FROM [Aseguradoras] a WHERE a.[Nombre] = v.[Nombre]
);

PRINT 'Aseguradoras insertadas.';

-- ============================================
-- 4. INSERTAR ESPECIALIDADES MÉDICAS VENEZOLANAS POR DEFECTO
--    (Detecta si la columna se llama 'Nombre' o 'NombreEspecialidad')
-- ============================================

DECLARE @colEspecialidad NVARCHAR(128) = NULL;

SELECT @colEspecialidad = COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Especialidades'
  AND COLUMN_NAME IN ('Nombre', 'NombreEspecialidad');

IF @colEspecialidad IS NOT NULL
BEGIN
    DECLARE @sql NVARCHAR(MAX) = '
    INSERT INTO [Especialidades] ([' + @colEspecialidad + '], [Activo])
    SELECT v.[Nombre], 1
    FROM (VALUES
        (''Medicina General''),
        (''Pediatría''),
        (''Ginecología y Obstetricia''),
        (''Cardiología''),
        (''Medicina Interna''),
        (''Cirugía General''),
        (''Traumatología y Ortopedia''),
        (''Dermatología''),
        (''Oftalmología''),
        (''Otorrinolaringología''),
        (''Psiquiatría''),
        (''Neurología''),
        (''Endocrinología''),
        (''Gastroenterología''),
        (''Nefrología''),
        (''Neumología''),
        (''Reumatología''),
        (''Hematología''),
        (''Oncología''),
        (''Infectología''),
        (''Anestesiología''),
        (''Urología''),
        (''Odontología''),
        (''Nutrición''),
        (''Fisioterapia'')
    ) AS v([Nombre])
    WHERE NOT EXISTS (
        SELECT 1 FROM [Especialidades] e WHERE e.[' + @colEspecialidad + '] = v.[Nombre]
    );';

    EXEC sp_executesql @sql;
    PRINT 'Especialidades insertadas usando columna: ' + @colEspecialidad;
END
ELSE
BEGIN
    PRINT 'ADVERTENCIA: No se encontró columna Nombre o NombreEspecialidad en tabla Especialidades.';
END

PRINT 'Script ejecutado completamente.';
GO
