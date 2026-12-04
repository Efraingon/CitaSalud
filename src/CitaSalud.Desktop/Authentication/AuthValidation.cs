using System.Text.RegularExpressions;

namespace CitaSalud.Desktop.Authentication;

/// <summary>Validaciones compartidas por las pantallas de acceso y usuarios.</summary>
internal static partial class AuthValidation
{
    internal const int LongitudMinimaContrasena = 8;

    internal static bool EsNombreUsuarioValido(string? nombreUsuario)
    {
        if (string.IsNullOrWhiteSpace(nombreUsuario))
            return false;

        var valor = nombreUsuario.Trim();
        return valor.Length <= 80 && !valor.Any(char.IsWhiteSpace);
    }

    internal static bool EsCorreoValido(string? correo)
    {
        if (string.IsNullOrWhiteSpace(correo))
            return true;

        return CorreoValido().IsMatch(correo.Trim());
    }

    internal static bool EsContrasenaFuerte(string? contrasena)
    {
        if (string.IsNullOrWhiteSpace(contrasena) || contrasena.Length < LongitudMinimaContrasena)
            return false;

        return contrasena.Any(char.IsUpper)
            && contrasena.Any(char.IsLower)
            && contrasena.Any(char.IsDigit)
            && contrasena.Any(c => !char.IsLetterOrDigit(c));
    }

    internal static IReadOnlyList<string> ObtenerReglasContrasena()
    {
        return
        [
            "Al menos 8 caracteres",
            "Una letra mayúscula",
            "Una letra minúscula",
            "Un número",
            "Un carácter especial"
        ];
    }

    [GeneratedRegex(@"^[^\s@]+@[^\s@]+\.[^\s@]+$", RegexOptions.CultureInvariant)]
    private static partial Regex CorreoValido();
}
