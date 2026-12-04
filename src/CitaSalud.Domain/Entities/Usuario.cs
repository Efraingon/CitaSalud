using CitaSalud.Domain.Enums;

namespace CitaSalud.Domain.Entities;

public class Usuario
{
    public int Id { get; set; }
    public string NombreUsuario { get; set; } = string.Empty;
    /// <summary>Forma canónica del nombre de usuario para búsquedas e índices.</summary>
    public string NombreUsuarioNormalizado { get; set; } = string.Empty;
    public string NombreCompleto { get; set; } = string.Empty;
    public string? Correo { get; set; }
    public string? Telefono { get; set; }
    public string ContrasenaHash { get; set; } = string.Empty;
    public string ContrasenaSalt { get; set; } = string.Empty;
    public RolUsuario Rol { get; set; }
    public int DoctorId { get; set; }
    public bool Estado { get; set; } = true;
    public DateTime FechaRegistro { get; set; } = DateTime.UtcNow;
    public DateTime? UltimoAcceso { get; set; }
    public bool RequiereCambiarContrasena { get; set; }

    public Doctor Doctor { get; set; } = null!;
}
