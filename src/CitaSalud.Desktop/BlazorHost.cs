using CitaSalud.Desktop.Authentication;
using CitaSalud.Infrastructure.Persistence;
using CitaSalud.Infrastructure.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Components.Authorization;
using Microsoft.AspNetCore.Components.WebView.Wpf;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using MudBlazor.Services;
using System.IO;
using System.Threading.Tasks;

namespace CitaSalud.Desktop;

/// <summary>
/// Host personalizado de Blazor para integrar MudBlazor en la aplicación WPF.
/// Hereda de BlazorWebView y configura la página inicial, el componente raíz
/// y los servicios de DI disponibles para los componentes Razor.
/// </summary>
public class BlazorHost : BlazorWebView
{
    /// <summary>
    /// Constructor por defecto.
    /// </summary>
    public BlazorHost()
    {
        // Página host (estática). La ruta incluye wwwroot para que funcione igual en
        // desarrollo y en publicación, sin depender del directorio de trabajo.
        HostPage = Path.Combine("wwwroot", "index.html");
        // Ruta inicial de Blazor cuando termina la carga.
        StartPath = "/";
        // Servicios para los componentes Blazor (HttpClient, ClinicalService, DbContext).
        Services = CreateServiceProvider();
    }

    /// <summary>
    /// Inicializa el host Blazor y fuerza el renderizado inicial del WebView2.
    /// </summary>
    public async Task InitializeAsync()
    {
        // El motor WebView2 se inicia automáticamente al cargarse el control
        // dentro del árbol visual de WPF. Forzamos un pass de layout para
        // asegurar que se renderice el contenido de Blazor.
        this.InvalidateVisual();
        await Task.CompletedTask;
    }

    /// <summary>
    /// Configura el contenedor de dependencias para el host Blazor.
    /// </summary>
    private IServiceProvider CreateServiceProvider()
    {
        // Construir configuración desde appsettings.json.
        // AppContext.BaseDirectory = carpeta del .exe (no depende del "Iniciar en" del acceso directo).
        var basePath = AppContext.BaseDirectory;
        var configuration = new ConfigurationBuilder()
            .SetBasePath(basePath)
            .AddJsonFile("appsettings.json", optional: false, reloadOnChange: true)
            .Build();

        var connectionString = configuration.GetConnectionString("CitaSaludDB")
            ?? throw new InvalidOperationException("Connection string 'CitaSaludDB' no encontrada en appsettings.json.");

        var services = new ServiceCollection();
        services.AddWpfBlazorWebView();
        services.AddMudServices();

        // HttpClient para inyección de dependencias (consultas a API / descargas).
        services.AddHttpClient();

        // Contexto EF Core para acceso a datos (ClinicalService).
        services.AddDbContext<ApplicationDbContext>(options =>
            options.UseSqlServer(connectionString));

        // Servicio clínico con las operaciones CRUD de consultas, historias e informes.
        services.AddScoped<ClinicalService>();

        // Autenticación local: el contexto clínico conserva la sesión y el proveedor
        // de Blazor la proyecta como ClaimsPrincipal para [Authorize] y AuthorizeView.
        services.AddScoped<ClinicalAccessContext>();
        services.AddScoped<UsuarioService>();
        services.AddScoped<ClinicalAuthenticationStateProvider>();
        services.AddScoped<AuthenticationStateProvider>(provider =>
            provider.GetRequiredService<ClinicalAuthenticationStateProvider>());
        services.AddAuthorization();

        // Servicio de estado de tema (oscuro/claro) compartido entre componentes.
        services.AddScoped<ThemeStateService>();

        // Recuerda la última consulta/receta creada para ofrecer su impresión
        // al regresar de la vista de impresión.
        services.AddScoped<ImpresionPendienteService>();

        // Comparte la cita seleccionada desde el diálogo "Mis citas" con el
        // formulario de creación de consulta.
        services.AddScoped<CitaSeleccionadaService>();

        // Registra el componente raíz en el host Blazor.
        var rootComponents = RootComponents;
        rootComponents.Add(new RootComponent
        {
            ComponentType = typeof(CitaSalud.Desktop.Root),
            Selector = "#app",
        });

        return services.BuildServiceProvider();
    }
}
