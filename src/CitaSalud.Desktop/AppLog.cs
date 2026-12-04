using System;
using System.IO;
using System.Text;

namespace CitaSalud.Desktop;

/// <summary>
/// Registro de errores de la aplicación en archivo, para diagnosticar fallos
/// en máquinas de clientes donde no hay depurador.
/// </summary>
public static class AppLog
{
    private static readonly object Candado = new();

    /// <summary>Carpeta de logs: %LOCALAPPDATA%\CitaSalud\logs (con respaldo junto al .exe).</summary>
    public static string CarpetaLogs
    {
        get
        {
            var baseDir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "CitaSalud", "logs");
            try
            {
                Directory.CreateDirectory(baseDir);
                return baseDir;
            }
            catch
            {
                var alternativa = Path.Combine(AppContext.BaseDirectory, "logs");
                Directory.CreateDirectory(alternativa);
                return alternativa;
            }
        }
    }

    public static void Write(string nivel, string contexto, Exception? ex)
    {
        try
        {
            var archivo = Path.Combine(CarpetaLogs, $"citasalud-{DateTime.Now:yyyyMMdd}.log");
            var sb = new StringBuilder();
            sb.AppendLine(new string('=', 80));
            sb.AppendLine($"[{DateTime.Now:yyyy-MM-dd HH:mm:ss}] {nivel} - {contexto}");
            if (ex is not null)
            {
                sb.AppendLine($"Tipo: {ex.GetType().FullName}");
                sb.AppendLine($"Mensaje: {ex.Message}");
                sb.AppendLine("StackTrace:");
                sb.AppendLine(ex.StackTrace);
                var inner = ex.InnerException;
                var nivelInner = 0;
                while (inner is not null && nivelInner < 5)
                {
                    nivelInner++;
                    sb.AppendLine($"-- Inner[{nivelInner}] {inner.GetType().FullName}: {inner.Message}");
                    sb.AppendLine(inner.StackTrace);
                    inner = inner.InnerException;
                }
            }
            sb.AppendLine();

            lock (Candado)
            {
                File.AppendAllText(archivo, sb.ToString(), Encoding.UTF8);
            }
        }
        catch
        {
            // Nunca dejar que el log rompa la app.
        }
    }

    public static void Info(string contexto) => Write("INFO", contexto, null);
}
