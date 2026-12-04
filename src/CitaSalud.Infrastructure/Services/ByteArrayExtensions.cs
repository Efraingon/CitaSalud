using System.Text;

static class ByteArrayExtensions
{
    /// <summary>
    /// Convierte un byte array a string hexadecimal (úsado para hash SHA256).
    /// </summary>
    public static string ToHexString(this byte[] bytes)
    {
        return BitConverter.ToString(bytes).Replace("-", "").ToLowerInvariant();
    }
}