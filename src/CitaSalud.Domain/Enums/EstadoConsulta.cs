namespace CitaSalud.Domain.Enums;

/// <summary>Estados del ciclo de vida de una consulta médica.</summary>
public enum EstadoConsulta
{
    Pendiente = 1,
    EnCurso = 2,
    Completada = 3,
    Cancelada = 4
}

/// <summary>Clasificación de los documentos que se adjuntan a la ficha del paciente.</summary>
public enum TipoInforme
{
    Examen = 1,
    Receta = 2,
    Informe = 3
}
