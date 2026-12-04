using CitaSalud.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;
using Microsoft.Extensions.Configuration;
using System;
using System.IO;

namespace CitaSalud.Infrastructure.Persistence;

/// <summary>
/// Fábrica de diseño para permitir herramientas de EF Core (migrations, database update)
/// fuera del tiempo de ejecución de la aplicación WPF.
/// </summary>
public class ApplicationDbContextDesignFactory : IDesignTimeDbContextFactory<ApplicationDbContext>
{
    public ApplicationDbContext CreateDbContext(string[] args)
    {
        // Construir configuración desde appsettings.json del proyecto de inicio (Desktop)
        var configuration = new ConfigurationBuilder()
            .SetBasePath(Directory.GetCurrentDirectory())
            .AddJsonFile("appsettings.json", optional: false, reloadOnChange: true)
            .Build();

        var connectionString = configuration.GetConnectionString("CitaSaludDB")
            ?? throw new InvalidOperationException(
                "Connection string 'CitaSaludDB' no encontrada en appsettings.json.");

        var options = new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseSqlServer(connectionString)
            .Options;

        return new ApplicationDbContext(options);
    }
}
