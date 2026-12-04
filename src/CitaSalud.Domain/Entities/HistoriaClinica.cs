namespace CitaSalud.Domain.Entities;

public class HistoriaClinica
{
    public int Id { get; set; }
    public int ConsultaId { get; set; }
    public int PacienteId { get; set; }
    // Se usa DateTime.Now (hora local) porque la BD tiene CHECK (Fecha <= GETDATE()).
    public DateTime Fecha { get; set; } = DateTime.Now;

    /// <summary>Código CIE-10, por ejemplo I10.</summary>
    public string? CodigoDiagnostico { get; set; }

    public string Diagnostico { get; set; } = string.Empty;
    public string? Tratamiento { get; set; }
    public string? NotasMedicas { get; set; }
    public byte[] RowVersion { get; set; } = Array.Empty<byte>();

    public Consulta Consulta { get; set; } = null!;
    public Paciente Paciente { get; set; } = null!;
}
