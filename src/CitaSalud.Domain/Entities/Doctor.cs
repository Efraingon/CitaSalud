namespace CitaSalud.Domain.Entities;

public class Doctor
{
    public int Id { get; set; }
    public string Nombre { get; set; } = string.Empty;
    public string LicenciaMedica { get; set; } = string.Empty;
    public string? Telefono { get; set; }
    public string? Correo { get; set; }
    public bool Estado { get; set; } = true;
    public DateTime FechaRegistro { get; set; } = DateTime.UtcNow;
    public byte[] RowVersion { get; set; } = Array.Empty<byte>();

    /// <summary>Especialidades que atiende el doctor. Un doctor puede tener varias.</summary>
    public ICollection<DoctorEspecialidad> DoctorEspecialidades { get; set; } = new List<DoctorEspecialidad>();
    public ICollection<Consulta> Consultas { get; set; } = new List<Consulta>();
    public ICollection<Usuario> Usuarios { get; set; } = new List<Usuario>();
}
