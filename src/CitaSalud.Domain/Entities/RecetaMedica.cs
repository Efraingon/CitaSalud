namespace CitaSalud.Domain.Entities;

/// <summary>
/// Receta médica emitida como parte de una consulta.
/// </summary>
public class RecetaMedica
{
    public int Id { get; set; }
    public int ConsultaId { get; set; }

    /// <summary>Fecha local en que se emitió la receta.</summary>
    public DateTime FechaEmision { get; set; } = DateTime.Now;

    /// <summary>Indicaciones generales para el paciente.</summary>
    public string? Indicaciones { get; set; }

    public byte[] RowVersion { get; set; } = Array.Empty<byte>();

    public Consulta Consulta { get; set; } = null!;
    public ICollection<MedicamentoRecetado> Medicamentos { get; set; } = new List<MedicamentoRecetado>();
}
