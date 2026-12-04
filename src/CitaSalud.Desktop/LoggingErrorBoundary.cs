using System;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Components.Web;

namespace CitaSalud.Desktop;

/// <summary>
/// ErrorBoundary que registra la excepción en el log y evita que una
/// excepción de un componente cierre toda la aplicación Blazor Hybrid.
/// </summary>
public class LoggingErrorBoundary : ErrorBoundary
{
    protected override Task OnErrorAsync(Exception exception)
    {
        AppLog.Write("ERROR", "Blazor ErrorBoundary", exception);
        return Task.CompletedTask;
    }
}
