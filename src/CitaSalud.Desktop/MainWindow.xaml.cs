using System.Windows;

namespace CitaSalud.Desktop;

/// <summary>
/// Ventana principal de la aplicación CitaSalud WPF con integración Blazor Hybrid.
/// </summary>
public partial class MainWindow : Window
{
    public MainWindow()
    {
        InitializeComponent();
        Loaded += MainWindow_Loaded;
    }

    private async void MainWindow_Loaded(object sender, RoutedEventArgs e)
    {
        try
        {
            // Inicializar el host Blazor
            await BlazorHost.InitializeAsync();
        }
        catch (Exception ex)
        {
            AppLog.Write("ERROR", "MainWindow_Loaded", ex);
        }
    }
}
