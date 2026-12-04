namespace CitaSalud.Domain.Entities;

public class Aseguradora
{
    public int Id { get; set; }
    public string Nombre { get; set; } = string.Empty;
    public bool Activo { get; set; } = true;
    public DateTime FechaRegistro { get; set; } = DateTime.UtcNow;

    public ICollection<Paciente> Pacientes { get; set; } = new List<Paciente>();
}
