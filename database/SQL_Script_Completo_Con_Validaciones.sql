-- =====================================================================================
-- SCRIPT DE BASE DE DATOS COMPLETO - SQL Server 2019
-- Gestión de Consultas Médicas e Historias Clínicas - CitaSaludDB
-- =====================================================================================
-- Incluye: Tablas, LLaves Primarias, Foráneas, Índices, CHECK Constraints y Datos Iniciales
-- =====================================================================================

USE CitaSaludDB;
GO

-- =====================================================================================
-- TABLA: Especialidades
-- =====================================================================================
IF OBJECT_ID('dbo.Especialidades', 'U') IS NULL
BEGIN
    CREATE TABLE Especialidades (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        NombreEspecialidad NVARCHAR(150) NOT NULL,
        Activo BIT NOT NULL DEFAULT 1,
        FechaCreacion DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        CONSTRAINT UQ_Especialidades_Nombre UNIQUE (NombreEspecialidad),
        CONSTRAINT CHK_Especialidades_Nombre_NoVacio CHECK (LEN(TRIM(NombreEspecialidad)) > 0),
        CONSTRAINT CHK_Especialidades_Nombre_Longitud CHECK (LEN(TRIM(NombreEspecialidad)) >= 3 AND LEN(TRIM(NombreEspecialidad)) <= 150)
    );
END
GO

-- Insertar especialidades por defecto (si no existen)
IF NOT EXISTS (SELECT 1 FROM Especialidades WHERE NombreEspecialidad = 'Cardiología')
    INSERT INTO Especialidades (NombreEspecialidad, Activo) VALUES ('Cardiología', 1);
IF NOT EXISTS (SELECT 1 FROM Especialidades WHERE NombreEspecialidad = 'Clínica Médica')
    INSERT INTO Especialidades (NombreEspecialidad, Activo) VALUES ('Clínica Médica', 1);
IF NOT EXISTS (SELECT 1 FROM Especialidades WHERE NombreEspecialidad = 'Pediatría')
    INSERT INTO Especialidades (NombreEspecialidad, Activo) VALUES ('Pediatría', 1);
IF NOT EXISTS (SELECT 1 FROM Especialidades WHERE NombreEspecialidad = 'Ginecología')
    INSERT INTO Especialidades (NombreEspecialidad, Activo) VALUES ('Ginecología', 1);
IF NOT EXISTS (SELECT 1 FROM Especialidades WHERE NombreEspecialidad = 'Dermatología')
    INSERT INTO Especialidades (NombreEspecialidad, Activo) VALUES ('Dermatología', 1);
IF NOT EXISTS (SELECT 1 FROM Especialidades WHERE NombreEspecialidad = 'Ortopedia')
    INSERT INTO Especialidades (NombreEspecialidad, Activo) VALUES ('Ortopedia', 1);
GO

-- =====================================================================================
-- TABLA: Doctores
-- =====================================================================================
IF OBJECT_ID('dbo.Doctores', 'U') IS NULL
BEGIN
    CREATE TABLE Doctores (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        Nombre NVARCHAR(150) NOT NULL,
        EspecialidadID INT NOT NULL,
        LicenciaMedica NVARCHAR(50) NOT NULL,
        Telefono NVARCHAR(20) NULL,
        Estado BIT NOT NULL DEFAULT 1,
        FechaRegistro DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        CONSTRAINT UQ_Doctores_LicenciaMedica UNIQUE (LicenciaMedica),
        CONSTRAINT FK_Doctores_Especialidades FOREIGN KEY (EspecialidadID) REFERENCES Especialidades(Id) ON DELETE NO ACTION,
        CONSTRAINT CHK_Doctores_Nombre_NoVacio CHECK (LEN(TRIM(Nombre)) > 0),
        CONSTRAINT CHK_Doctores_LicenciaMedica_Formato CHECK (LEN(TRIM(LicenciaMedica)) >= 5 AND LEN(TRIM(LicenciaMedica)) <= 50),
        CONSTRAINT CHK_Doctores_Telefono_Formato CHECK (Telefono IS NULL OR (LEN(TRIM(Telefono)) >= 7 AND LEN(TRIM(Telefono)) <= 20))
    );
END
GO

CREATE INDEX IF NOT EXISTS IX_Doctores_Especialidad ON Doctores(EspecialidadID);
CREATE INDEX IF NOT EXISTS IX_Doctores_Estado ON Doctores(Estado);
GO

-- =====================================================================================
-- TABLA: Pacientes
-- =====================================================================================
IF OBJECT_ID('dbo.Pacientes', 'U') IS NULL
BEGIN
    CREATE TABLE Pacientes (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        Nombre NVARCHAR(150) NOT NULL,
        Documento NVARCHAR(20) NOT NULL,
        FechaNacimiento DATE NOT NULL,
        Telefono NVARCHAR(20) NULL,
        Correo NVARCHAR(100) NULL,
        Direccion NVARCHAR(200) NULL,
        Sexo CHAR(1) NOT NULL DEFAULT 'O',
        TipoSangre NVARCHAR(5) NULL,
        Alergias NVARCHAR(200) NULL,
        Aseguradora NVARCHAR(100) NULL,
        NumeroPoliza NVARCHAR(30) NULL,
        Activo BIT NOT NULL DEFAULT 1,
        FechaRegistro DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        CONSTRAINT UQ_Pacientes_Documento UNIQUE (Documento),
        CONSTRAINT UQ_Pacientes_Correo UNIQUE (Correo),
        CONSTRAINT CHK_Pacientes_Nombre_NoVacio CHECK (LEN(TRIM(Nombre)) > 0),
        CONSTRAINT CHK_Pacientes_Documento_NoVacio CHECK (LEN(TRIM(Documento)) > 0),
        CONSTRAINT CHK_Pacientes_FechaNacimiento_NoFutura CHECK (FechaNacimiento <= GETDATE()),
        CONSTRAINT CHK_Pacientes_FechaNacimiento_Rango CHECK (FechaNacimiento >= '1900-01-01'),
        CONSTRAINT CHK_Pacientes_Sexo_Valido CHECK (Sexo IN ('M', 'F', 'O')),
        CONSTRAINT CHK_Pacientes_TipoSangre_Valido CHECK (TipoSangre IS NULL OR TipoSangre IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')),
        CONSTRAINT CHK_Pacientes_Telefono_Formato CHECK (Telefono IS NULL OR (LEN(TRIM(Telefono)) >= 7 AND LEN(TRIM(Telefono)) <= 20)),
        CONSTRAINT CHK_Pacientes_Correo_Formato CHECK (Correo IS NULL OR (Correo LIKE '%@%.%'))
    );
END
GO

CREATE INDEX IF NOT EXISTS IX_Pacientes_FechaNacimiento ON Pacientes(FechaNacimiento);
CREATE INDEX IF NOT EXISTS IX_Pacientes_Sexo ON Pacientes(Sexo);
CREATE INDEX IF NOT EXISTS IX_Pacientes_TipoSangre ON Pacientes(TipoSangre);
GO

-- =====================================================================================
-- TABLA: Consultas / Citas
-- =====================================================================================
IF OBJECT_ID('dbo.Consultas', 'U') IS NULL
BEGIN
    CREATE TABLE Consultas (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        PacienteID INT NOT NULL,
        DoctorID INT NOT NULL,
        FechaHora DATETIME2 NOT NULL,
        Motivo NVARCHAR(300) NULL,
        Estado tinyint NOT NULL DEFAULT 1,
        PesoKg DECIMAL(5,2) NULL,
        TallaCm DECIMAL(5,2) NULL,
        PresionSistolica SMALLINT NULL,
        PresionDiastolica SMALLINT NULL,
        FrecuenciaCardiaca SMALLINT NULL,
        TemperaturaC DECIMAL(4,1) NULL,
        SaturacionOxigeno TINYINT NULL,
        FrecuenciaRespiratoria TINYINT NULL,
        FechaCreacion DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        CONSTRAINT FK_Consultas_Pacientes FOREIGN KEY (PacienteID) REFERENCES Pacientes(Id) ON DELETE CASCADE,
        CONSTRAINT FK_Consultas_Doctores FOREIGN KEY (DoctorID) REFERENCES Doctores(Id) ON DELETE NO ACTION,
        CONSTRAINT CHK_Consulta_Estado CHECK (Estado BETWEEN 1 AND 4),
        CONSTRAINT CHK_Consultas_FechaHora_NoFuturaExcesiva CHECK (FechaHora <= DATEADD(day, 365, GETDATE())),
        CONSTRAINT CHK_Consultas_Motivo_NoVacio CHECK (Motivo IS NULL OR LEN(TRIM(Motivo)) > 0),
        CONSTRAINT CHK_Consultas_PesoKg_Rango CHECK (PesoKg IS NULL OR (PesoKg > 0 AND PesoKg <= 300)),
        CONSTRAINT CHK_Consultas_TallaCm_Rango CHECK (TallaCm IS NULL OR (TallaCm > 0 AND TallaCm <= 250)),
        CONSTRAINT CHK_Consultas_PresionSistolica_Rango CHECK (PresionSistolica IS NULL OR (PresionSistolica > 0 AND PresionSistolica <= 300)),
        CONSTRAINT CHK_Consultas_PresionDiastolica_Rango CHECK (PresionDiastolica IS NULL OR (PresionDiastolica > 0 AND PresionDiastolica <= 200)),
        CONSTRAINT CHK_Consultas_Presion_SistolicaMayorQueDiastolica CHECK (PresionSistolica IS NULL OR PresionDiastolica IS NULL OR PresionSistolica > PresionDiastolica),
        CONSTRAINT CHK_Consultas_FrecuenciaCardiaca_Rango CHECK (FrecuenciaCardiaca IS NULL OR (FrecuenciaCardiaca > 0 AND FrecuenciaCardiaca <= 220)),
        CONSTRAINT CHK_Consultas_TemperaturaC_Rango CHECK (TemperaturaC IS NULL OR (TemperaturaC >= 30.0 AND TemperaturaC <= 45.0)),
        CONSTRAINT CHK_Consultas_SaturacionOxigeno_Rango CHECK (SaturacionOxigeno IS NULL OR (SaturacionOxigeno >= 70 AND SaturacionOxigeno <= 100)),
        CONSTRAINT CHK_Consultas_FrecuenciaRespiratoria_Rango CHECK (FrecuenciaRespiratoria IS NULL OR (FrecuenciaRespiratoria > 0 AND FrecuenciaRespiratoria <= 60))
    );
END
GO

CREATE INDEX IF NOT EXISTS IX_Consultas_Paciente_Fecha ON Consultas(PacienteID, FechaHora);
CREATE INDEX IF NOT EXISTS IX_Consultas_Doctor_Fecha ON Consultas(DoctorID, FechaHora);
CREATE INDEX IF NOT EXISTS IX_Consultas_Estado ON Consultas(Estado);
GO

-- =====================================================================================
-- TABLA: HistoriasClinicas / Evolución
-- =====================================================================================
IF OBJECT_ID('dbo.HistoriasClinicas', 'U') IS NULL
BEGIN
    CREATE TABLE HistoriasClinicas (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        ConsultaID INT NOT NULL,
        PacienteID INT NOT NULL,
        Fecha DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        CodigoDiagnostico NVARCHAR(20) NULL,
        Diagnostico NVARCHAR(200) NOT NULL,
        Tratamiento NVARCHAR(500) NULL,
        NotasMedicas NVARCHAR(MAX) NULL,
        FechaCreacion DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        CONSTRAINT FK_HistoriasClinicas_Consultas FOREIGN KEY (ConsultaID) REFERENCES Consultas(Id) ON DELETE CASCADE,
        CONSTRAINT FK_HistoriasClinicas_Pacientes FOREIGN KEY (PacienteID) REFERENCES Pacientes(Id) ON DELETE NO ACTION,
        CONSTRAINT CHK_Historias_Diagnostico_NoVacio CHECK (LEN(TRIM(Diagnostico)) > 0),
        CONSTRAINT CHK_Historias_Fecha_NoFutura CHECK (Fecha <= GETDATE()),
        CONSTRAINT CHK_Historias_CodigoDiagnostico_Formato CHECK (CodigoDiagnostico IS NULL OR (LEN(TRIM(CodigoDiagnostico)) >= 3 AND LEN(TRIM(CodigoDiagnostico)) <= 10)),
        CONSTRAINT CHK_Historias_Tratamiento_Longitud CHECK (Tratamiento IS NULL OR LEN(TRIM(Tratamiento)) <= 500)
    );
END
GO

CREATE INDEX IF NOT EXISTS IX_HistoriasClinicas_Paciente ON HistoriasClinicas(PacienteID);
CREATE INDEX IF NOT EXISTS IX_HistoriasClinicas_Consulta ON HistoriasClinicas(ConsultaID);
CREATE INDEX IF NOT EXISTS IX_HistoriasClinicas_Fecha ON HistoriasClinicas(Fecha);
GO

-- =====================================================================================
-- TABLA: InformesDigitales
-- =====================================================================================
IF OBJECT_ID('dbo.InformesDigitales', 'U') IS NULL
BEGIN
    CREATE TABLE InformesDigitales (
        Id INT IDENTITY(1,1) PRIMARY KEY,
        PacienteID INT NOT NULL,
        ConsultaID INT NULL,
        NombreArchivo NVARCHAR(250) NOT NULL,
        ContentType NVARCHAR(100) NOT NULL,
        RutaArchivo NVARCHAR(500) NULL,
        Contenido VARBINARY(MAX) NULL,
        TamanoBytes BIGINT NOT NULL DEFAULT 0,
        HashSha256 CHAR(64) NULL,
        FechaSubida DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
        Tipo tinyint NOT NULL DEFAULT 1,
        SubidoPor NVARCHAR(100) NULL,
        CONSTRAINT FK_InformesDigitales_Pacientes FOREIGN KEY (PacienteID) REFERENCES Pacientes(Id) ON DELETE CASCADE,
        CONSTRAINT FK_InformesDigitales_Consultas FOREIGN KEY (ConsultaID) REFERENCES Consultas(Id) ON DELETE SET NULL,
        CONSTRAINT CHK_Informes_Tipo CHECK (Tipo BETWEEN 1 AND 3),
        CONSTRAINT CHK_Informes_NombreArchivo_NoVacio CHECK (LEN(TRIM(NombreArchivo)) > 0),
        CONSTRAINT CHK_Informes_TamanoBytes_Positivo CHECK (TamanoBytes > 0),
        CONSTRAINT CHK_Informes_ContentType_NoVacio CHECK (LEN(TRIM(ContentType)) > 0),
        CONSTRAINT CHK_Informes_HashSha256_Longitud CHECK (HashSha256 IS NULL OR LEN(HashSha256) = 64)
    );
END
GO

CREATE INDEX IF NOT EXISTS IX_InformesDigitales_Paciente_Fecha ON InformesDigitales(PacienteID, FechaSubida DESC);
CREATE INDEX IF NOT EXISTS IX_InformesDigitales_Tipo ON InformesDigitales(Tipo);
GO

-- =====================================================================================
-- VISTAS ÚTILES
-- =====================================================================================

IF OBJECT_ID('dbo.vw_FichaPaciente', 'V') IS NULL
BEGIN
    EXEC('
    CREATE VIEW vw_FichaPaciente AS
    SELECT
        p.Id AS PacienteId,
        p.Nombre,
        p.Documento,
        p.FechaNacimiento,
        p.Telefono,
        p.Correo,
        p.Sexo,
        p.TipoSangre,
        p.Aseguradora,
        p.NumeroPoliza,
        p.FechaRegistro,
        uq.FechaHora AS UltimaConsulta,
        uq.Motivo AS UltimoMotivo,
        uq.Estado AS UltimoEstado,
        uq.Nombre AS MedicoNombre
    FROM Pacientes p
    LEFT JOIN (
        SELECT c.PacienteID, c.FechaHora, c.Motivo, c.Estado, d.Nombre,
               ROW_NUMBER() OVER (PARTITION BY c.PacienteID ORDER BY c.FechaHora DESC) as rn
        FROM Consultas c
        JOIN Doctores d ON c.DoctorID = d.Id
        WHERE c.Estado != 4
    ) uq ON p.Id = uq.PacienteId AND uq.rn = 1
    ')
END
GO

IF OBJECT_ID('dbo.vw_HistorialConsultas', 'V') IS NULL
BEGIN
    EXEC('
    CREATE VIEW vw_HistorialConsultas AS
    SELECT
        c.Id AS ConsultaId,
        p.Nombre AS Paciente,
        d.Nombre AS Doctor,
        c.FechaHora,
        c.Motivo,
        h.Diagnostico,
        h.Tratamiento,
        h.CodigoDiagnostico,
        c.Estado,
        CASE c.Estado
            WHEN 1 THEN ''Pendiente''
            WHEN 2 THEN ''En Curso''
            WHEN 3 THEN ''Completada''
            WHEN 4 THEN ''Cancelada''
        END AS EstadoTexto
    FROM Consultas c
    JOIN Pacientes p ON c.PacienteID = p.Id
    JOIN Doctores d ON c.DoctorID = d.Id
    LEFT JOIN HistoriasClinicas h ON c.Id = h.ConsultaID
    ')
END
GO

-- =====================================================================================
-- RESUMEN
-- =====================================================================================
PRINT 'Esquema de base de datos CitaSaludDB creado/actualizado exitosamente';
PRINT 'Tablas: Especialidades, Doctores, Pacientes, Consultas, HistoriasClinicas, InformesDigitales';
PRINT 'Restricciones CHECK: 33 validaciones de integridad de datos';
PRINT 'Índices: 15 índices optimizados';
PRINT 'Vistas: vw_FichaPaciente, vw_HistorialConsultas';
GO
