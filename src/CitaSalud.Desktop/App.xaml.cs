using System;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Threading;

namespace CitaSalud.Desktop;

/// <summary>
/// Clase de aplicación WPF que define el punto de entrada.
/// Configura el manejo global de excepciones para evitar cierres inesperados
/// y dejar rastro en el archivo de log.
/// </summary>
public partial class App : Application
{
    protected override void OnStartup(StartupEventArgs e)
    {
        // Excepciones no controladas en el hilo de UI: registrar y NO cerrar la app.
        DispatcherUnhandledException += OnDispatcherUnhandledException;

        // Excepciones no controladas en cualquier hilo (no recuperable): registrar.
        AppDomain.CurrentDomain.UnhandledException += (_, args) =>
        {
            AppLog.Write("FATAL", "AppDomain.UnhandledException",
                args.ExceptionObject as Exception);
        };

        // Excepciones de tareas no observadas: registrar y marcar como observadas.
        TaskScheduler.UnobservedTaskException += (_, args) =>
        {
            AppLog.Write("ERROR", "TaskScheduler.UnobservedTaskException", args.Exception);
            args.SetObserved();
        };

        // Primera oportunidad: registra la excepción original incluso si luego
        // el proceso va a cerrarse, para poder diagnosticar la causa raíz.
        AppDomain.CurrentDomain.FirstChanceException += (_, args) =>
        {
            var ex = args.Exception;
            // Filtramos las excepciones esperadas/ruidosas para no saturar el log.
            if (ex is Microsoft.JSInterop.JSException) return;
            if (ex is OperationCanceledException) return;
            if (ex.GetType().Name.Contains("Navigation", StringComparison.OrdinalIgnoreCase)) return;
            AppLog.Write("DEBUG", "FirstChanceException", ex);
        };

        AppLog.Info("Aplicación iniciada.");
        base.OnStartup(e);
    }

    private void OnDispatcherUnhandledException(object sender, DispatcherUnhandledExceptionEventArgs e)
    {
        AppLog.Write("ERROR", "DispatcherUnhandledException", e.Exception);

        // Mostrar un aviso al usuario y mantener la app viva.
        try
        {
            MessageBox.Show(
                "Ocurrió un error inesperado, pero la aplicación seguirá funcionando.\n\n" +
                "Se guardó un registro en:\n" + AppLog.CarpetaLogs + "\n\n" +
                "Detalle: " + e.Exception.Message,
                "CitaSalud", MessageBoxButton.OK, MessageBoxImage.Warning);
        }
        catch { }

        e.Handled = true;
    }
}
