using Microsoft.AspNetCore.Components;

namespace CitaSalud.Desktop.Pages;

/// <summary>
/// Utilidades para navegar a las vistas de impresión recordando la página de
/// origen (?volver=...), de modo que el botón «Volver» regrese a donde se
/// inició la impresión (consultas, ficha del paciente o historial).
/// </summary>
public static class RutaImpresion
{
    public const string DestinoPorDefecto = "/historial";

    /// <summary>Lee el destino de retorno de la URL actual.</summary>
    public static string DestinoVolver(NavigationManager navigation)
    {
        try
        {
            var uri = new Uri(navigation.Uri);
            var consulta = System.Web.HttpUtility.ParseQueryString(uri.Query);
            var volver = consulta["volver"];

            if (!string.IsNullOrWhiteSpace(volver) &&
                volver.StartsWith('/') &&
                !volver.StartsWith("//"))
            {
                return volver;
            }
        }
        catch
        {
            // URL inesperada: se usa el destino por defecto.
        }

        return DestinoPorDefecto;
    }

    /// <summary>Agrega (o reemplaza) el parámetro ?volver= a una ruta.</summary>
    public static string ConVolver(string ruta, string volver)
    {
        var destino = Uri.EscapeDataString(string.IsNullOrWhiteSpace(volver) ? DestinoPorDefecto : volver);
        return $"{ruta}{(ruta.Contains('?') ? "&" : "?")}volver={destino}";
    }
}
