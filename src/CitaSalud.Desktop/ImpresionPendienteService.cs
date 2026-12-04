namespace CitaSalud.Desktop;

/// <summary>
/// Recuerda la última consulta (y su receta) creada para que, al volver de la
/// vista de impresión, la página pueda ofrecer de nuevo los botones de
/// impresión hasta que el usuario los descarte.
/// </summary>
public class ImpresionPendienteService
{
    public int? ConsultaId { get; private set; }
    public int? RecetaId { get; private set; }
    public DateTime? Registrada { get; private set; }

    public void Registrar(int consultaId, int? recetaId)
    {
        ConsultaId = consultaId;
        RecetaId = recetaId;
        Registrada = DateTime.Now;
    }

    public void Limpiar()
    {
        ConsultaId = null;
        RecetaId = null;
        Registrada = null;
    }
}
