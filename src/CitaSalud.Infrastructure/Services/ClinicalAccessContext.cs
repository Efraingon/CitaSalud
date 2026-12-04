namespace CitaSalud.Infrastructure.Services;

/// <summary>
/// Estado de acceso clínico de la sesión actual.
/// Se registra como scoped en el contenedor de dependencias.
/// </summary>
public class ClinicalAccessContext
{
    public bool EstaAutenticado { get; private set; }
    public bool EsAdministrador { get; private set; }
    public int? UsuarioId { get; private set; }
    public int? DoctorId { get; private set; }
    public string NombreUsuario { get; private set; } = string.Empty;

    public event Action? Cambiado;

    /// <summary>
    /// Inicia una sesión clínica. Todo usuario, incluido un administrador,
    /// debe estar vinculado a un doctor.
    /// </summary>
    public void Autenticar(int usuarioId, int doctorId, bool esAdmin, string nombreUsuario)
    {
        if (usuarioId <= 0)
            throw new ArgumentOutOfRangeException(nameof(usuarioId), "El usuario de la sesión es inválido.");
        if (doctorId <= 0)
            throw new ArgumentOutOfRangeException(nameof(doctorId), "El doctor de la sesión es inválido.");
        if (string.IsNullOrWhiteSpace(nombreUsuario))
            throw new ArgumentException("El nombre de usuario de la sesión es obligatorio.", nameof(nombreUsuario));

        UsuarioId = usuarioId;
        DoctorId = doctorId;
        EsAdministrador = esAdmin;
        NombreUsuario = nombreUsuario.Trim();
        EstaAutenticado = true;

        Cambiado?.Invoke();
    }

    /// <summary>
    /// Cierra la sesión clínica y elimina todos sus privilegios.
    /// </summary>
    public void CerrarSesion()
    {
        UsuarioId = null;
        DoctorId = null;
        EsAdministrador = false;
        NombreUsuario = string.Empty;
        EstaAutenticado = false;

        Cambiado?.Invoke();
    }

    /// <summary>
    /// Verifica que la sesión actual pueda operar sobre el doctor indicado.
    /// Los administradores tienen alcance global; un médico solo puede operar
    /// sobre el doctor al que está vinculado.
    /// </summary>
    public void EnsureAccesoDoctor(int doctorId)
    {
        if (!EstaAutenticado)
            throw new UnauthorizedAccessException("No hay una sesión clínica autenticada.");
        if (doctorId <= 0)
            throw new ArgumentOutOfRangeException(nameof(doctorId), "El doctor solicitado es inválido.");

        if (!EsAdministrador && DoctorId != doctorId)
            throw new UnauthorizedAccessException("El usuario médico no tiene acceso al doctor solicitado.");
    }

    /// <summary>
    /// Crea el contexto sin restricciones utilizado únicamente por el constructor
    /// de compatibilidad de <see cref="ClinicalService"/> para smoke tests.
    /// </summary>
    internal static ClinicalAccessContext CrearSinRestricciones()
    {
        return new ClinicalAccessContext
        {
            EstaAutenticado = true,
            EsAdministrador = true
        };
    }
}
