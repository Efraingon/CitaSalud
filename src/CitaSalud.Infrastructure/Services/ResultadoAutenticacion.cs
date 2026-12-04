using CitaSalud.Domain.Entities;

namespace CitaSalud.Infrastructure.Services;

/// <summary>Resultado de un intento de autenticación.</summary>
public sealed class ResultadoAutenticacion
{
    public bool Exitoso { get; set; }
    public string? Error { get; set; }
    public Usuario? Usuario { get; set; }
}
