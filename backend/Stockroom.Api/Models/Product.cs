namespace Stockroom.Api.Models;

/// <summary>
/// Inventory product item with stock thresholds and pricing metadata.
/// </summary>
public class Product
{
    public int Id { get; set; }

    public string Name { get; set; } = string.Empty;

    public string Sku { get; set; } = string.Empty;

    public string? Description { get; set; }

    public int CategoryId { get; set; }

    public Category Category { get; set; } = null!;

    public int Quantity { get; set; }

    public string Unit { get; set; } = "unit";

    public int MinStockThreshold { get; set; } = 5;

    public decimal PurchasePrice { get; set; }

    public decimal? SellingPrice { get; set; }

    public string? ImageUrl { get; set; }

    public bool IsDeleted { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<InventoryTransaction> Transactions { get; set; } = new List<InventoryTransaction>();
}
