namespace CitaSalud.Domain.Entities;

/// <summary>
/// Asociación explícita entre un doctor y una especialidad.
/// </summary>
public class DoctorEspecialidad
{
    public int DoctorId { get; set; }
    public int EspecialidadId { get; set; }

    public Doctor Doctor { get; set; } = null!;
    public Especialidad Especialidad { get; set; } = null!;
}
