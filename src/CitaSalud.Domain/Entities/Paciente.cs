namespace CitaSalud.Domain.Entities;

public class Paciente
{
    public int Id { get; set; }
    public string Nombre { get; set; } = string.Empty;

    /// <summary>RIF venezolano (V-, E-, J-, G-, P-).</summary>
    public string Documento { get; set; } = string.Empty;

    public DateOnly FechaNacimiento { get; set; }
    public string? Telefono { get; set; }
    public string? Correo { get; set; }
    public string? Direccion { get; set; }

    /// <summary>M, F u O (otro).</summary>
    public string Sexo { get; set; } = "O";

    public string? TipoSangre { get; set; }
    public string? Alergias { get; set; }
    public string? ContactoEmergenciaNombre { get; set; }
    public string? ContactoEmergenciaTelefono { get; set; }
    public int? AseguradoraId { get; set; }
    public Aseguradora? AseguradoraNav { get; set; }
    public string? NumeroPoliza { get; set; }
    public bool Activo { get; set; } = true;
    public DateTime FechaRegistro { get; set; } = DateTime.UtcNow;
    public byte[] RowVersion { get; set; } = Array.Empty<byte>();

    public ICollection<Consulta> Consultas { get; set; } = new List<Consulta>();
    public ICollection<HistoriaClinica> Historias { get; set; } = new List<HistoriaClinica>();
    public ICollection<InformeDigital> Informes { get; set; } = new List<InformeDigital>();
}
