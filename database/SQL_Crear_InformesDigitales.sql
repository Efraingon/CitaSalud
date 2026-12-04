USE CitaSaludDB;
GO

-- Recrear InformesDigitales con NO ACTION en Consultas para evitar ciclo de cascada
IF OBJECT_ID('dbo.InformesDigitales', 'U') IS NOT NULL
    DROP TABLE InformesDigitales;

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
    CONSTRAINT FK_InformesDigitales_Consultas FOREIGN KEY (ConsultaID) REFERENCES Consultas(Id) ON DELETE NO ACTION,
    CONSTRAINT CHK_Informes_Tipo CHECK (Tipo BETWEEN 1 AND 3),
    CONSTRAINT CHK_Informes_NombreArchivo_NoVacio CHECK (LEN(TRIM(NombreArchivo)) > 0),
    CONSTRAINT CHK_Informes_TamanoBytes_Positivo CHECK (TamanoBytes > 0),
    CONSTRAINT CHK_Informes_ContentType_NoVacio CHECK (LEN(TRIM(ContentType)) > 0),
    CONSTRAINT CHK_Informes_HashSha256_Longitud CHECK (HashSha256 IS NULL OR LEN(HashSha256) = 64)
);

CREATE INDEX IX_InformesDigitales_Paciente_Fecha ON InformesDigitales(PacienteID, FechaSubida DESC);
CREATE INDEX IX_InformesDigitales_Tipo ON InformesDigitales(Tipo);

PRINT 'Tabla InformesDigitales creada correctamente con todas las validaciones';
GO
