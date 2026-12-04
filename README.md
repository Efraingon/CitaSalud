# CitaSalud

Sistema de gestión clínica de escritorio desarrollado en **.NET 9**, diseñado para consultorios médicos y centros de salud. Permite administrar pacientes, doctores, citas, consultas médicas, recetas e historias clínicas, con generación de reportes e impresión de documentos para el paciente.

**Versión:** 1.1.1  
**Repositorio:** https://github.com/Efraingon/CitaSalud

---

## 🖼️ Pantallas principales

| Pantalla | Descripción |
|----------|-------------|
| <kbd>Dashboard</kbd> | Panel de métricas y gráfico de distribución de citas por estado |
| <kbd>Pacientes</kbd> | CRUD con máscara RIF, validación de correo y aseguradora con creación rápida |
| <kbd>Doctores</kbd> | Gestión de médicos con especialidades múltiples y detalle por doctor |
| <kbd>Citas</kbd> | Agenda con filtro por rango de fechas y selección de paciente/doctor |
| <kbd>Consultas</kbd> | Consulta con diagnóstico, tratamiento y receta médica integrada en una sola operación |
| <kbd>Historial Clínico</kbd> | Evoluciones del paciente con diagnóstico, recetas e impresión |
| <kbd>Reportes</kbd> | Reportes de clientes, doctores, citas, consultas e historias por rango de fechas |

> 📸 *(Agrega capturas de pantalla aquí cuando las tengas listas)*

---

## 🚀 Características principales

### Clínicas
- **CRUD completo:** Pacientes, doctores, citas, consultas, recetas e historias clínicas
- **Receta integrada:** Al crear una consulta se puede registrar la receta médica en la misma transacción; si falla la receta, no queda la consulta a medias
- **Impresión:** Consultas y recetas se pueden imprimir para el paciente (documento A4 con datos del paciente, diagnóstico, tratamiento, medicamentos y profesional tratante)
- **Historial clínico:** Seguimiento de diagnósticos y tratamientos por paciente con opción de ver historial desde el formulario de consulta
- **Citas por fechas:** Filtro de citas y consultas por rango de fechas (día actual por defecto)

### Técnicas
- **Arquitectura en capas:** Domain, Infrastructure, UI y Desktop (WPF + Blazor Hybrid)
- **Sin cierre inesperado:** Manejo global de excepciones en WPF y Blazor con registro de errores en archivo de log (`%LOCALAPPDATA%\CitaSalud\logs\`)
- **Glassmorphism:** Interfaz moderna con superficies de vidrio translúcido, modo oscuro/claro y diseño compacto para minimizar el scroll
- **Distribución autocontenida:** Paquete publicado para `win-x64` que no requiere tener .NET instalado en el cliente (solo WebView2 Runtime)

---

## 🏗️ Arquitectura

```
CitaSalud/
├── CitaSalud.Domain          # Entidades, enums, excepciones
├── CitaSalud.Infrastructure  # EF Core 9, servicios de negocio, reportes, migraciones SQL
├── CitaSalud.UI              # Componentes compartidos de MudBlazor
└── CitaSalud.Desktop         # WPF + Blazor Hybrid (WebView2), wwwroot, punto de entrada
```

### Tecnologías

| Tecnología | Versión | Uso |
|------------|---------|-----|
| .NET | 9.0 | Framework principal |
| WPF | .NET 9 | Shell de escritorio |
| Blazor Hybrid | .NET 9 | Interfaz web embebida en WPF |
| WebView2 | 9.0.120 | Motor de renderizado Blazor |
| MudBlazor | 9.12.0 | Componentes UI (Material Design) |
| Entity Framework Core | 9.0.22 | ORM y acceso a SQL Server |
| SQL Server | 2019 Express | Base de datos |

---

## 📋 Requisitos del sistema (cliente)

- **Sistema operativo:** Windows 10 o Windows 11
- **WebView2 Runtime:** [Descargar](https://developer.microsoft.com/en-us/microsoft-edge/webview2/)
- **Base de datos:** SQL Server 2019 Express (instancia `DESKTOP-CSVFO9Q\SQLEXPRESS`, BD `CitaSaludDB`)
- **Base de datos ya creada** con los scripts incluidos en `Entregar/BaseDatos/`

---

## 🛠️ Instalación en el cliente

### 1. Preparar la base de datos

Ejecutar en orden sobre la instancia SQL Server del cliente:

1. `CitaSaludDB_schema.sql` — Crea el esquema completo (tablas, FK, índices, CHECK constraints)
2. `Datos_Por_Defecto.sql` — Inserta aseguradoras y especialidades médicas por defecto
3. `Actualizar_Recetas_Especialidades_Usuarios.sql` — Agrega tablas de recetas, especialidades múltiples y usuarios (idempotente, se puede reejecutar)

> Los scripts son **idempotentes**: verifican si el objeto ya existe antes de crearlo, por lo que se pueden ejecutar varias veces sin riesgo.

### 2. Instalar la aplicación

1. Cerrar la aplicación si está abierta
2. Copiar la carpeta `Entregar\CitaSalud\` en la ubicación de destino del cliente
3. **Conservar o reponer** el archivo `appsettings.json` con la cadena de conexión real del cliente:
   ```json
   {
     "ConnectionStrings": {
       "CitaSaludDB": "Server=DESKTOP-CSVFO9Q\\SQLEXPRESS;Database=CitaSaludDB;Trusted_Connection=True;TrustServerCertificate=True;"
     }
   }
   ```
4. Ejecutar `CitaSalud.Desktop.exe` (o el acceso directo con el icono de la aplicación)
5. Si es la primera vez, completar la **configuración inicial** para crear el primer administrador

---

## 👥 Módulos

### Pacientes
- RIF con máscara (V/E/J + hasta 9 dígitos)
- Validación estricta de correo electrónico
- Combo de aseguradora alimentado desde la tabla `Aseguradoras` con botón de creación y auto-selección
- En modo edición se muestra el nombre de la aseguradora

### Doctores
- Combo de especialidades desde la tabla `Especialidades` con opción de crear nuevas
- Validación estricta de correo electrónico
- Un doctor puede tener **varias especialidades** (tabla puente `DoctorEspecialidades`)

### Consultas
- Fecha y hora como objetos de fecha/hora nativa
- Motivo con máximo 100 caracteres
- Constantes vitales opcionales (peso, talla, presión, FC, temperatura, SpO₂, FR)
- Diagnóstico, tratamiento y código CIE-10 opcionales al crear; se completa después desde el Historial Clínico

### Recetas médicas
- Uno o más medicamentos con nombre, dosis, vía, frecuencia, duración y cantidad
- Indicaciones generales para el paciente
- Diagnóstico relacionado (si existe en la historia clínica)

### Reportes
- Clientes (pacientes) por fechas
- Atenciones por doctor
- Citas por fechas
- Consultas por fechas
- Historias clínicas por fechas
- Cada reporte se puede imprimir en hoja A4

---

## 🔐 Autenticación y seguridad

- Sistema de usuarios con contraseña hasheada (PBKDF2, 210,000 iteraciones)
- Roles: `Administrador` y `Médico`
- Vinculación obligatoria de cada usuario a un doctor
- Control de acceso mediante `[Authorize]` y `[Authorize(Roles = "Administrador")]`
- Alcance clínico por doctor: un médico solo ve y crea consultas para su doctor vinculado
- Primera ejecución: pantalla de configuración inicial para crear el administrador

---

## 📂 Estructura del entregable (`Entregar/`)

```
Entregar/
├── CitaSalud/                 # Aplicación publicada (autocontenida, ~183 MB)
│   ├── CitaSalud.Desktop.exe
│   ├── wwwroot/               # Páginas Blazor, CSS, imágenes
│   ├── appsettings.json       # Cadena de conexión del cliente
│   └── citasalud.ico          # Icono de la aplicación
└── BaseDatos/                 # Scripts SQL
    ├── CitaSaludDB_schema.sql
    ├── CitaSaludDB_schema_idempotente.sql
    ├── Datos_Por_Defecto.sql
    └── Actualizar_Recetas_Especialidades_Usuarios.sql
```

---

## 🧪 Desarrollo

### Clonar y compilar

```bash
git clone https://github.com/Efraingon/CitaSalud.git
cd CitaSalud
```

### Compilar (requiere .NET 9 SDK)

```powershell
# Eliminar procesos previos si están abiertos
Get-Process dotnet, CitaSalud.Desktop -ErrorAction SilentlyContinue | Stop-Process -Force

dotnet build src\CitaSalud.Desktop\CitaSalud.Desktop.csproj -p:EnableWindowsTargeting=true
```

### Publicar para el cliente

```powershell
dotnet publish src\CitaSalud.Desktop\CitaSalud.Desktop.csproj `
  -c Release -r win-x64 --self-contained true `
  -p:EnableWindowsTargeting=true `
  -o Entregar\CitaSalud
```

### Base de datos

Los scripts SQL están en `src/CitaSalud.Infrastructure/Persistence/Migrations/` y se entregan listos en `Entregar/BaseDatos/`:

- `CitaSaludDB_schema.sql` — Esquema completo
- `CitaSaludDB_schema_idempotente.sql` — Esquema idempotente
- `Datos_Por_Defecto.sql` — Aseguradoras y especialidades por defecto
- `Actualizar_Recetas_Especialidades_Usuarios.sql` — Actualización para bases existentes

---

## 📝 Licencia

Este proyecto se desarrolla para uso clínico privado. Consulte al autor para términos de uso, distribución y personalización.

---

## 👨‍💻 Autor

**Efraingon** — https://github.com/Efraingon

---

*Última actualización: diciembre de 2026*