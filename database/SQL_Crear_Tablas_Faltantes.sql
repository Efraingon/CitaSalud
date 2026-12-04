-- =====================================================================================
-- SCRIPT PARA CREAR TABLAS FALTANTES CON VALIDACIONES - SQL Server 2019
-- Crea Doctores, Consultas, HistoriasClinicas, InformesDigitales si no existen
-- =====================================================================================

USE CitaSaludDB;
GO

-- =====================================================================================
-- TABLA: Doctores (si no existe)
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
    CREATE INDEX IX_Doctores_Especialidad ON Doctores(EspecialidadID);
    CREATE INDEX IX_Doctores_Estado ON Doctores(Estado);
    PRINT 'Tabla Doctores creada con validaciones';
END
ELSE
    PRINT 'Tabla Doctores ya existe';
GO

-- =====================================================================================
-- TABLA: Consultas (si no existe)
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
    CREATE INDEX IX_Consultas_Paciente_Fecha ON Consultas(PacienteID, FechaHora);
    CREATE INDEX IX_Consultas_Doctor_Fecha ON Consultas(DoctorID, FechaHora);
    CREATE INDEX IX_Consultas_Estado ON Consultas(Estado);
    PRINT 'Tabla Consultas creada con validaciones';
END
ELSE
    PRINT 'Tabla Consultas ya existe';
GO

-- =====================================================================================
-- TABLA: HistoriasClinicas (si no existe)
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
    CREATE INDEX IX_HistoriasClinicas_Paciente ON HistoriasClinicas(PacienteID);
    CREATE INDEX IX_HistoriasClinicas_Consulta ON HistoriasClinicas(ConsultaID);
    CREATE INDEX IX_HistoriasClinicas_Fecha ON HistoriasClinicas(Fecha);
    PRINT 'Tabla HistoriasClinicas creada con validaciones';
END
ELSE
    PRINT 'Tabla HistoriasClinicas ya existe';
GO

-- =====================================================================================
-- TABLA: InformesDigitales (si no existe)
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
    CREATE INDEX IX_InformesDigitales_Paciente_Fecha ON InformesDigitales(PacienteID, FechaSubida DESC);
    CREATE INDEX IX_InformesDigitales_Tipo ON InformesDigitales(Tipo);
    PRINT 'Tabla InformesDigitales creada con validaciones';
END
ELSE
    PRINT 'Tabla InformesDigitales ya existe';
GO

-- =====================================================================================
-- VISTAS (si no existen)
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
    PRINT 'Vista vw_FichaPaciente creada';
END
ELSE
    PRINT 'Vista vw_FichaPaciente ya existe';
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
    PRINT 'Vista vw_HistorialConsultas creada';
END
ELSE
    PRINT 'Vista vw_HistorialConsultas ya existe';
GO

PRINT '========================================';
PRINT 'Esquema completo creado/verificado';
PRINT '========================================';
GO
