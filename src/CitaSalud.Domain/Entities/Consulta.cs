using CitaSalud.Domain.Enums;

namespace CitaSalud.Domain.Entities;

public class Consulta
{
    public int Id { get; set; }
    public int PacienteId { get; set; }
    public int DoctorId { get; set; }
    public DateTime FechaHora { get; set; }
    public string Motivo { get; set; } = string.Empty;
    public EstadoConsulta? Estado { get; set; } = EstadoConsulta.Pendiente;

    // Constantes vitales tomadas durante la consulta.
    public decimal? PesoKg { get; set; }
    public decimal? TallaCm { get; set; }
    public short? PresionSistolica { get; set; }
    public short? PresionDiastolica { get; set; }
    public short? FrecuenciaCardiaca { get; set; }
    public decimal? TemperaturaC { get; set; }
    public byte? SaturacionOxigeno { get; set; }
    public byte? FrecuenciaRespiratoria { get; set; }

    public DateTime FechaCreacion { get; set; } = DateTime.UtcNow;
    public byte[] RowVersion { get; set; } = Array.Empty<byte>();

    public Paciente Paciente { get; set; } = null!;
    public Doctor Doctor { get; set; } = null!;
    public HistoriaClinica? HistoriaClinica { get; set; }
    public ICollection<InformeDigital> Informes { get; set; } = new List<InformeDigital>();
    public ICollection<RecetaMedica> Recetas { get; set; } = new List<RecetaMedica>();
}
