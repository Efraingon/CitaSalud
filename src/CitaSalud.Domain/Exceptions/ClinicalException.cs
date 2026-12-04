namespace CitaSalud.Domain.Exceptions;

/// <summary>Error de negocio con un mensaje apto para mostrar al usuario.</summary>
public class ClinicalException : Exception
{
    public ClinicalException(string message) : base(message)
    {
    }

    public ClinicalException(string message, Exception innerException) : base(message, innerException)
    {
    }
}
