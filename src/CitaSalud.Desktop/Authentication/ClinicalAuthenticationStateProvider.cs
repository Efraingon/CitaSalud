using CitaSalud.Infrastructure.Services;
using Microsoft.AspNetCore.Components.Authorization;
using System.Security.Claims;

namespace CitaSalud.Desktop.Authentication;

/// <summary>
/// Proveedor de estado de autenticación para el host Blazor Hybrid.
/// La sesión es local al proceso WPF y se deriva de ClinicalAccessContext.
/// </summary>
public sealed class ClinicalAuthenticationStateProvider : AuthenticationStateProvider, IDisposable
{
    private const string EsquemaLocal = "CitaSaludDesktop";
    private readonly ClinicalAccessContext _accessContext;
    private bool _eliminado;

    public ClinicalAuthenticationStateProvider(ClinicalAccessContext accessContext)
    {
        _accessContext = accessContext;
        _accessContext.Cambiado += OnAccesoCambiado;
    }

    public override Task<AuthenticationState> GetAuthenticationStateAsync()
    {
        return Task.FromResult(CrearEstado());
    }

    private void OnAccesoCambiado()
    {
        if (_eliminado)
            return;

        NotifyAuthenticationStateChanged(Task.FromResult(CrearEstado()));
    }

    private AuthenticationState CrearEstado()
    {
        if (!_accessContext.EstaAutenticado || _accessContext.UsuarioId is null)
        {
            return new AuthenticationState(new ClaimsPrincipal(new ClaimsIdentity()));
        }

        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, _accessContext.UsuarioId.Value.ToString()),
            new(ClaimTypes.Name, _accessContext.NombreUsuario)
        };

        if (_accessContext.DoctorId is int doctorId)
        {
            claims.Add(new Claim("doctor_id", doctorId.ToString()));
        }

        claims.Add(new Claim(
            ClaimTypes.Role,
            _accessContext.EsAdministrador ? "Administrador" : "Medico"));

        var identity = new ClaimsIdentity(claims, EsquemaLocal, ClaimTypes.Name, ClaimTypes.Role);
        return new AuthenticationState(new ClaimsPrincipal(identity));
    }

    public void Dispose()
    {
        if (_eliminado)
            return;

        _eliminado = true;
        _accessContext.Cambiado -= OnAccesoCambiado;
    }
}
