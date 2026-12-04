using System;

namespace CitaSalud.Desktop;

/// <summary>
/// Servicio compartido (scoped) para mantener el estado del tema oscuro/claro
/// y notificar a los componentes Blazor cuando cambia.
/// También expone un evento estático para que WPF (MainWindow) pueda solicitar
/// el cambio de tema desde el header de la ventana.
/// </summary>
public class ThemeStateService
{
    private bool _isDarkMode = true;

    public bool IsDarkMode
    {
        get => _isDarkMode;
        private set
        {
            if (_isDarkMode != value)
            {
                _isDarkMode = value;
                OnThemeChanged?.Invoke();
            }
        }
    }

    public event Action? OnThemeChanged;

    /// <summary>
    /// Evento estático para notificación desde WPF (MainWindow) hacia Blazor.
    /// MainLayout se suscribe a este evento para aplicar el cambio de tema.
    /// </summary>
    public static event Action? OnThemeToggleRequested;

    public void ToggleTheme() => IsDarkMode = !_isDarkMode;

    public static void RequestThemeToggle() => OnThemeToggleRequested?.Invoke();
}
