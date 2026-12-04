using CitaSalud.Domain.Enums;

namespace CitaSalud.Domain.Entities;

public class InformeDigital
{
    public int Id { get; set; }
    public int PacienteId { get; set; }
    public int? ConsultaId { get; set; }
    public string NombreArchivo { get; set; } = string.Empty;
    public string ContentType { get; set; } = "application/octet-stream";

    /// <summary>Ruta relativa del archivo cuando se usa almacenamiento en disco.</summary>
    public string? RutaArchivo { get; set; }

    /// <summary>Contenido binario cuando se usa almacenamiento en base de datos.</summary>
    public byte[]? Contenido { get; set; }

    public long TamanoBytes { get; set; }
    public string? HashSha256 { get; set; }
    public DateTime FechaSubida { get; set; } = DateTime.UtcNow;
    public TipoInforme Tipo { get; set; } = TipoInforme.Examen;
    public string? SubidoPor { get; set; }
    public byte[] RowVersion { get; set; } = Array.Empty<byte>();

    public Paciente Paciente { get; set; } = null!;
    public Consulta? Consulta { get; set; }
}
