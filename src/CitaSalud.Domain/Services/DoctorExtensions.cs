using CitaSalud.Domain.Entities;

namespace CitaSalud.Domain.Services;

public static class DoctorExtensions
{
    /// <summary>
    /// Devuelve las especialidades del doctor ordenadas por nombre.
    /// </summary>
    public static IReadOnlyList<Especialidad> GetEspecialidades(this Doctor doctor)
    {
        return doctor.DoctorEspecialidades
            .Where(de => de.Especialidad is not null)
            .Select(de => de.Especialidad)
            .OrderBy(e => e.Nombre)
            .ToList();
    }

    /// <summary>
    /// Genera un resumen corto para mostrar en selectores o listados compactos.
    /// </summary>
    public static string GetEspecialidadesResumen(this Entities.Doctor doctor, int maximo = 2)
    {
        var especialidades = doctor.GetEspecialidades();
        if (especialidades.Count == 0)
            return "General";

        var visibles = especialidades.Take(maximo).Select(e => e.Nombre);
        var resumen = string.Join(", ", visibles);
        var restantes = especialidades.Count - maximo;

        return restantes > 0 ? $"{resumen} (+{restantes})" : resumen;
    }
}
