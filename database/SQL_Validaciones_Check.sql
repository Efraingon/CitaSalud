-- =====================================================================================
-- SCRIPT DE VALIDACIONES CHECK CONSTRAINTS - SQL Server 2019
-- Agrega restricciones de integridad a tablas existentes en CitaSaludDB
-- =====================================================================================

USE CitaSaludDB;
GO

-- Función helper para agregar CHECK solo si no existe
-- SQL Server no tiene IF NOT EXISTS para CONSTRAINT directamente, así que verificamos manualmente

-- =====================================================================================
-- VALIDACIONES: Especialidades
-- =====================================================================================
IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Especialidades_Nombre_NoVacio]') AND type = 'C')
    ALTER TABLE Especialidades DROP CONSTRAINT CHK_Especialidades_Nombre_NoVacio;
ALTER TABLE Especialidades ADD CONSTRAINT CHK_Especialidades_Nombre_NoVacio CHECK (LEN(TRIM(NombreEspecialidad)) > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Especialidades_Nombre_Longitud]') AND type = 'C')
    ALTER TABLE Especialidades DROP CONSTRAINT CHK_Especialidades_Nombre_Longitud;
ALTER TABLE Especialidades ADD CONSTRAINT CHK_Especialidades_Nombre_Longitud CHECK (LEN(TRIM(NombreEspecialidad)) >= 3 AND LEN(TRIM(NombreEspecialidad)) <= 150);

GO

-- =====================================================================================
-- VALIDACIONES: Doctores
-- =====================================================================================
IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Doctores_Nombre_NoVacio]') AND type = 'C')
    ALTER TABLE Doctores DROP CONSTRAINT CHK_Doctores_Nombre_NoVacio;
ALTER TABLE Doctores ADD CONSTRAINT CHK_Doctores_Nombre_NoVacio CHECK (LEN(TRIM(Nombre)) > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Doctores_LicenciaMedica_Formato]') AND type = 'C')
    ALTER TABLE Doctores DROP CONSTRAINT CHK_Doctores_LicenciaMedica_Formato;
ALTER TABLE Doctores ADD CONSTRAINT CHK_Doctores_LicenciaMedica_Formato CHECK (LEN(TRIM(LicenciaMedica)) >= 5 AND LEN(TRIM(LicenciaMedica)) <= 50);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Doctores_Telefono_Formato]') AND type = 'C')
    ALTER TABLE Doctores DROP CONSTRAINT CHK_Doctores_Telefono_Formato;
ALTER TABLE Doctores ADD CONSTRAINT CHK_Doctores_Telefono_Formato CHECK (Telefono IS NULL OR (LEN(TRIM(Telefono)) >= 7 AND LEN(TRIM(Telefono)) <= 20));

GO

-- =====================================================================================
-- VALIDACIONES: Pacientes
-- =====================================================================================
IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Pacientes_Nombre_NoVacio]') AND type = 'C')
    ALTER TABLE Pacientes DROP CONSTRAINT CHK_Pacientes_Nombre_NoVacio;
ALTER TABLE Pacientes ADD CONSTRAINT CHK_Pacientes_Nombre_NoVacio CHECK (LEN(TRIM(Nombre)) > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Pacientes_Documento_NoVacio]') AND type = 'C')
    ALTER TABLE Pacientes DROP CONSTRAINT CHK_Pacientes_Documento_NoVacio;
ALTER TABLE Pacientes ADD CONSTRAINT CHK_Pacientes_Documento_NoVacio CHECK (LEN(TRIM(Documento)) > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Pacientes_FechaNacimiento_NoFutura]') AND type = 'C')
    ALTER TABLE Pacientes DROP CONSTRAINT CHK_Pacientes_FechaNacimiento_NoFutura;
ALTER TABLE Pacientes ADD CONSTRAINT CHK_Pacientes_FechaNacimiento_NoFutura CHECK (FechaNacimiento <= GETDATE());

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Pacientes_FechaNacimiento_Rango]') AND type = 'C')
    ALTER TABLE Pacientes DROP CONSTRAINT CHK_Pacientes_FechaNacimiento_Rango;
ALTER TABLE Pacientes ADD CONSTRAINT CHK_Pacientes_FechaNacimiento_Rango CHECK (FechaNacimiento >= '1900-01-01');

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Pacientes_Sexo_Valido]') AND type = 'C')
    ALTER TABLE Pacientes DROP CONSTRAINT CHK_Pacientes_Sexo_Valido;
ALTER TABLE Pacientes ADD CONSTRAINT CHK_Pacientes_Sexo_Valido CHECK (Sexo IN ('M', 'F', 'O'));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Pacientes_TipoSangre_Valido]') AND type = 'C')
    ALTER TABLE Pacientes DROP CONSTRAINT CHK_Pacientes_TipoSangre_Valido;
ALTER TABLE Pacientes ADD CONSTRAINT CHK_Pacientes_TipoSangre_Valido CHECK (TipoSangre IS NULL OR TipoSangre IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Pacientes_Telefono_Formato]') AND type = 'C')
    ALTER TABLE Pacientes DROP CONSTRAINT CHK_Pacientes_Telefono_Formato;
ALTER TABLE Pacientes ADD CONSTRAINT CHK_Pacientes_Telefono_Formato CHECK (Telefono IS NULL OR (LEN(TRIM(Telefono)) >= 7 AND LEN(TRIM(Telefono)) <= 20));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Pacientes_Correo_Formato]') AND type = 'C')
    ALTER TABLE Pacientes DROP CONSTRAINT CHK_Pacientes_Correo_Formato;
ALTER TABLE Pacientes ADD CONSTRAINT CHK_Pacientes_Correo_Formato CHECK (Correo IS NULL OR (Correo LIKE '%@%.%'));

GO

-- =====================================================================================
-- VALIDACIONES: Consultas
-- =====================================================================================
IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_FechaHora_NoFuturaExcesiva]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_FechaHora_NoFuturaExcesiva;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_FechaHora_NoFuturaExcesiva CHECK (FechaHora <= DATEADD(day, 365, GETDATE()));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_Motivo_NoVacio]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_Motivo_NoVacio;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_Motivo_NoVacio CHECK (Motivo IS NULL OR LEN(TRIM(Motivo)) > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_Estado_Valido]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_Estado_Valido;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_Estado_Valido CHECK (Estado BETWEEN 1 AND 4);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_PesoKg_Rango]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_PesoKg_Rango;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_PesoKg_Rango CHECK (PesoKg IS NULL OR (PesoKg > 0 AND PesoKg <= 300));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_TallaCm_Rango]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_TallaCm_Rango;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_TallaCm_Rango CHECK (TallaCm IS NULL OR (TallaCm > 0 AND TallaCm <= 250));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_PresionSistolica_Rango]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_PresionSistolica_Rango;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_PresionSistolica_Rango CHECK (PresionSistolica IS NULL OR (PresionSistolica > 0 AND PresionSistolica <= 300));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_PresionDiastolica_Rango]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_PresionDiastolica_Rango;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_PresionDiastolica_Rango CHECK (PresionDiastolica IS NULL OR (PresionDiastolica > 0 AND PresionDiastolica <= 200));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_Presion_SistolicaMayorQueDiastolica]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_Presion_SistolicaMayorQueDiastolica;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_Presion_SistolicaMayorQueDiastolica CHECK (PresionSistolica IS NULL OR PresionDiastolica IS NULL OR PresionSistolica > PresionDiastolica);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_FrecuenciaCardiaca_Rango]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_FrecuenciaCardiaca_Rango;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_FrecuenciaCardiaca_Rango CHECK (FrecuenciaCardiaca IS NULL OR (FrecuenciaCardiaca > 0 AND FrecuenciaCardiaca <= 220));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_TemperaturaC_Rango]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_TemperaturaC_Rango;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_TemperaturaC_Rango CHECK (TemperaturaC IS NULL OR (TemperaturaC >= 30.0 AND TemperaturaC <= 45.0));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_SaturacionOxigeno_Rango]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_SaturacionOxigeno_Rango;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_SaturacionOxigeno_Rango CHECK (SaturacionOxigeno IS NULL OR (SaturacionOxigeno >= 70 AND SaturacionOxigeno <= 100));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Consultas_FrecuenciaRespiratoria_Rango]') AND type = 'C')
    ALTER TABLE Consultas DROP CONSTRAINT CHK_Consultas_FrecuenciaRespiratoria_Rango;
ALTER TABLE Consultas ADD CONSTRAINT CHK_Consultas_FrecuenciaRespiratoria_Rango CHECK (FrecuenciaRespiratoria IS NULL OR (FrecuenciaRespiratoria > 0 AND FrecuenciaRespiratoria <= 60));

GO

-- =====================================================================================
-- VALIDACIONES: HistoriasClinicas
-- =====================================================================================
IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Historias_Diagnostico_NoVacio]') AND type = 'C')
    ALTER TABLE HistoriasClinicas DROP CONSTRAINT CHK_Historias_Diagnostico_NoVacio;
ALTER TABLE HistoriasClinicas ADD CONSTRAINT CHK_Historias_Diagnostico_NoVacio CHECK (LEN(TRIM(Diagnostico)) > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Historias_Fecha_NoFutura]') AND type = 'C')
    ALTER TABLE HistoriasClinicas DROP CONSTRAINT CHK_Historias_Fecha_NoFutura;
ALTER TABLE HistoriasClinicas ADD CONSTRAINT CHK_Historias_Fecha_NoFutura CHECK (Fecha <= GETDATE());

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Historias_CodigoDiagnostico_Formato]') AND type = 'C')
    ALTER TABLE HistoriasClinicas DROP CONSTRAINT CHK_Historias_CodigoDiagnostico_Formato;
ALTER TABLE HistoriasClinicas ADD CONSTRAINT CHK_Historias_CodigoDiagnostico_Formato CHECK (CodigoDiagnostico IS NULL OR (LEN(TRIM(CodigoDiagnostico)) >= 3 AND LEN(TRIM(CodigoDiagnostico)) <= 10));

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Historias_Tratamiento_Longitud]') AND type = 'C')
    ALTER TABLE HistoriasClinicas DROP CONSTRAINT CHK_Historias_Tratamiento_Longitud;
ALTER TABLE HistoriasClinicas ADD CONSTRAINT CHK_Historias_Tratamiento_Longitud CHECK (Tratamiento IS NULL OR LEN(TRIM(Tratamiento)) <= 500);

GO

-- =====================================================================================
-- VALIDACIONES: InformesDigitales
-- =====================================================================================
IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Informes_NombreArchivo_NoVacio]') AND type = 'C')
    ALTER TABLE InformesDigitales DROP CONSTRAINT CHK_Informes_NombreArchivo_NoVacio;
ALTER TABLE InformesDigitales ADD CONSTRAINT CHK_Informes_NombreArchivo_NoVacio CHECK (LEN(TRIM(NombreArchivo)) > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Informes_TamanoBytes_Positivo]') AND type = 'C')
    ALTER TABLE InformesDigitales DROP CONSTRAINT CHK_Informes_TamanoBytes_Positivo;
ALTER TABLE InformesDigitales ADD CONSTRAINT CHK_Informes_TamanoBytes_Positivo CHECK (TamanoBytes > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Informes_Tipo_Valido]') AND type = 'C')
    ALTER TABLE InformesDigitales DROP CONSTRAINT CHK_Informes_Tipo_Valido;
ALTER TABLE InformesDigitales ADD CONSTRAINT CHK_Informes_Tipo_Valido CHECK (Tipo BETWEEN 1 AND 3);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Informes_ContentType_NoVacio]') AND type = 'C')
    ALTER TABLE InformesDigitales DROP CONSTRAINT CHK_Informes_ContentType_NoVacio;
ALTER TABLE InformesDigitales ADD CONSTRAINT CHK_Informes_ContentType_NoVacio CHECK (LEN(TRIM(ContentType)) > 0);

IF EXISTS (SELECT 1 FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[CHK_Informes_HashSha256_Longitud]') AND type = 'C')
    ALTER TABLE InformesDigitales DROP CONSTRAINT CHK_Informes_HashSha256_Longitud;
ALTER TABLE InformesDigitales ADD CONSTRAINT CHK_Informes_HashSha256_Longitud CHECK (HashSha256 IS NULL OR LEN(HashSha256) = 64);

GO

-- =====================================================================================
-- MENSAJE DE CONFIRMACIÓN
-- =====================================================================================
PRINT '========================================';
PRINT 'Validaciones CHECK aplicadas exitosamente';
PRINT '========================================';
PRINT 'Especialidades: 2 validaciones';
PRINT 'Doctores: 3 validaciones';
PRINT 'Pacientes: 8 validaciones';
PRINT 'Consultas: 11 validaciones';
PRINT 'HistoriasClinicas: 4 validaciones';
PRINT 'InformesDigitales: 5 validaciones';
PRINT 'Total: 33 restricciones CHECK';
PRINT '========================================';
GO
