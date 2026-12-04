using CitaSalud.Domain.Entities;
using CitaSalud.Domain.Enums;
using CitaSalud.Domain.Exceptions;
using CitaSalud.Domain.Services;
using CitaSalud.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
using Microsoft.Extensions.DependencyInjection;
using System.Data;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace CitaSalud.Infrastructure.Services
{
    public class ClinicalService
    {
        private readonly ApplicationDbContext _context;
        private readonly ClinicalAccessContext _accessContext;

        /// <summary>
        /// Constructor compatible con smoke tests existentes. Usa un contexto
        /// interno sin restricciones para conservar el comportamiento global.
        /// </summary>
        public ClinicalService(ApplicationDbContext context)
            : this(context, ClinicalAccessContext.CrearSinRestricciones())
        {
        }

        /// <summary>
        /// Constructor usado por inyección de dependencias. El alcance clínico
        /// se aplica siempre en SQL mediante <see cref="ClinicalAccessContext"/>.
        /// </summary>
        [ActivatorUtilitiesConstructor]
        public ClinicalService(ApplicationDbContext context, ClinicalAccessContext accessContext)
        {
            _context = context;
            _accessContext = accessContext;
        }

        #region Consulta - Crear nueva

        /// <summary>
        /// Crea una nueva consulta médica con validación de negocio.
        /// </summary>
        public async Task<Consulta> CrearConsultaAsync(
            int pacienteId,
            int doctorId,
            DateTime fechaHora,
            string motivo,
            EstadoConsulta estado = EstadoConsulta.Pendiente,
            decimal? pesoKg = null,
            decimal? tallaCm = null,
            short? presionSistolica = null,
            short? presionDiastolica = null,
            short? frecuenciaCardiaca = null,
            decimal? temperaturaC = null,
            byte? saturacionOxigeno = null,
            byte? frecuenciaRespiratoria = null,
            string? diagnostico = null,
            string? tratamiento = null,
            string? codigoDiagnostico = null,
            RecetaMedica? receta = null)
        {
            // Un médico solo puede crear consultas para su doctor vinculado.
            _accessContext.EnsureAccesoDoctor(doctorId);

            // Validar que el paciente existe
            var paciente = await _context.Pacientes.FindAsync(pacienteId);
            if (paciente == null)
                throw new ClinicalException($"No se encontró el paciente con ID {pacienteId}");

            // Validar que el doctor existe y está activo
            var doctor = await _context.Doctores.FindAsync(doctorId);
            if (doctor == null)
                throw new ClinicalException($"No se encontró el doctor con ID {doctorId}");
            if (!doctor.Estado)
                throw new ClinicalException("El doctor está inactivo y no puede recibir consultas");

            // Verificar disponibilidad del doctor en ese momento (simplificado)
            var conflicto = await _context.Consultas
                .AnyAsync(c =>
                    c.DoctorId == doctorId &&
                    c.FechaHora <= fechaHora.AddMinutes(60) &&
                    c.FechaHora >= fechaHora.AddMinutes(-30) &&
                    c.Estado != EstadoConsulta.Cancelada)
                .ConfigureAwait(false);

            if (conflicto)
                throw new ClinicalException("El doctor ya tiene una consulta en ese horario");

            // Validaciones alineadas con los CHECK de la base de datos para
            // devolver mensajes claros en lugar del error genérico de SQL.
            if (fechaHora > DateTime.Now.AddDays(365))
                throw new ClinicalException("La fecha de la consulta no puede ser más de un año en el futuro.");
            if (motivo is not null && motivo.Trim().Length == 0)
                throw new ClinicalException("El motivo de la consulta no puede estar vacío.");
            if (pesoKg is <= 0 or > 300)
                throw new ClinicalException("El peso debe estar entre 0 y 300 kg.");
            if (tallaCm is <= 0 or > 250)
                throw new ClinicalException("La talla debe estar entre 0 y 250 cm.");
            if (presionSistolica is <= 0 or > 300)
                throw new ClinicalException("La presión sistólica debe estar entre 0 y 300 mmHg.");
            if (presionDiastolica is <= 0 or > 200)
                throw new ClinicalException("La presión diastólica debe estar entre 0 y 200 mmHg.");
            if (presionSistolica.HasValue && presionDiastolica.HasValue && presionSistolica <= presionDiastolica)
                throw new ClinicalException("La presión sistólica debe ser mayor que la diastólica.");
            if (frecuenciaCardiaca is <= 0 or > 220)
                throw new ClinicalException("La frecuencia cardíaca debe estar entre 0 y 220 lpm.");
            if (temperaturaC is < 30.0m or > 45.0m)
                throw new ClinicalException("La temperatura debe estar entre 30 y 45 °C.");
            if (saturacionOxigeno is < 70 or > 100)
                throw new ClinicalException("La saturación de oxígeno debe estar entre 70 y 100 %.");
            if (frecuenciaRespiratoria is <= 0 or > 60)
                throw new ClinicalException("La frecuencia respiratoria debe estar entre 0 y 60 rpm.");

            var consulta = new Consulta
            {
                PacienteId = pacienteId,
                DoctorId = doctorId,
                FechaHora = fechaHora,
                Motivo = motivo ?? "Consulta médica",
                Estado = estado,
                PesoKg = pesoKg,
                TallaCm = tallaCm,
                PresionSistolica = presionSistolica,
                PresionDiastolica = presionDiastolica,
                FrecuenciaCardiaca = frecuenciaCardiaca,
                TemperaturaC = temperaturaC,
                SaturacionOxigeno = saturacionOxigeno,
                FrecuenciaRespiratoria = frecuenciaRespiratoria,
                FechaCreacion = DateTime.UtcNow
            };

            await using var transaction = await _context.Database
                .BeginTransactionAsync()
                .ConfigureAwait(false);

            try
            {
                _context.Consultas.Add(consulta);
                await _context.SaveChangesAsync(true, default).ConfigureAwait(false);

                // Si el doctor ya registró el diagnóstico al crear la consulta, se
                // guarda de una vez; de lo contrario queda pendiente para completarlo
                // desde el historial clínico.
                var tieneDiagnostico = !string.IsNullOrWhiteSpace(diagnostico);
                await RegistrarHistoriaClinicaAsync(
                    consultaId: consulta.Id,
                    diagnostico: tieneDiagnostico ? diagnostico!.Trim() : "Diagnóstico pendiente de registrar",
                    tratamiento: tieneDiagnostico && !string.IsNullOrWhiteSpace(tratamiento)
                        ? tratamiento!.Trim()
                        : "Sin tratamiento registrado",
                    notasMedicas: null,
                    codigoDiagnostico: tieneDiagnostico ? codigoDiagnostico : null).ConfigureAwait(false);

                // La receta se guarda en la misma transacción: si falla, no queda
                // una consulta creada a medias.
                if (receta is not null)
                {
                    receta.ConsultaId = consulta.Id;
                    receta.FechaEmision = receta.FechaEmision == default ? fechaHora : receta.FechaEmision;
                    await GuardarRecetaMedicaAsync(receta).ConfigureAwait(false);
                }

                await transaction.CommitAsync().ConfigureAwait(false);
                return consulta;
            }
            catch
            {
                await transaction.RollbackAsync().ConfigureAwait(false);
                throw;
            }
        }

        #endregion

        #region HistoriaClínica - Registrar evolución

        /// <summary>
        /// Registra la historia clínica (evolución) de una consulta existente.
        /// </summary>
        public async Task<HistoriaClinica> RegistrarHistoriaClinicaAsync(
            int consultaId,
            string diagnostico,
            string tratamiento,
            string? notasMedicas = null,
            string? codigoDiagnostico = null)
        {
            if (string.IsNullOrWhiteSpace(diagnostico))
                throw new ClinicalException("El diagnóstico es obligatorio.");
            if (diagnostico.Trim().Length > 200)
                throw new ClinicalException("El diagnóstico no puede superar 200 caracteres.");
            if (!string.IsNullOrWhiteSpace(tratamiento) && tratamiento.Trim().Length > 500)
                throw new ClinicalException("El tratamiento no puede superar 500 caracteres.");

            // Debe coincidir con el CHECK de la base de datos:
            // CHK_Historias_CodigoDiagnostico_Formato (entre 3 y 10 caracteres).
            if (!string.IsNullOrWhiteSpace(codigoDiagnostico))
            {
                var codigoLimpio = codigoDiagnostico.Trim();
                if (codigoLimpio.Length < 3 || codigoLimpio.Length > 10)
                    throw new ClinicalException(
                        "El código CIE-10 debe tener entre 3 y 10 caracteres (ejemplo: I10, J06, Z00.0). " +
                        "Déjelo vacío si no lo conoce.");
            }

            // Verificar que la consulta existe dentro del alcance del usuario.
            var consultaQuery = _context.Consultas
                .AsNoTracking()
                .Where(c => c.Id == consultaId);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                consultaQuery = consultaQuery.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            var consulta = await consultaQuery
                .FirstOrDefaultAsync()
                .ConfigureAwait(false);

            if (consulta == null)
                throw new ClinicalException($"No se encontró la consulta con ID {consultaId}");

            // Buscar directamente por ConsultaId evita crear una segunda historia
            // cuando la navegación no fue cargada o el contexto ya tiene datos rastreados.
            var historia = await _context.HistoriasClinicas
                .FirstOrDefaultAsync(h => h.ConsultaId == consultaId)
                .ConfigureAwait(false);

            // La BD aplica CHECK (Fecha <= GETDATE()). Se usa la hora del
            // servidor SQL para eliminar cualquier desfase entre el reloj de
            // la PC y el de la base de datos.
            var fechaHistoria = await ObtenerFechaBaseDatosAsync().ConfigureAwait(false);

            if (historia == null)
            {
                historia = new HistoriaClinica
                {
                    ConsultaId = consultaId,
                    PacienteId = consulta.PacienteId,
                    Fecha = fechaHistoria,
                    Diagnostico = diagnostico.Trim(),
                    Tratamiento = string.IsNullOrWhiteSpace(tratamiento) ? null : tratamiento.Trim(),
                    NotasMedicas = string.IsNullOrWhiteSpace(notasMedicas) ? null : notasMedicas.Trim(),
                    CodigoDiagnostico = string.IsNullOrWhiteSpace(codigoDiagnostico) ? null : codigoDiagnostico.Trim()
                };

                _context.HistoriasClinicas.Add(historia);
            }
            else
            {
                historia.Fecha = fechaHistoria;
                historia.Diagnostico = diagnostico.Trim();
                historia.Tratamiento = string.IsNullOrWhiteSpace(tratamiento) ? null : tratamiento.Trim();
                historia.NotasMedicas = string.IsNullOrWhiteSpace(notasMedicas) ? null : notasMedicas.Trim();
                historia.CodigoDiagnostico = string.IsNullOrWhiteSpace(codigoDiagnostico) ? null : codigoDiagnostico.Trim();
            }

            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return historia;
        }

        #endregion

        #region InformesDigitales - Adjuntar y listar

        /// <summary>
        /// Adjunta un informe digital a un paciente.
        /// </summary>
        public async Task<InformeDigital> AdjuntarInformeDigitalAsync(
            int pacienteId,
            string nombreArchivo,
            byte[] contenido,
            string contentType,
            TipoInforme tipo,
            int? consultaId = null,
            string? subidoPor = null)
        {
            var doctorRestringido = ObtenerDoctorIdRestringido();

            // Validar que el paciente existe
            var paciente = await _context.Pacientes.FindAsync(pacienteId);
            if (paciente == null)
                throw new ClinicalException($"No se encontró el paciente con ID {pacienteId}");

            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                var tieneConsultaPropia = await _context.Consultas
                    .AnyAsync(c => c.PacienteId == pacienteId && c.DoctorId == doctorRestringido.Value)
                    .ConfigureAwait(false);

                if (!tieneConsultaPropia)
                    throw new UnauthorizedAccessException("El usuario médico no tiene consultas para este paciente.");

                // Un informe clínico siempre debe quedar asociado a una consulta
                // del doctor. Si la UI no envía una consulta explícita, se usa la
                // atención propia más reciente; así el informe no queda como
                // un documento global invisible para su propietario.
                if (!consultaId.HasValue)
                {
                    consultaId = await _context.Consultas
                        .Where(c => c.PacienteId == pacienteId && c.DoctorId == doctorRestringido.Value)
                        .OrderByDescending(c => c.FechaHora)
                        .Select(c => (int?)c.Id)
                        .FirstOrDefaultAsync(default)
                        .ConfigureAwait(false);

                    if (!consultaId.HasValue)
                        throw new UnauthorizedAccessException("No se encontró una consulta propia para asociar el informe.");
                }
            }

            if (consultaId.HasValue)
            {
                var consultaQuery = _context.Consultas
                    .Where(c => c.Id == consultaId.Value && c.PacienteId == pacienteId);

                if (doctorRestringido.HasValue)
                {
                    if (doctorRestringido.Value <= 0)
                        throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                    consultaQuery = consultaQuery.Where(c => c.DoctorId == doctorRestringido.Value);
                }

                var consultaAccesible = await consultaQuery
                    .AnyAsync()
                    .ConfigureAwait(false);

                if (!consultaAccesible)
                    throw new UnauthorizedAccessException("La consulta indicada no pertenece al alcance del usuario.");
            }

            // Validar tamaño (máximo 50MB)
            if (contenido.Length > 50 * 1024 * 1024)
                throw new ClinicalException("El archivo excede el límite de 50MB");

            var informe = new InformeDigital
            {
                PacienteId = pacienteId,
                NombreArchivo = nombreArchivo,
                ContentType = contentType,
                Contenido = contenido,
                TamanoBytes = contenido.Length,
                Tipo = tipo,
                ConsultaId = consultaId,
                SubidoPor = subidoPor,
                FechaSubida = DateTime.UtcNow,
                HashSha256 = SHA256Hash(contenido)
            };

            _context.InformesDigitales.Add(informe);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);

            return informe;
        }

        /// <summary>
        /// Lista todos los informes digitales de un paciente, ordenados por fecha de subida (más recientes primero).
        /// </summary>
        public async Task<List<InformeDigital>> ListarInformesDigitalesAsync(
            int pacienteId,
            bool incluirConsulta = false)
        {
            var query = _context.InformesDigitales
                .Where(i => i.PacienteId == pacienteId);

            if (!incluirConsulta)
            {
                query = query.Where(i => i.ConsultaId == null);
            }

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(i => i.Consulta != null && i.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query.OrderByDescending(i => i.FechaSubida)
                .ToListAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Obtiene un informe digital por su ID.
        /// </summary>
        public async Task<InformeDigital?> ObtenerInformeDigitalAsync(int id)
        {
            var query = _context.InformesDigitales
                .Where(i => i.Id == id);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(i => i.Consulta != null && i.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query.FirstOrDefaultAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Elimina un informe digital (borrado lógico + físico opcional).
        /// </summary>
        public async Task<bool> EliminarInformeDigitalAsync(int id)
        {
            var query = _context.InformesDigitales
                .Where(i => i.Id == id);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(i => i.Consulta != null && i.Consulta.DoctorId == doctorRestringido.Value);
            }

            var informe = await query.FirstOrDefaultAsync(default).ConfigureAwait(false);
            if (informe == null)
                return false;

            _context.InformesDigitales.Remove(informe);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return true;
        }

        #endregion

        #region Paciente - Consultas y Evoluciones

        /// <summary>
        /// Obtiene un paciente por su ID.
        /// </summary>
        public async Task<Paciente?> ObtenerPacienteAsync(int pacienteId)
        {
            return await _context.Pacientes
                .Include(p => p.AseguradoraNav)
                .FirstOrDefaultAsync(p => p.Id == pacienteId, default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Lista todas las consultas de un paciente, ordenadas por fecha (más recientes primero).
        /// </summary>
        public async Task<List<Consulta>> ListarConsultasPorPacienteAsync(int pacienteId)
        {
            var query = _context.Consultas
                .Where(c => c.PacienteId == pacienteId);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query
                .OrderByDescending(c => c.FechaHora)
                .Include(c => c.Doctor)
                .ThenInclude(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Include(c => c.HistoriaClinica)
                .Include(c => c.Recetas)
                .ThenInclude(r => r.Medicamentos)
                .ToListAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Indica si el paciente tiene al menos una consulta visible para el
        /// doctor de la sesión actual. Un administrador puede ver cualquier
        /// paciente; un médico solo puede vincular documentos a un paciente
        /// que tenga consultas propias.
        /// </summary>
        public async Task<bool> PuedeAccederPacienteAsync(int pacienteId)
        {
            var query = _context.Consultas
                .Where(c => c.PacienteId == pacienteId);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query.AnyAsync().ConfigureAwait(false);
        }

        #endregion

        #region Listas - Pacientes, Doctores, Consultas e Historias Clínicas

        /// <summary>
        /// Lista todos los pacientes registrados.
        /// </summary>
        public async Task<List<Paciente>> ListarPacientesAsync()
        {
            return await _context.Pacientes
                .Include(p => p.AseguradoraNav)
                .OrderBy(p => p.Nombre)
                .ToListAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Lista todos los médicos (doctores) registrados.
        /// </summary>
        public async Task<List<Doctor>> ListarDoctoresAsync()
        {
            // Catálogo global intencional. Debe seguir disponible durante la
            // configuración inicial, antes de que exista una sesión autenticada.
            return await _context.Doctores
                .Include(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .OrderBy(d => d.Nombre)
                .ToListAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Lista todas las consultas, más recientes primero, con paciente y doctor incluidos.
        /// </summary>
        public async Task<List<Consulta>> ListarConsultasAsync()
        {
            IQueryable<Consulta> query = _context.Consultas;

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(c => c.Paciente)
                .ThenInclude(p => p.AseguradoraNav)
                .Include(c => c.Doctor)
                .ThenInclude(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Include(c => c.HistoriaClinica)
                .Include(c => c.Recetas)
                .ThenInclude(r => r.Medicamentos)
                .OrderByDescending(c => c.FechaHora)
                .ToListAsync(default).ConfigureAwait(false);
        }

        #region Filtros por fechas y reportes

        /// <summary>
        /// Lista las consultas/citas dentro de un rango de fechas (inclusive),
        /// con los datos del paciente, doctor, diagnóstico y recetas.
        /// </summary>
        public async Task<List<Consulta>> ListarConsultasEntreFechasAsync(DateTime desde, DateTime hasta)
        {
            var inicio = desde.Date;
            var fin = hasta.Date.AddDays(1);

            IQueryable<Consulta> query = _context.Consultas
                .Where(c => c.FechaHora >= inicio && c.FechaHora < fin);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(c => c.Paciente)
                .ThenInclude(p => p.AseguradoraNav)
                .Include(c => c.Doctor)
                .ThenInclude(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Include(c => c.HistoriaClinica)
                .Include(c => c.Recetas)
                .OrderBy(c => c.FechaHora)
                .ToListAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Lista las historias clínicas (diagnósticos) registradas dentro de un rango de fechas.
        /// </summary>
        public async Task<List<HistoriaClinica>> ListarHistoriasEntreFechasAsync(DateTime desde, DateTime hasta)
        {
            var inicio = desde.Date;
            var fin = hasta.Date.AddDays(1);

            var query = _context.HistoriasClinicas
                .AsNoTracking()
                .Include(h => h.Consulta)
                .ThenInclude(c => c.Paciente)
                .Include(h => h.Consulta)
                .ThenInclude(c => c.Doctor)
                .ThenInclude(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Where(h => h.Fecha >= inicio && h.Fecha < fin)
                .OrderByDescending(h => h.Fecha);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                return await query
                    .Where(h => h.Consulta.DoctorId == doctorRestringido.Value)
                    .ToListAsync(default).ConfigureAwait(false);
            }

            return await query.ToListAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Reporte de atenciones por cliente (paciente) en un rango de fechas.
        /// </summary>
        public async Task<List<FilaReportePacientes>> ReportePacientesAsync(DateTime desde, DateTime hasta)
        {
            var consultas = await ListarConsultasEntreFechasAsync(desde, hasta).ConfigureAwait(false);

            return consultas
                .GroupBy(c => c.PacienteId)
                .Select(g =>
                {
                    var paciente = g.First().Paciente;
                    return new FilaReportePacientes(
                        g.Key,
                        paciente?.Nombre ?? $"Paciente {g.Key}",
                        paciente?.Documento ?? "",
                        paciente?.Telefono ?? "",
                        g.Count(),
                        g.Sum(c => c.Recetas.Count),
                        g.Max(c => (DateTime?)c.FechaHora));
                })
                .OrderByDescending(f => f.Consultas)
                .ThenBy(f => f.Nombre)
                .ToList();
        }

        /// <summary>
        /// Reporte de productividad por doctor en un rango de fechas.
        /// </summary>
        public async Task<List<FilaReporteDoctores>> ReporteDoctoresAsync(DateTime desde, DateTime hasta)
        {
            var consultas = await ListarConsultasEntreFechasAsync(desde, hasta).ConfigureAwait(false);

            return consultas
                .GroupBy(c => c.DoctorId)
                .Select(g =>
                {
                    var doctor = g.First().Doctor;
                    return new FilaReporteDoctores(
                        g.Key,
                        doctor?.Nombre ?? $"Doctor {g.Key}",
                        doctor?.GetEspecialidadesResumen() ?? "General",
                        g.Count(),
                        g.Count(c => c.Estado == EstadoConsulta.Completada),
                        g.Count(c => c.Estado == EstadoConsulta.Cancelada),
                        g.Select(c => c.PacienteId).Distinct().Count(),
                        g.Sum(c => c.Recetas.Count));
                })
                .OrderByDescending(f => f.Consultas)
                .ThenBy(f => f.Nombre)
                .ToList();
        }

        #endregion

        /// <summary>
        /// Busca pacientes por nombre, documento (RIF/cédula), correo o teléfono directamente en la base de datos.
        /// </summary>
        public async Task<List<Paciente>> BuscarPacientesAsync(string termino, int limite = 20)
        {
            if (string.IsNullOrWhiteSpace(termino))
            {
                return await _context.Pacientes
                    .Include(p => p.AseguradoraNav)
                    .OrderBy(p => p.Nombre)
                    .Take(limite)
                    .ToListAsync(default)
                    .ConfigureAwait(false);
            }

            var t = termino.Trim().ToLower();
            return await _context.Pacientes
                .Include(p => p.AseguradoraNav)
                .Where(p => p.Nombre.ToLower().Contains(t)
                         || p.Documento.ToLower().Contains(t)
                         || (p.Correo != null && p.Correo.ToLower().Contains(t))
                         || (p.Telefono != null && p.Telefono.Contains(t)))
                .OrderBy(p => p.Nombre)
                .Take(limite)
                .ToListAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Busca doctores activos por nombre, especialidad o licencia médica directamente en la base de datos.
        /// </summary>
        public async Task<List<Doctor>> BuscarDoctoresAsync(string termino, int limite = 20)
        {
            if (string.IsNullOrWhiteSpace(termino))
            {
                return await _context.Doctores
                    .Include(d => d.DoctorEspecialidades)
                    .ThenInclude(de => de.Especialidad)
                    .Where(d => d.Estado)
                    .OrderBy(d => d.Nombre)
                    .Take(limite)
                    .ToListAsync(default)
                    .ConfigureAwait(false);
            }

            var t = termino.Trim().ToLower();
            return await _context.Doctores
                .Include(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Where(d => d.Estado && (
                    d.Nombre.ToLower().Contains(t)
                    || d.LicenciaMedica.ToLower().Contains(t)
                    || d.DoctorEspecialidades.Any(de => de.Especialidad.Nombre.ToLower().Contains(t))))
                .OrderBy(d => d.Nombre)
                .Take(limite)
                .ToListAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Busca consultas por motivo, nombre de paciente, documento o nombre de doctor en la base de datos.
        /// </summary>
        public async Task<List<Consulta>> BuscarConsultasAsync(string termino, int limite = 50)
        {
            if (string.IsNullOrWhiteSpace(termino))
            {
                return await ListarConsultasAsync();
            }

            var t = termino.Trim().ToLower();
            IQueryable<Consulta> query = _context.Consultas;

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(c => c.Paciente)
                .ThenInclude(p => p.AseguradoraNav)
                .Include(c => c.Doctor)
                .ThenInclude(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Include(c => c.HistoriaClinica)
                .Include(c => c.Recetas)
                .ThenInclude(r => r.Medicamentos)
                .Where(c => (c.Motivo != null && c.Motivo.ToLower().Contains(t))
                         || (c.Paciente != null && (c.Paciente.Nombre.ToLower().Contains(t) || c.Paciente.Documento.ToLower().Contains(t)))
                         || (c.Doctor != null && c.Doctor.Nombre.ToLower().Contains(t)))
                .OrderByDescending(c => c.FechaHora)
                .Take(limite)
                .ToListAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Obtiene una consulta por su ID con paciente y doctor incluidos.
        /// </summary>
        public async Task<Consulta?> ObtenerConsultaAsync(int consultaId)
        {
            var query = _context.Consultas
                .AsNoTracking()
                .Where(c => c.Id == consultaId);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(c => c.Paciente)
                .ThenInclude(p => p.AseguradoraNav)
                .Include(c => c.Doctor)
                .ThenInclude(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Include(c => c.HistoriaClinica)
                .Include(c => c.Recetas)
                .ThenInclude(r => r.Medicamentos)
                .FirstOrDefaultAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Obtiene todos los datos necesarios para generar e imprimir una consulta.
        /// </summary>
        public async Task<Consulta?> ObtenerConsultaParaImpresionAsync(int consultaId)
        {
            var query = _context.Consultas
                .AsNoTracking()
                .Where(c => c.Id == consultaId);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(c => c.Paciente)
                .ThenInclude(p => p.AseguradoraNav)
                .Include(c => c.Doctor)
                .ThenInclude(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Include(c => c.HistoriaClinica)
                .Include(c => c.Recetas)
                .ThenInclude(r => r.Medicamentos)
                .FirstOrDefaultAsync(default)
                .ConfigureAwait(false);
        }

        #region Recetas médicas

        /// <summary>
        /// Lista las recetas emitidas para una consulta.
        /// </summary>
        public async Task<List<RecetaMedica>> ListarRecetasPorConsultaAsync(int consultaId)
        {
            var query = _context.RecetasMedicas
                .AsNoTracking()
                .Where(r => r.ConsultaId == consultaId);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(r => r.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(r => r.Medicamentos)
                .OrderByDescending(r => r.FechaEmision)
                .ToListAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Lista las recetas de varias consultas en una sola consulta a la base de datos.
        /// </summary>
        public async Task<List<RecetaMedica>> ListarRecetasPorConsultasAsync(IEnumerable<int> consultaIds)
        {
            var doctorRestringido = ObtenerDoctorIdRestringido();
            var ids = consultaIds.Distinct().ToList();
            if (ids.Count == 0)
                return new List<RecetaMedica>();

            var query = _context.RecetasMedicas
                .AsNoTracking()
                .Where(r => ids.Contains(r.ConsultaId));

            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(r => r.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(r => r.Medicamentos)
                .OrderByDescending(r => r.FechaEmision)
                .ToListAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Obtiene una receta y sus medicamentos para editarla o imprimirla.
        /// </summary>
        public async Task<RecetaMedica?> ObtenerRecetaMedicaAsync(int recetaId)
        {
            var query = _context.RecetasMedicas
                .AsNoTracking()
                .Where(r => r.Id == recetaId);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(r => r.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(r => r.Medicamentos)
                .FirstOrDefaultAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Obtiene una receta con todos los datos clinicalos necesarios para imprimirla.
        /// </summary>
        public async Task<RecetaMedica?> ObtenerRecetaParaImpresionAsync(int recetaId)
        {
            var query = _context.RecetasMedicas
                .AsNoTracking()
                .Where(r => r.Id == recetaId);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(r => r.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(r => r.Medicamentos)
                .Include(r => r.Consulta)
                .ThenInclude(c => c.Paciente)
                .ThenInclude(p => p.AseguradoraNav)
                .Include(r => r.Consulta)
                .ThenInclude(c => c.Doctor)
                .ThenInclude(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .Include(r => r.Consulta)
                .ThenInclude(c => c.HistoriaClinica)
                .FirstOrDefaultAsync(default)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Crea o actualiza una receta médica y sus medicamentos.
        /// </summary>
        public async Task<RecetaMedica> GuardarRecetaMedicaAsync(RecetaMedica receta)
        {
            if (receta.ConsultaId <= 0)
                throw new ClinicalException("La receta debe estar asociada a una consulta.");

            var doctorRestringido = ObtenerDoctorIdRestringido();
            var consultaQuery = _context.Consultas
                .Where(c => c.Id == receta.ConsultaId);

            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                consultaQuery = consultaQuery.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            var consultaExiste = await consultaQuery
                .AnyAsync()
                .ConfigureAwait(false);
            if (!consultaExiste)
                throw new ClinicalException("No se encontró la consulta asociada a la receta.");

            var medicamentos = receta.Medicamentos
                .OrderBy(m => m.Orden)
                .ToList();

            if (medicamentos.Count == 0)
                throw new ClinicalException("Debe agregar al menos un medicamento a la receta.");
            if (!string.IsNullOrWhiteSpace(receta.Indicaciones) && receta.Indicaciones.Trim().Length > 1000)
                throw new ClinicalException("Las indicaciones generales no pueden superar 1000 caracteres.");

            foreach (var medicamento in medicamentos)
            {
                if (string.IsNullOrWhiteSpace(medicamento.Nombre))
                    throw new ClinicalException("El nombre del medicamento es obligatorio.");
                if (medicamento.Nombre.Trim().Length > 150)
                    throw new ClinicalException("El nombre del medicamento no puede superar 150 caracteres.");
                if (string.IsNullOrWhiteSpace(medicamento.Dosis))
                    throw new ClinicalException($"Indique la dosis de {medicamento.Nombre}.");
                if (medicamento.Dosis.Trim().Length > 100)
                    throw new ClinicalException($"La dosis de {medicamento.Nombre} no puede superar 100 caracteres.");
                if (string.IsNullOrWhiteSpace(medicamento.Frecuencia))
                    throw new ClinicalException($"Indique la frecuencia de {medicamento.Nombre}.");
                if (medicamento.Frecuencia.Trim().Length > 100)
                    throw new ClinicalException($"La frecuencia de {medicamento.Nombre} no puede superar 100 caracteres.");
                if (!string.IsNullOrWhiteSpace(medicamento.ViaAdministracion) && medicamento.ViaAdministracion.Trim().Length > 50)
                    throw new ClinicalException($"La vía de {medicamento.Nombre} no puede superar 50 caracteres.");
                if (!string.IsNullOrWhiteSpace(medicamento.Duracion) && medicamento.Duracion.Trim().Length > 100)
                    throw new ClinicalException($"La duración de {medicamento.Nombre} no puede superar 100 caracteres.");
                if (medicamento.Cantidad is < 0)
                    throw new ClinicalException($"La cantidad de {medicamento.Nombre} no puede ser negativa.");
            }

            if (receta.Id == 0)
            {
                receta.FechaEmision = receta.FechaEmision == default ? DateTime.Now : receta.FechaEmision;
                receta.Indicaciones = string.IsNullOrWhiteSpace(receta.Indicaciones)
                    ? null
                    : receta.Indicaciones.Trim();

                foreach (var medicamento in medicamentos)
                {
                    medicamento.Id = 0;
                    medicamento.RecetaMedicaId = 0;
                }

                _context.RecetasMedicas.Add(receta);
                await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
                return receta;
            }

            var recetaQuery = _context.RecetasMedicas
                .Where(r => r.Id == receta.Id);

            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                recetaQuery = recetaQuery.Where(r => r.Consulta.DoctorId == doctorRestringido.Value);
            }

            var existente = await recetaQuery
                .Include(r => r.Medicamentos)
                .FirstOrDefaultAsync(default)
                .ConfigureAwait(false);

            if (existente == null)
                throw new ClinicalException("No se encontró la receta que intenta actualizar.");

            if (existente.ConsultaId != receta.ConsultaId)
                throw new ClinicalException("No se puede mover una receta a otra consulta.");

            existente.FechaEmision = receta.FechaEmision == default ? DateTime.Now : receta.FechaEmision;
            existente.Indicaciones = string.IsNullOrWhiteSpace(receta.Indicaciones)
                ? null
                : receta.Indicaciones.Trim();

            _context.MedicamentosRecetados.RemoveRange(existente.Medicamentos);
            foreach (var medicamento in medicamentos)
            {
                existente.Medicamentos.Add(new MedicamentoRecetado
                {
                    Nombre = medicamento.Nombre.Trim(),
                    Dosis = medicamento.Dosis.Trim(),
                    ViaAdministracion = string.IsNullOrWhiteSpace(medicamento.ViaAdministracion)
                        ? null
                        : medicamento.ViaAdministracion.Trim(),
                    Frecuencia = medicamento.Frecuencia.Trim(),
                    Duracion = string.IsNullOrWhiteSpace(medicamento.Duracion)
                        ? null
                        : medicamento.Duracion.Trim(),
                    Cantidad = medicamento.Cantidad,
                    Orden = medicamento.Orden
                });
            }

            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return existente;
        }

        #endregion

        /// <summary>
        /// Actualiza una consulta existente.
        /// </summary>
        public async Task<bool> ActualizarConsultaAsync(Consulta consulta)
        {
            var doctorRestringido = ObtenerDoctorIdRestringido();
            var consultaQuery = _context.Consultas
                .Where(c => c.Id == consulta.Id);

            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                consultaQuery = consultaQuery.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            var existente = await consultaQuery
                .FirstOrDefaultAsync(default)
                .ConfigureAwait(false);
            if (existente == null)
                return false;

            // Un médico tampoco puede reasignar una consulta a otro doctor.
            _accessContext.EnsureAccesoDoctor(consulta.DoctorId);

            existente.PacienteId = consulta.PacienteId;
            existente.DoctorId = consulta.DoctorId;
            existente.FechaHora = consulta.FechaHora;
            existente.Motivo = consulta.Motivo;
            existente.Estado = consulta.Estado;
            existente.PesoKg = consulta.PesoKg;
            existente.TallaCm = consulta.TallaCm;
            existente.PresionSistolica = consulta.PresionSistolica;
            existente.PresionDiastolica = consulta.PresionDiastolica;
            existente.FrecuenciaCardiaca = consulta.FrecuenciaCardiaca;
            existente.TemperaturaC = consulta.TemperaturaC;
            existente.SaturacionOxigeno = consulta.SaturacionOxigeno;
            existente.FrecuenciaRespiratoria = consulta.FrecuenciaRespiratoria;

            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return true;
        }

        /// <summary>
        /// Elimina una consulta existente.
        /// </summary>
        public async Task<bool> EliminarConsultaAsync(int consultaId)
        {
            var doctorRestringido = ObtenerDoctorIdRestringido();
            var consultaQuery = _context.Consultas
                .Where(c => c.Id == consultaId);

            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                consultaQuery = consultaQuery.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            var consulta = await consultaQuery
                .FirstOrDefaultAsync(default)
                .ConfigureAwait(false);
            if (consulta == null)
                return false;

            _context.Consultas.Remove(consulta);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return true;
        }

        /// <summary>
        /// Lista todas las historias clínicas, más recientes primero, con paciente y consulta incluidos.
        /// </summary>
        public async Task<List<HistoriaClinica>> ListarHistoriasClinicaAsync()
        {
            IQueryable<HistoriaClinica> query = _context.HistoriasClinicas;

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(h => h.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query
                .Include(h => h.Paciente)
                .Include(h => h.Consulta)
                .OrderByDescending(h => h.Fecha)
                .ToListAsync(default).ConfigureAwait(false);
        }

        #endregion

        #region Métricas - Dashboard

        /// <summary>
        /// Cuenta el total de pacientes registrados.
        /// </summary>
        public async Task<int> ContarPacientesAsync()
        {
            return await _context.Pacientes.CountAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Cuenta el total de doctores activos.
        /// </summary>
        public async Task<int> ContarDoctoresActivosAsync()
        {
            return await _context.Doctores.CountAsync(d => d.Estado, default).ConfigureAwait(false);
        }

        /// <summary>
        /// Cuenta el total de consultas programadas para hoy.
        /// </summary>
        public async Task<int> ContarCitasHoyAsync()
        {
            var hoy = DateTime.Today;
            var query = _context.Consultas
                .Where(c => c.FechaHora.Date == hoy);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query.CountAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Cuenta el total de historias clínicas registradas.
        /// </summary>
        public async Task<int> ContarHistoriasClinicasAsync()
        {
            IQueryable<HistoriaClinica> query = _context.HistoriasClinicas;

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(h => h.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query.CountAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Cuenta el total de informes digitales registrados.
        /// </summary>
        public async Task<int> ContarInformesDigitalesAsync()
        {
            IQueryable<InformeDigital> query = _context.InformesDigitales;

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(i => i.Consulta != null && i.Consulta.DoctorId == doctorRestringido.Value);
            }

            return await query.CountAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Cuenta el total de citas pendientes o en curso (no completadas ni canceladas).
        /// </summary>
        public async Task<int> ContarCitasPendientesAsync()
        {
            var query = _context.Consultas
                .Where(c => c.Estado == EstadoConsulta.Pendiente || c.Estado == EstadoConsulta.EnCurso);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query.CountAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Cuenta el total de consultas completadas.
        /// </summary>
        public async Task<int> ContarConsultasCompletadasAsync()
        {
            var query = _context.Consultas
                .Where(c => c.Estado == EstadoConsulta.Completada);

            var doctorRestringido = ObtenerDoctorIdRestringido();
            if (doctorRestringido.HasValue)
            {
                if (doctorRestringido.Value <= 0)
                    throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

                query = query.Where(c => c.DoctorId == doctorRestringido.Value);
            }

            return await query.CountAsync(default).ConfigureAwait(false);
        }

        #endregion

        #region Aseguradora - CRUD

        /// <summary>
        /// Lista todas las aseguradoras activas.
        /// </summary>
        public async Task<List<Aseguradora>> ListarAseguradorasAsync()
        {
            return await _context.Aseguradoras
                .Where(a => a.Activo)
                .OrderBy(a => a.Nombre)
                .ToListAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Obtiene una aseguradora por su ID.
        /// </summary>
        public async Task<Aseguradora?> ObtenerAseguradoraAsync(int aseguradoraId)
        {
            return await _context.Aseguradoras.FindAsync(aseguradoraId).ConfigureAwait(false);
        }

        /// <summary>
        /// Crea una nueva aseguradora.
        /// </summary>
        public async Task<Aseguradora> CrearAseguradoraAsync(Aseguradora aseguradora)
        {
            aseguradora.FechaRegistro = DateTime.UtcNow;
            _context.Aseguradoras.Add(aseguradora);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return aseguradora;
        }

        /// <summary>
        /// Actualiza una aseguradora existente.
        /// </summary>
        public async Task<bool> ActualizarAseguradoraAsync(Aseguradora aseguradora)
        {
            var existente = await _context.Aseguradoras.FindAsync(aseguradora.Id);
            if (existente == null)
                return false;

            existente.Nombre = aseguradora.Nombre;
            existente.Activo = aseguradora.Activo;
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return true;
        }

        /// <summary>
        /// Elimina una aseguradora existente.
        /// </summary>
        public async Task<bool> EliminarAseguradoraAsync(int aseguradoraId)
        {
            var aseguradora = await _context.Aseguradoras.FindAsync(aseguradoraId).ConfigureAwait(false);
            if (aseguradora == null)
                return false;

            _context.Aseguradoras.Remove(aseguradora);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return true;
        }

        /// <summary>
        /// Siembra catálogos mínimos cuando las tablas están vacías, de modo que los
        /// combos de Aseguradora y Especialidad nunca se muestren sin opciones.
        /// Es idempotente: no duplica datos si ya existen.
        /// </summary>
        /// <returns>Cantidad de registros insertados.</returns>
        public async Task<int> SembrarCatalogosPorDefectoAsync()
        {
            var insertados = 0;

            if (!await _context.Aseguradoras.AnyAsync().ConfigureAwait(false))
            {
                var aseguradoras = new List<Aseguradora>
                {
                    new() { Nombre = "Seguros Venezuela",        Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Mercantil Seguros",        Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Provincial Seguros",       Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Banco de Venezuela Seguros", Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Corporación de Seguros",   Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "HDI Seguros",              Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Mapfre Venezuela",         Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Zurich Venezuela",         Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "AXA Seguros",              Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Quala Seguros",            Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Royal & Sun Alliance",     Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Chubb Seguros",            Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Liberty Seguros",          Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Prevencionista",           Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Seguros La Previsora",     Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "Asisa Venezuela",          Activo = true, FechaRegistro = DateTime.UtcNow },
                    new() { Nombre = "FonSeguros",               Activo = true, FechaRegistro = DateTime.UtcNow }
                };

                _context.Aseguradoras.AddRange(aseguradoras);
                insertados += aseguradoras.Count;
            }

            if (!await _context.Especialidades.AnyAsync().ConfigureAwait(false))
            {
                var especialidades = new List<Especialidad>
                {
                    new() { Nombre = "Medicina General",     Activo = true },
                    new() { Nombre = "Pediatría",            Activo = true },
                    new() { Nombre = "Cardiología",          Activo = true },
                    new() { Nombre = "Dermatología",         Activo = true },
                    new() { Nombre = "Ginecología",          Activo = true },
                    new() { Nombre = "Obstetricia",          Activo = true },
                    new() { Nombre = "Traumatología",        Activo = true },
                    new() { Nombre = "Oftalmología",         Activo = true },
                    new() { Nombre = "Otorrinolaringología", Activo = true },
                    new() { Nombre = "Neurología",           Activo = true },
                    new() { Nombre = "Psiquiatría",          Activo = true },
                    new() { Nombre = "Endocrinología",       Activo = true },
                    new() { Nombre = "Gastroenterología",    Activo = true },
                    new() { Nombre = "Neumología",           Activo = true },
                    new() { Nombre = "Nefrología",           Activo = true },
                    new() { Nombre = "Urología",             Activo = true },
                    new() { Nombre = "Oncología",            Activo = true },
                    new() { Nombre = "Reumatología",         Activo = true },
                    new() { Nombre = "Odontología",          Activo = true },
                    new() { Nombre = "Psicología",           Activo = true },
                    new() { Nombre = "Nutrición",            Activo = true },
                    new() { Nombre = "Fisioterapia",         Activo = true },
                    new() { Nombre = "Anestesiología",       Activo = true },
                    new() { Nombre = "Cirugía General",      Activo = true },
                    new() { Nombre = "Medicina Interna",     Activo = true }
                };

                _context.Especialidades.AddRange(especialidades);
                insertados += especialidades.Count;
            }

            if (insertados > 0)
                await _context.SaveChangesAsync(true, default).ConfigureAwait(false);

            return insertados;
        }

        #endregion

        #region Paciente - CRUD

        /// <summary>
        /// Crea un nuevo paciente.
        /// </summary>
        public async Task<Paciente> CrearPacienteAsync(Paciente paciente)
        {
            paciente.FechaRegistro = DateTime.UtcNow;
            _context.Pacientes.Add(paciente);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return paciente;
        }

        /// <summary>
        /// Actualiza un paciente existente.
        /// </summary>
        public async Task ActualizarPacienteAsync(Paciente paciente)
        {
            var existente = await _context.Pacientes.FindAsync(paciente.Id);
            if (existente == null)
                throw new ClinicalException($"No se encontró el paciente con ID {paciente.Id}");

            existente.Nombre = paciente.Nombre;
            existente.Documento = paciente.Documento;
            existente.FechaNacimiento = paciente.FechaNacimiento;
            existente.Sexo = paciente.Sexo;
            existente.Telefono = paciente.Telefono;
            existente.Correo = paciente.Correo;
            existente.Direccion = paciente.Direccion;
            existente.TipoSangre = paciente.TipoSangre;
            existente.Alergias = paciente.Alergias;
            existente.ContactoEmergenciaNombre = paciente.ContactoEmergenciaNombre;
            existente.ContactoEmergenciaTelefono = paciente.ContactoEmergenciaTelefono;
            existente.AseguradoraId = paciente.AseguradoraId;
            existente.NumeroPoliza = paciente.NumeroPoliza;
            existente.Activo = paciente.Activo;

            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
        }

        /// <summary>
        /// Elimina un paciente existente.
        /// </summary>
        public async Task<bool> EliminarPacienteAsync(int pacienteId)
        {
            var paciente = await _context.Pacientes.FindAsync(pacienteId).ConfigureAwait(false);
            if (paciente == null)
                return false;

            _context.Pacientes.Remove(paciente);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return true;
        }

        #endregion

        #region Doctor - CRUD

        /// <summary>
        /// Crea un nuevo médico (doctor) con una o más especialidades.
        /// </summary>
        public async Task<Doctor> CrearDoctorAsync(
            Doctor doctor,
            IEnumerable<int> especialidadIds)
        {
            ValidarDatosDoctor(doctor);

            var especialidades = await ObtenerEspecialidadesValidasAsync(especialidadIds)
                .ConfigureAwait(false);

            doctor.FechaRegistro = DateTime.UtcNow;
            doctor.DoctorEspecialidades = new List<DoctorEspecialidad>();

            await using var transaction = await _context.Database
                .BeginTransactionAsync()
                .ConfigureAwait(false);

            try
            {
                _context.Doctores.Add(doctor);
                await _context.SaveChangesAsync(true, default).ConfigureAwait(false);

                foreach (var especialidad in especialidades)
                {
                    var association = new DoctorEspecialidad
                    {
                        DoctorId = doctor.Id,
                        EspecialidadId = especialidad.Id
                    };
                    doctor.DoctorEspecialidades.Add(association);
                    _context.DoctorEspecialidades.Add(association);
                }

                await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
                await transaction.CommitAsync().ConfigureAwait(false);
                return doctor;
            }
            catch
            {
                await transaction.RollbackAsync().ConfigureAwait(false);
                throw;
            }
        }

        /// <summary>
        /// Actualiza un médico (doctor) existente y sus especialidades.
        /// </summary>
        public async Task ActualizarDoctorAsync(
            Doctor doctor,
            IEnumerable<int> especialidadIds)
        {
            ValidarDatosDoctor(doctor);

            var ids = especialidadIds.Distinct().ToList();
            var especialidades = await ObtenerEspecialidadesValidasAsync(ids)
                .ConfigureAwait(false);

            var existente = await _context.Doctores
                .Include(d => d.DoctorEspecialidades)
                .FirstOrDefaultAsync(d => d.Id == doctor.Id)
                .ConfigureAwait(false);

            if (existente == null)
                throw new ClinicalException($"No se encontró el doctor con ID {doctor.Id}");

            existente.Nombre = doctor.Nombre;
            existente.LicenciaMedica = doctor.LicenciaMedica;
            existente.Telefono = doctor.Telefono;
            existente.Correo = doctor.Correo;
            existente.Estado = doctor.Estado;

            var idsSeleccionados = ids.ToHashSet();
            var actuales = existente.DoctorEspecialidades.ToList();

            foreach (var actual in actuales.Where(de => !idsSeleccionados.Contains(de.EspecialidadId)))
            {
                existente.DoctorEspecialidades.Remove(actual);
                _context.DoctorEspecialidades.Remove(actual);
            }

            var idsActuales = actuales.Select(de => de.EspecialidadId).ToHashSet();
            foreach (var especialidad in especialidades.Where(e => !idsActuales.Contains(e.Id)))
            {
                var association = new DoctorEspecialidad
                {
                    DoctorId = existente.Id,
                    EspecialidadId = especialidad.Id
                };
                existente.DoctorEspecialidades.Add(association);
                _context.DoctorEspecialidades.Add(association);
            }

            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
        }

        /// <summary>
        /// Obtiene un médico por su ID.
        /// </summary>
        public async Task<Doctor?> ObtenerDoctorAsync(int doctorId)
        {
            return await _context.Doctores
                .Include(d => d.DoctorEspecialidades)
                .ThenInclude(de => de.Especialidad)
                .FirstOrDefaultAsync(d => d.Id == doctorId)
                .ConfigureAwait(false);
        }

        /// <summary>
        /// Elimina un médico (doctor) existente.
        /// </summary>
        public async Task<bool> EliminarDoctorAsync(int doctorId)
        {
            var doctor = await _context.Doctores.FindAsync(doctorId).ConfigureAwait(false);
            if (doctor == null)
                return false;

            var tieneConsultas = await _context.Consultas
                .AnyAsync(c => c.DoctorId == doctorId)
                .ConfigureAwait(false);
            if (tieneConsultas)
                throw new ClinicalException("No se puede eliminar el doctor porque tiene consultas registradas.");

            _context.Doctores.Remove(doctor);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return true;
        }

        #endregion

        #region Especialidad - CRUD

        /// <summary>
        /// Lista todas las especialidades médicas activas.
        /// </summary>
        public async Task<List<Especialidad>> ListarEspecialidadesAsync(bool incluirInactivas = false)
        {
            var query = _context.Especialidades.AsQueryable();
            if (!incluirInactivas)
                query = query.Where(e => e.Activo);

            return await query
                .OrderBy(e => e.Nombre)
                .ToListAsync(default).ConfigureAwait(false);
        }

        /// <summary>
        /// Crea una nueva especialidad.
        /// </summary>
        public async Task<Especialidad> CrearEspecialidadAsync(Especialidad especialidad)
        {
            ValidarNombreEspecialidad(especialidad.Nombre);

            especialidad.Nombre = especialidad.Nombre.Trim();
            if (await _context.Especialidades.AnyAsync(e => e.Nombre == especialidad.Nombre).ConfigureAwait(false))
                throw new ClinicalException("Ya existe una especialidad con ese nombre.");

            _context.Especialidades.Add(especialidad);
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return especialidad;
        }

        /// <summary>
        /// Actualiza una especialidad existente.
        /// </summary>
        public async Task ActualizarEspecialidadAsync(Especialidad especialidad)
        {
            ValidarNombreEspecialidad(especialidad.Nombre);

            var existente = await _context.Especialidades
                .FindAsync(especialidad.Id)
                .ConfigureAwait(false);
            if (existente is null)
                throw new ClinicalException("No se encontró la especialidad.");

            var nombre = especialidad.Nombre.Trim();
            if (await _context.Especialidades.AnyAsync(e => e.Id != especialidad.Id && e.Nombre == nombre).ConfigureAwait(false))
                throw new ClinicalException("Ya existe una especialidad con ese nombre.");

            existente.Nombre = nombre;
            existente.Activo = especialidad.Activo;
            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
        }

        /// <summary>
        /// Elimina una especialidad existente (marca como inactiva si tiene doctores asociados).
        /// </summary>
        public async Task<bool> EliminarEspecialidadAsync(int especialidadId)
        {
            var especialidad = await _context.Especialidades.FindAsync(especialidadId).ConfigureAwait(false);
            if (especialidad == null)
                return false;

            var tieneDoctores = await _context.DoctorEspecialidades
                .AnyAsync(de => de.EspecialidadId == especialidadId)
                .ConfigureAwait(false);

            if (tieneDoctores)
            {
                especialidad.Activo = false;
                _context.Especialidades.Update(especialidad);
            }
            else
            {
                _context.Especialidades.Remove(especialidad);
            }

            await _context.SaveChangesAsync(true, default).ConfigureAwait(false);
            return true;
        }

        #endregion

        /// <summary>
        /// Obtiene la hora local del servidor SQL. Las historias clínicas están
        /// protegidas por un CHECK contra fechas futuras; usar GETDATE() como
        /// referencia evita dependencias del reloj del equipo cliente.
        /// </summary>
        private async Task<DateTime> ObtenerFechaBaseDatosAsync()
        {
            var connection = _context.Database.GetDbConnection();
            var debeAbrirConexion = connection.State != ConnectionState.Open;
            if (debeAbrirConexion)
                await _context.Database.OpenConnectionAsync().ConfigureAwait(false);

            try
            {
                await using var command = connection.CreateCommand();
                command.CommandText = "SELECT GETDATE()";
                command.Transaction = _context.Database.CurrentTransaction?.GetDbTransaction();

                var result = await command.ExecuteScalarAsync().ConfigureAwait(false);
                return result is DateTime fecha
                    ? fecha
                    : Convert.ToDateTime(result, System.Globalization.CultureInfo.InvariantCulture);
            }
            finally
            {
                if (debeAbrirConexion)
                    await _context.Database.CloseConnectionAsync().ConfigureAwait(false);
            }
        }

        /// <summary>
        /// Devuelve el doctor al que debe limitarse la consulta SQL. Null
        /// significa alcance global de administrador. Una sesión no autenticada
        /// nunca obtiene alcance global.
        /// </summary>
        private int? ObtenerDoctorIdRestringido()
        {
            if (!_accessContext.EstaAutenticado)
                throw new UnauthorizedAccessException("No hay una sesión clínica autenticada.");

            if (_accessContext.EsAdministrador)
                return null;

            if (_accessContext.DoctorId is not int doctorId || doctorId <= 0)
                throw new UnauthorizedAccessException("La sesión médica no tiene un doctor vinculado.");

            return doctorId;
        }

        /// <summary>
        /// Valida el nombre de una especialidad.
        /// </summary>
        private static void ValidarNombreEspecialidad(string nombre)
        {
            if (string.IsNullOrWhiteSpace(nombre))
                throw new ClinicalException("El nombre de la especialidad es obligatorio.");
            if (nombre.Trim().Length > 150)
                throw new ClinicalException("El nombre de la especialidad no puede superar 150 caracteres.");
        }

        /// <summary>
        /// Valida los datos básicos de un doctor antes de persistirlos.
        /// </summary>
        private static void ValidarDatosDoctor(Doctor doctor)
        {
            if (string.IsNullOrWhiteSpace(doctor.Nombre))
                throw new ClinicalException("El nombre del doctor es obligatorio.");
            if (doctor.Nombre.Trim().Length > 150)
                throw new ClinicalException("El nombre del doctor no puede superar 150 caracteres.");
            if (string.IsNullOrWhiteSpace(doctor.LicenciaMedica))
                throw new ClinicalException("La licencia médica es obligatoria.");
            // CHECK: CHK_Doctores_LicenciaMedica_Formato (5 a 50 caracteres).
            if (doctor.LicenciaMedica.Trim().Length < 5)
                throw new ClinicalException("La licencia médica debe tener al menos 5 caracteres.");
            if (doctor.LicenciaMedica.Trim().Length > 50)
                throw new ClinicalException("La licencia médica no puede superar 50 caracteres.");
            // CHECK: CHK_Doctores_Telefono_Formato (7 a 20 caracteres).
            if (!string.IsNullOrWhiteSpace(doctor.Telefono) && doctor.Telefono.Trim().Length < 7)
                throw new ClinicalException("El teléfono debe tener al menos 7 caracteres.");
            if (!string.IsNullOrWhiteSpace(doctor.Telefono) && doctor.Telefono.Trim().Length > 20)
                throw new ClinicalException("El teléfono no puede superar 20 caracteres.");
            if (!string.IsNullOrWhiteSpace(doctor.Correo) && doctor.Correo.Trim().Length > 100)
                throw new ClinicalException("El correo electrónico no puede superar 100 caracteres.");
        }

        /// <summary>
        /// Obtiene las especialidades indicadas y valida que todas existan.
        /// </summary>
        private async Task<List<Especialidad>> ObtenerEspecialidadesValidasAsync(
            IEnumerable<int> especialidadIds)
        {
            var ids = especialidadIds.Distinct().ToList();
            if (ids.Count == 0)
                throw new ClinicalException("Debe seleccionar al menos una especialidad.");

            var especialidades = await _context.Especialidades
                .Where(e => ids.Contains(e.Id))
                .ToListAsync(default)
                .ConfigureAwait(false);

            if (especialidades.Count != ids.Count)
                throw new ClinicalException("Una o más especialidades seleccionadas no existen.");

            return especialidades;
        }

        /// <summary>
        /// Genera un hash SHA256 como string hexadecimal a partir de un array de bytes.
        /// </summary>
        private static string SHA256Hash(byte[] bytes)
        {
            var hash = System.Security.Cryptography.SHA256.HashData(bytes);
            return BitConverter.ToString(hash).Replace("-", "").ToLowerInvariant();
        }
    }
}