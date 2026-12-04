namespace CitaSalud.Domain.Entities;

/// <summary>
/// Medicamento incluido en una receta médica.
/// </summary>
public class MedicamentoRecetado
{
    public int Id { get; set; }
    public int RecetaMedicaId { get; set; }

    public string Nombre { get; set; } = string.Empty;
    public string Dosis { get; set; } = string.Empty;
    public string? ViaAdministracion { get; set; }
    public string Frecuencia { get; set; } = string.Empty;
    public string? Duracion { get; set; }
    public int? Cantidad { get; set; }
    public int Orden { get; set; }

    public RecetaMedica RecetaMedica { get; set; } = null!;
}
