namespace Stockroom.Api.Models;

/// <summary>
/// Type of stock movement recorded in inventory history.
/// </summary>
public enum TransactionType
{
    StockIn = 1,
    StockOut = 2
}

/// <summary>
/// Immutable audit record of a stock-in or stock-out movement.
/// </summary>
public class InventoryTransaction
{
    public int Id { get; set; }

    public string TransactionCode { get; set; } = string.Empty;

    public int ProductId { get; set; }

    public Product Product { get; set; } = null!;

    public TransactionType Type { get; set; }

    public int Quantity { get; set; }

    public int PreviousStock { get; set; }

    public int UpdatedStock { get; set; }

    public DateTime TransactionDate { get; set; } = DateTime.UtcNow;

    /// <summary>
    /// Supplier name for StockIn or recipient/destination for StockOut.
    /// </summary>
    public string? PartnerName { get; set; }

    public string? Notes { get; set; }

    public int UserId { get; set; }

    public User User { get; set; } = null!;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
