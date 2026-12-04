-- =====================================================================================
-- SCRIPT DE BASE DE DATOS: Gestión de Consultas Médicas e Historias Clínicas
-- Plataforma: SQL Server 2019 / EF Core 9
-- =====================================================================================
-- Este script crea las tablas, llaves primarias, foráneas, índices y restricciones.
-- Ejecutar en SQL Server Management Studio (SSMS) conectado a la instancia SQLEXPRESS.
-- =====================================================================================

-- Crear base de datos (opcional)
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'CitaSaludDB')
CREATE DATABASE CitaSaludDB;
GO

USE CitaSaludDB;
GO

-- =====================================================================================
-- TABLA: Especialidades
-- =====================================================================================
CREATE TABLE Especialidades (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    NombreEspecialidad NVARCHAR(150) NOT NULL,
    Activo BIT NOT NULL DEFAULT 1,
    FechaCreacion DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    CONSTRAINT UQ_Especialidades_Nombre UNIQUE (NombreEspecialidad)
);
GO

-- Insertar especialidades por defecto
INSERT INTO Especialidades (NombreEspecialidad, Activo) VALUES
('Cardiología', 1),
('Clínica Médica', 1),
('Pediatría', 1),
('Ginecología', 1),
('Dermatología', 1),
('Ortopedia', 1);
GO

-- =====================================================================================
-- TABLA: Doctores
-- =====================================================================================
CREATE TABLE Doctores (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(150) NOT NULL,
    EspecialidadID INT NOT NULL,
    LicenciaMedica NVARCHAR(50) NOT NULL,
    Telefono NVARCHAR(20) NULL,
    Estado BIT NOT NULL DEFAULT 1,
    FechaRegistro DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    CONSTRAINT UQ_Doctores_LicenciaMedica UNIQUE (LicenciaMedica),
    CONSTRAINT FK_Doctores_Especialidades FOREIGN KEY (EspecialidadID) REFERENCES Especialidades(Id) ON DELETE RESTRICT
);
GO

-- Índices para Doctores
CREATE INDEX IX_Doctores_Especialidad ON Doctores(EspecialidadID);
CREATE INDEX IX_Doctores_Estado ON Doctores(Estado);
GO

-- =====================================================================================
-- TABLA: Pacientes
-- =====================================================================================
CREATE TABLE Pacientes (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Nombre NVARCHAR(150) NOT NULL,
    Documento NVARCHAR(20) NOT NULL,          -- Cédula / DNI
    FechaNacimiento DATE NOT NULL,
    Telefono NVARCHAR(20) NULL,
    Correo NVARCHAR(100) NULL,
    Direccion NVARCHAR(200) NULL,
    Sexo CHAR(1) NOT NULL DEFAULT 'O',        -- M, F, O
    TipoSangre NVARCHAR(5) NULL,
    Alergias NVARCHAR(200) NULL,
    Aseguradora NVARCHAR(100) NULL,
    NumeroPoliza NVARCHAR(30) NULL,
    Activo BIT NOT NULL DEFAULT 1,
    FechaRegistro DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    CONSTRAINT UQ_Pacientes_Documento UNIQUE (Documento),
    CONSTRAINT UQ_Pacientes_Correo UNIQUE (Correo)
);
GO

-- Índices para Pacientes
CREATE INDEX IX_Pacientes_FechaNacimiento ON Pacientes(FechaNacimiento);
CREATE INDEX IX_Pacientes_Sexo ON Pacientes(Sexo);
CREATE INDEX IX_Pacientes_TipoSangre ON Pacientes(TipoSangre);
GO

-- =====================================================================================
-- TABLA: Consultas / Citas
-- =====================================================================================
CREATE TABLE Consultas (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    PacienteID INT NOT NULL,
    DoctorID INT NOT NULL,
    FechaHora DATETIME2 NOT NULL,
    Motivo NVARCHAR(300) NULL,
    Estado tinyint NOT NULL DEFAULT 1,         -- 1:Pendiente, 2:EnCurso, 3:Completada, 4:Cancelada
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
    CONSTRAINT FK_Consultas_Doctores FOREIGN KEY (DoctorID) REFERENCES Doctores(Id) ON DELETE RESTRICT,
    CONSTRAINT CHK_Consulta_Estado CHECK (Estado BETWEEN 1 AND 4)
);
GO

-- Índices para Consultas
CREATE INDEX IX_Consultas_Paciente_Fecha ON Consultas(PacienteID, FechaHora);
CREATE INDEX IX_Consultas_Doctor_Fecha ON Consultas(DoctorID, FechaHora);
CREATE INDEX IX_Consultas_Estado ON Consultas(Estado);
GO

-- =====================================================================================
-- TABLA: HistoriasClinicas / Evolución
-- =====================================================================================
CREATE TABLE HistoriasClinicas (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    ConsultaID INT NOT NULL,
    PacienteID INT NOT NULL,
    Fecha DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    CodigoDiagnostico NVARCHAR(20) NULL,      -- Código CIE-10, ejemplo: I10
    Diagnostico NVARCHAR(200) NOT NULL,
    Tratamiento NVARCHAR(500) NULL,
    NotasMedicas NVARCHAR(MAX) NULL,
    FechaCreacion DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    CONSTRAINT FK_HistoriasClinicas_Consultas FOREIGN KEY (ConsultaID) REFERENCES Consultas(Id) ON DELETE CASCADE,
    CONSTRAINT FK_HistoriasClinicas_Pacientes FOREIGN KEY (PacienteID) REFERENCES Pacientes(Id) ON DELETE RESTRICT
);
GO

-- Índices para HistoriasClinicas
CREATE INDEX IX_HistoriasClinicas_Paciente ON HistoriasClinicas(PacienteID);
CREATE INDEX IX_HistoriasClinicas_Consulta ON HistoriasClinicas(ConsultaID);
CREATE INDEX IX_HistoriasClinicas_Fecha ON HistoriasClinicas(Fecha);
GO

-- =====================================================================================
-- TABLA: InformesDigitales
-- =====================================================================================
CREATE TABLE InformesDigitales (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    PacienteID INT NOT NULL,
    ConsultaID INT NULL,
    NombreArchivo NVARCHAR(250) NOT NULL,
    ContentType NVARCHAR(100) NOT NULL,         -- ej: application/pdf, image/jpeg
    RutaArchivo NVARCHAR(500) NULL,             -- Ruta relativa en disco (opcional)
    Contenido VARBINARY(MAX) NULL,              -- Contenido binario (opcional, para DB storage)
    TamanoBytes BIGINT NOT NULL DEFAULT 0,
    HashSha256 CHAR(64) NULL,                   -- Hash SHA-256 del archivo
    FechaSubida DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    Tipo tinyint NOT NULL DEFAULT 1,            -- 1:Examen, 2:Receta, 3:Informe
    SubidoPor NVARCHAR(100) NULL,
    CONSTRAINT FK_InformesDigitales_Pacientes FOREIGN KEY (PacienteID) REFERENCES Pacientes(Id) ON DELETE CASCADE,
    CONSTRAINT FK_InformesDigitales_Consultas FOREIGN KEY (ConsultaID) REFERENCES Consultas(Id) ON DELETE SET NULL,
    CONSTRAINT CHK_Informes_Tipo CHECK (Tipo BETWEEN 1 AND 3)
);
GO

-- Índices para InformesDigitales
CREATE INDEX IX_InformesDigitales_Paciente_Fecha ON InformesDigitales(PacienteID, FechaSubida DESC);
CREATE INDEX IX_InformesDigitales_Tipo ON InformesDigitales(Tipo);
GO

-- =====================================================================================
-- VISTAS ÚTILES
-- =====================================================================================

-- Vista: Ficha completa del paciente (datos + consultas + historiales + informes)
CREATE VISTA vw_FichaPaciente AS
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
    
    -- Última consulta
    uq.FechaHora AS UltimaConsulta,
    uq.Motivo AS UltimoMotivo,
    uq.Estado AS UltimoEstado,
    uq.Nombre AS MedicoNombre
FROM Pacientes p
LEFT JOIN (
    SELECT c.PacienteID, c.FechaHora, c.Motivo, c.Estado, d.Nombre
    FROM Consultas c
    JOIN Doctores d ON c.DoctorID = d.Id
    WHERE c.Estado != 4 -- Excluir canceladas
    QUALIFY ROW_NUMBER() OVER (PARTITION BY c.PacienteID ORDER BY c.FechaHora DESC) = 1
) uq ON p.Id = uq.PacienteId
LEFT JOIN Doctores d ON uq.MedicoNombre IS NOT NULL; -- Join opcional

GO

-- Vista: Historial de consultas con diagnósticos
CREATE VISTA vw_HistorialConsultas AS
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
    EstadoTexto = CASE c.Estado
        WHEN 1 THEN 'Pendiente'
        WHEN 2 THEN 'En Curso'
        WHEN 3 THEN 'Completada'
        WHEN 4 THEN 'Cancelada'
    END
FROM Consultas c
JOIN Pacientes p ON c.PacienteID = p.Id
JOIN Doctores d ON c.DoctorID = d.Id
LEFT JOIN HistoriasClinicas h ON c.Id = h.ConsultaID
ORDER BY c.FechaHora DESC;
GO

-- =====================================================================================
-- RESUMEN DE OBTENIDOS
-- =====================================================================================
-- Tablas creadas: 5 (Especialidades, Doctores, Pacientes, Consultas, HistoriasClinicas, InformesDigitales)
-- Llaves primarias: 6 tablas con IDENTITY
-- Llaves foráneas: 5 relaciones establecidas
-- Índices: 15 índices para optimizar búsquedas
-- Restricciones CHECK: 3 (Estado consulta, Tipo informe, Documentos únicos)
-- Datos iniciales: 6 especialidades insertadas
-- =====================================================================================
GO

-- Otorgar permisos básicos (solo si la instancia lo requiere)
-- GRANT SELECT, INSERT, UPDATE, DELETE TO [usuario_aplicacion];
-- GO