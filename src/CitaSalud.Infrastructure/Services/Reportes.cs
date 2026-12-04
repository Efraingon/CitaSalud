namespace CitaSalud.Infrastructure.Services;

/// <summary>Fila del reporte de atenciones por cliente (paciente).</summary>
public record FilaReportePacientes(
    int PacienteId,
    string Nombre,
    string Documento,
    string Telefono,
    int Consultas,
    int Recetas,
    DateTime? UltimaVisita);

/// <summary>Fila del reporte de productividad por doctor.</summary>
public record FilaReporteDoctores(
    int DoctorId,
    string Nombre,
    string Especialidades,
    int Consultas,
    int Completadas,
    int Canceladas,
    int PacientesAtendidos,
    int Recetas);
