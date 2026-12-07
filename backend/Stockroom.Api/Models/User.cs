namespace Stockroom.Api.Models;

/// <summary>
/// Application user account with hashed credentials and role metadata.
/// </summary>
public class User
{
    public int Id { get; set; }

    public string FullName { get; set; } = string.Empty;

    public string Email { get; set; } = string.Empty;

    public string PasswordHash { get; set; } = string.Empty;

    public string Role { get; set; } = "Staff";

    public string AvatarInitials { get; set; } = "ST";

    public bool IsActive { get; set; } = true;

    public string? PasswordResetCode { get; set; }

    public DateTime? PasswordResetExpiresAt { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<InventoryTransaction> Transactions { get; set; } = new List<InventoryTransaction>();
}
