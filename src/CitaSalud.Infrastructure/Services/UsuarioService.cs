using CitaSalud.Domain.Entities;
using CitaSalud.Domain.Enums;
using CitaSalud.Domain.Exceptions;
using CitaSalud.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using System.Security.Cryptography;
using System.Text;

namespace CitaSalud.Infrastructure.Services;

/// <summary>
/// Servicio de administración de usuarios y autenticación por nombre de usuario.
/// </summary>
public sealed class UsuarioService
{
    private const int IteracionesPbkdf2 = 210_000;
    private const int TamanoSal = 16;
    private const int TamanoHash = 32;

    private static readonly byte[] SalFalsa = Enumerable.Repeat((byte)0x2A, TamanoSal).ToArray();
    private static readonly byte[] HashFalso = Rfc2898DeriveBytes.Pbkdf2(
        "comparacion-falsa",
        SalFalsa,
        IteracionesPbkdf2,
        HashAlgorithmName.SHA256,
        TamanoHash);

    private readonly ApplicationDbContext _context;
    private readonly ClinicalAccessContext _accessContext;

    public UsuarioService(ApplicationDbContext context, ClinicalAccessContext accessContext)
    {
        _context = context;
        _accessContext = accessContext;
    }

    public async Task<bool> HayUsuariosAsync()
    {
        return await _context.Usuarios.AnyAsync().ConfigureAwait(false);
    }

    public async Task<ResultadoAutenticacion> AutenticarAsync(string nombreUsuario, string contrasena)
    {
        if (!TryNormalizarNombreUsuario(nombreUsuario, out var normalizado) ||
            string.IsNullOrEmpty(contrasena))
        {
            return new ResultadoAutenticacion
            {
                Exitoso = false,
                Error = "El nombre de usuario y la contraseña son obligatorios."
            };
        }

        var usuario = await _context.Usuarios
            .Include(u => u.Doctor)
            .SingleOrDefaultAsync(u => u.NombreUsuarioNormalizado == normalizado)
            .ConfigureAwait(false);

        if (usuario == null)
        {
            // Mantiene un costo de verificación similar para no revelar por tiempo
            // si el nombre de usuario existe.
            _ = VerificarContrasena(contrasena, Convert.ToBase64String(HashFalso), Convert.ToBase64String(SalFalsa));
            return new ResultadoAutenticacion
            {
                Exitoso = false,
                Error = "Nombre de usuario o contraseña incorrectos."
            };
        }

        var contraseñaCorrecta = VerificarContrasena(
            contrasena,
            usuario.ContrasenaHash,
            usuario.ContrasenaSalt);

        if (!contraseñaCorrecta)
        {
            return new ResultadoAutenticacion
            {
                Exitoso = false,
                Error = "Nombre de usuario o contraseña incorrectos."
            };
        }

        if (!usuario.Estado)
        {
            return new ResultadoAutenticacion
            {
                Exitoso = false,
                Error = "La cuenta de usuario está inactiva."
            };
        }

        if (usuario.Doctor is null || !usuario.Doctor.Estado)
        {
            return new ResultadoAutenticacion
            {
                Exitoso = false,
                Error = "El doctor asociado está inactivo; contacte al administrador."
            };
        }

        usuario.UltimoAcceso = DateTime.UtcNow;
        await _context.SaveChangesAsync(true, default).ConfigureAwait(false);

        _accessContext.Autenticar(
            usuario.Id,
            usuario.DoctorId,
            usuario.Rol == RolUsuario.Administrador,
            usuario.NombreUsuario);

        return new ResultadoAutenticacion
        {
            Exitoso = true,
            Usuario = usuario
        };
    }

    public async Task CrearAdministradorInicialAsync(
        string nombreUsuario,
        string nombreCompleto,
        string? correo,
        string? telefono,
        int doctorId,
        string contrasena)
    {
        if (await HayUsuariosAsync().ConfigureAwait(false))
            throw new ClinicalException("Ya existe al menos un usuario; el administrador inicial solo puede crearse una vez.");

        var doctorVinculado = await _context.Doctores
            .AsNoTracking()
            .FirstOrDefaultAsync(d => d.Id == doctorId)
            .ConfigureAwait(false);

        if (doctorVinculado is null)
            throw new ClinicalException($"No se encontró el doctor con ID {doctorId}.");
        if (!doctorVinculado.Estado)
            throw new ClinicalException("El doctor vinculado está inactivo; active el doctor antes de crear la cuenta.");

        var (nombreUsuarioLimpio, nombreUsuarioNormalizado) = ValidarNombreUsuario(nombreUsuario);
        var correoLimpio = ValidarCorreo(correo);
        var telefonoLimpio = ValidarTelefono(telefono);
        ValidarNombreCompleto(nombreCompleto);
        ValidarContrasena(contrasena);

        var (hash, salt) = CrearHash(contrasena);
        var usuario = new Usuario
        {
            NombreUsuario = nombreUsuarioLimpio,
            NombreCompleto = nombreCompleto.Trim(),
            Correo = correoLimpio,
            Telefono = telefonoLimpio,
            ContrasenaHash = hash,
            ContrasenaSalt = salt,
            Rol = RolUsuario.Administrador,
            DoctorId = doctorId,
            Estado = true,
            FechaRegistro = DateTime.UtcNow,
            RequiereCambiarContrasena = true
        };

        usuario.NombreUsuarioNormalizado = nombreUsuarioNormalizado;
        _context.Usuarios.Add(usuario);
        await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
    }

    public async Task<List<Usuario>> ListarAsync()
    {
        ExigirAdministrador();

        return await _context.Usuarios
            .AsNoTracking()
            .Include(u => u.Doctor)
            .OrderBy(u => u.NombreCompleto)
            .ThenBy(u => u.NombreUsuario)
            .ToListAsync(default)
            .ConfigureAwait(false);
    }

    public async Task<Usuario?> ObtenerAsync(int id)
    {
        ExigirAutenticado();

        if (!_accessContext.EsAdministrador && _accessContext.UsuarioId != id)
            throw new UnauthorizedAccessException("El usuario médico solo puede consultar su propio perfil.");

        return await _context.Usuarios
            .AsNoTracking()
            .Include(u => u.Doctor)
            .FirstOrDefaultAsync(u => u.Id == id)
            .ConfigureAwait(false);
    }

    public async Task CrearAsync(Usuario usuario, string contrasena)
    {
        ExigirAdministrador();

        if (usuario == null)
            throw new ArgumentNullException(nameof(usuario));

        var (nombreUsuarioLimpio, nombreUsuarioNormalizado) = ValidarNombreUsuario(usuario.NombreUsuario);
        ValidarNombreCompleto(usuario.NombreCompleto);
        ValidarRol(usuario.Rol);
        ValidarContrasena(contrasena);

        usuario.Correo = ValidarCorreo(usuario.Correo);
        usuario.Telefono = ValidarTelefono(usuario.Telefono);

        var doctorVinculado = await _context.Doctores
            .AsNoTracking()
            .FirstOrDefaultAsync(d => d.Id == usuario.DoctorId)
            .ConfigureAwait(false);

        if (doctorVinculado is null)
            throw new ClinicalException($"No se encontró el doctor con ID {usuario.DoctorId}.");
        if (!doctorVinculado.Estado)
            throw new ClinicalException("El doctor vinculado está inactivo; active el doctor antes de asignar la cuenta.");

        if (await ExisteNombreUsuarioAsync(nombreUsuarioNormalizado).ConfigureAwait(false))
            throw new ClinicalException("Ya existe un usuario con ese nombre de usuario.");

        var (hash, salt) = CrearHash(contrasena);
        usuario.NombreUsuario = nombreUsuarioLimpio;
        usuario.NombreCompleto = usuario.NombreCompleto.Trim();
        usuario.ContrasenaHash = hash;
        usuario.ContrasenaSalt = salt;
        usuario.FechaRegistro = DateTime.UtcNow;
        usuario.UltimoAcceso = null;
        usuario.Doctor = null!;

        usuario.NombreUsuarioNormalizado = nombreUsuarioNormalizado;
        _context.Usuarios.Add(usuario);
        await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
    }

    public async Task ActualizarAsync(Usuario usuario)
    {
        ExigirAdministrador();

        if (usuario == null)
            throw new ArgumentNullException(nameof(usuario));

        // El snapshot no rastreado conserva los valores realmente persistidos.
        // Así el control no puede omitirse si la entidad recibida ya está
        // rastreada y sus propiedades fueron modificadas antes de la llamada.
        var estadoPersistido = await _context.Usuarios
            .AsNoTracking()
            .Where(u => u.Id == usuario.Id)
            .Select(u => new { u.Rol, u.DoctorId, u.Estado })
            .SingleOrDefaultAsync(default)
            .ConfigureAwait(false);

        if (estadoPersistido == null)
            throw new ClinicalException($"No se encontró el usuario con ID {usuario.Id}.");

        // La sesión conserva rol, alcance y estado en memoria. Se bloquean
        // primero los cambios sensibles de la cuenta autenticada para evitar
        // que una actualización deje privilegios obsoletos en la sesión.
        var esCuentaAutenticadaActual = _accessContext.UsuarioId == usuario.Id;
        if (esCuentaAutenticadaActual)
        {
            if (usuario.Estado != estadoPersistido.Estado)
            {
                RestablecerUsuarioRastreado(usuario);

                if (!usuario.Estado)
                    throw new ClinicalException("No se puede desactivar la cuenta que está autenticada actualmente.");

                throw new ClinicalException("No se puede cambiar el estado de la cuenta que está autenticada actualmente.");
            }

            if (usuario.Rol != estadoPersistido.Rol)
            {
                RestablecerUsuarioRastreado(usuario);
                throw new ClinicalException("El administrador no puede cambiar su propio rol.");
            }

            if (usuario.DoctorId != estadoPersistido.DoctorId)
            {
                RestablecerUsuarioRastreado(usuario);
                throw new ClinicalException("El administrador no puede cambiar su propio doctor vinculado.");
            }
        }

        var (nombreUsuarioLimpio, nombreUsuarioNormalizado) = ValidarNombreUsuario(usuario.NombreUsuario);
        ValidarNombreCompleto(usuario.NombreCompleto);
        ValidarRol(usuario.Rol);

        var doctorVinculado = await _context.Doctores
            .AsNoTracking()
            .FirstOrDefaultAsync(d => d.Id == usuario.DoctorId)
            .ConfigureAwait(false);

        if (doctorVinculado is null)
            throw new ClinicalException($"No se encontró el doctor con ID {usuario.DoctorId}.");
        if (!doctorVinculado.Estado)
            throw new ClinicalException("El doctor vinculado está inactivo; active el doctor antes de asignar la cuenta.");

        if (await ExisteNombreUsuarioAsync(nombreUsuarioNormalizado, usuario.Id).ConfigureAwait(false))
            throw new ClinicalException("Ya existe un usuario con ese nombre de usuario.");

        var existente = await _context.Usuarios
            .FirstOrDefaultAsync(u => u.Id == usuario.Id)
            .ConfigureAwait(false);

        if (existente == null)
            throw new ClinicalException($"No se encontró el usuario con ID {usuario.Id}.");

        existente.NombreUsuario = nombreUsuarioLimpio;
        existente.NombreCompleto = usuario.NombreCompleto.Trim();
        existente.Correo = ValidarCorreo(usuario.Correo);
        existente.Telefono = ValidarTelefono(usuario.Telefono);
        existente.Rol = usuario.Rol;
        existente.DoctorId = usuario.DoctorId;
        existente.Estado = usuario.Estado;
        existente.RequiereCambiarContrasena = usuario.RequiereCambiarContrasena;

        existente.NombreUsuarioNormalizado = nombreUsuarioNormalizado;

        await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
    }

    public async Task CambiarContrasenaPropiaAsync(string contrasenaActual, string contrasenaNueva)
    {
        ExigirAutenticado();
        ValidarContrasena(contrasenaNueva);

        var usuarioId = _accessContext.UsuarioId
            ?? throw new UnauthorizedAccessException("La sesión no tiene un usuario válido.");

        var usuario = await _context.Usuarios
            .FirstOrDefaultAsync(u => u.Id == usuarioId)
            .ConfigureAwait(false);

        if (usuario == null)
            throw new ClinicalException("No se encontró el usuario de la sesión actual.");

        if (!VerificarContrasena(contrasenaActual, usuario.ContrasenaHash, usuario.ContrasenaSalt))
            throw new ClinicalException("La contraseña actual no es correcta.");

        var (hash, salt) = CrearHash(contrasenaNueva);
        usuario.ContrasenaHash = hash;
        usuario.ContrasenaSalt = salt;
        usuario.RequiereCambiarContrasena = false;

        await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
    }

    public async Task RestablecerContrasenaAsync(int usuarioId, string contrasenaNueva, bool requiereCambiar = true)
    {
        ExigirAdministrador();
        ValidarContrasena(contrasenaNueva);

        var usuario = await _context.Usuarios
            .FirstOrDefaultAsync(u => u.Id == usuarioId)
            .ConfigureAwait(false);

        if (usuario == null)
            throw new ClinicalException($"No se encontró el usuario con ID {usuarioId}.");

        var (hash, salt) = CrearHash(contrasenaNueva);
        usuario.ContrasenaHash = hash;
        usuario.ContrasenaSalt = salt;
        usuario.RequiereCambiarContrasena = requiereCambiar;

        await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
    }

    public void CerrarSesion()
    {
        _accessContext.CerrarSesion();
    }

    private async Task<bool> ExisteNombreUsuarioAsync(string nombreUsuarioNormalizado, int excluirUsuarioId = 0)
    {
        return await _context.Usuarios
            .AnyAsync(u =>
                u.NombreUsuarioNormalizado == nombreUsuarioNormalizado &&
                u.Id != excluirUsuarioId)
            .ConfigureAwait(false);
    }

    /// <summary>
    /// Revierte en memoria una entidad que ya estaba rastreada cuando una
    /// operación de la cuenta autenticada es rechazada. Así un SaveChanges
    /// posterior no puede persistir cambios sensibles omitiendo el control.
    /// </summary>
    private void RestablecerUsuarioRastreado(Usuario usuario)
    {
        var entrada = _context.ChangeTracker.Entries<Usuario>()
            .SingleOrDefault(e => e.Entity.Id == usuario.Id);

        if (entrada == null)
            return;

        entrada.CurrentValues.SetValues(entrada.OriginalValues);
        entrada.State = EntityState.Unchanged;
    }

    private void ExigirAdministrador()
    {
        ExigirAutenticado();

        if (!_accessContext.EsAdministrador)
            throw new UnauthorizedAccessException("La operación requiere permisos de administrador.");
    }

    private void ExigirAutenticado()
    {
        if (!_accessContext.EstaAutenticado)
            throw new UnauthorizedAccessException("No hay una sesión clínica autenticada.");
    }

    private static bool TryNormalizarNombreUsuario(string nombreUsuario, out string normalizado)
    {
        normalizado = string.Empty;

        if (string.IsNullOrWhiteSpace(nombreUsuario))
            return false;

        var limpio = nombreUsuario.Trim();
        if (limpio.Length > 80)
            return false;

        normalizado = limpio.ToUpperInvariant();
        return true;
    }

    private static (string Limpio, string Normalizado) ValidarNombreUsuario(string nombreUsuario)
    {
        if (!TryNormalizarNombreUsuario(nombreUsuario, out var normalizado))
            throw new ClinicalException("El nombre de usuario es obligatorio y no puede superar 80 caracteres.");

        return (nombreUsuario.Trim(), normalizado);
    }

    private static void ValidarNombreCompleto(string nombreCompleto)
    {
        if (string.IsNullOrWhiteSpace(nombreCompleto))
            throw new ClinicalException("El nombre completo es obligatorio.");
        if (nombreCompleto.Trim().Length > 150)
            throw new ClinicalException("El nombre completo no puede superar 150 caracteres.");
    }

    private static string? ValidarCorreo(string? correo)
    {
        if (string.IsNullOrWhiteSpace(correo))
            return null;

        var limpio = correo.Trim();
        if (limpio.Length > 150)
            throw new ClinicalException("El correo electrónico no puede superar 150 caracteres.");

        return limpio;
    }

    private static string? ValidarTelefono(string? telefono)
    {
        if (string.IsNullOrWhiteSpace(telefono))
            return null;

        var limpio = telefono.Trim();
        if (limpio.Length > 20)
            throw new ClinicalException("El teléfono no puede superar 20 caracteres.");

        return limpio;
    }

    private static void ValidarRol(RolUsuario rol)
    {
        if (rol != RolUsuario.Administrador && rol != RolUsuario.Medico)
            throw new ClinicalException("El rol del usuario no es válido.");
    }

    private static void ValidarContrasena(string contrasena)
    {
        if (string.IsNullOrEmpty(contrasena) || contrasena.Length < 8)
            throw new ClinicalException("La contraseña debe tener al menos 8 caracteres.");
        if (!contrasena.Any(char.IsUpper))
            throw new ClinicalException("La contraseña debe incluir al menos una letra mayúscula.");
        if (!contrasena.Any(char.IsLower))
            throw new ClinicalException("La contraseña debe incluir al menos una letra minúscula.");
        if (!contrasena.Any(char.IsDigit))
            throw new ClinicalException("La contraseña debe incluir al menos un dígito.");
        if (!contrasena.Any(c => char.IsPunctuation(c) || char.IsSymbol(c)))
            throw new ClinicalException("La contraseña debe incluir al menos un carácter especial.");
    }

    private static (string Hash, string Salt) CrearHash(string contrasena)
    {
        var salt = RandomNumberGenerator.GetBytes(TamanoSal);
        var hash = Rfc2898DeriveBytes.Pbkdf2(
            contrasena,
            salt,
            IteracionesPbkdf2,
            HashAlgorithmName.SHA256,
            TamanoHash);

        return (Convert.ToBase64String(hash), Convert.ToBase64String(salt));
    }

    private static bool VerificarContrasena(string contrasena, string hashBase64, string saltBase64)
    {
        if (string.IsNullOrEmpty(contrasena) ||
            string.IsNullOrWhiteSpace(hashBase64) ||
            string.IsNullOrWhiteSpace(saltBase64))
        {
            return false;
        }

        try
        {
            var hashEsperado = Convert.FromBase64String(hashBase64);
            var salt = Convert.FromBase64String(saltBase64);

            if (hashEsperado.Length == 0 || salt.Length != TamanoSal)
                return false;

            var hashCalculado = Rfc2898DeriveBytes.Pbkdf2(
                contrasena,
                salt,
                IteracionesPbkdf2,
                HashAlgorithmName.SHA256,
                hashEsperado.Length);

            return CryptographicOperations.FixedTimeEquals(hashEsperado, hashCalculado);
        }
        catch (FormatException)
        {
            return false;
        }
    }
}
