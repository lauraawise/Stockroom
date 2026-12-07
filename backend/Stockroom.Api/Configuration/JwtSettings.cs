namespace Stockroom.Api.Configuration;

/// <summary>
/// Configuration options for JWT bearer authentication.
/// </summary>
public class JwtSettings
{
    public const string SectionName = "JwtSettings";

    public string Secret { get; set; } = string.Empty;
    public string Issuer { get; set; } = "Stockroom.Api";
    public string Audience { get; set; } = "Stockroom.Mobile";
    public int ExpirationMinutes { get; set; } = 1440;
}
