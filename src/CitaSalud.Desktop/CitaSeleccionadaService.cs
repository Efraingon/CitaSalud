namespace CitaSalud.Desktop;

using CitaSalud.Domain.Entities;

/// <summary>
/// Servicio compartido para pasar la cita seleccionada desde el diálogo
/// "Mis citas" al formulario de creación de consulta, evitando problemas
/// de propagación de EventCallback entre componentes anidados en WebView2.
/// </summary>
public class CitaSeleccionadaService
{
    private Consulta? _cita;
    public Consulta? Cita => _cita;
    public event Action? OnCitaCambiada;

    public void SeleccionarCita(Consulta cita)
    {
        _cita = cita;
        OnCitaCambiada?.Invoke();
    }

    public void Limpiar()
    {
        _cita = null;
        OnCitaCambiada?.Invoke();
    }
}
