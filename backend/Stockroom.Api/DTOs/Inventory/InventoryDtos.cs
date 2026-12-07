using System.ComponentModel.DataAnnotations;

namespace Stockroom.Api.DTOs.Inventory;

public class StockMovementRequest
{
    [Range(1, int.MaxValue, ErrorMessage = "Produk wajib dipilih.")]
    public int ProductId { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Jumlah transaksi minimal 1.")]
    public int Quantity { get; set; }

    public DateTime? TransactionDate { get; set; }

    [StringLength(150)]
    public string? PartnerName { get; set; }

    [StringLength(500)]
    public string? Notes { get; set; }
}

public class TransactionDto
{
    public int Id { get; set; }
    public string TransactionCode { get; set; } = string.Empty;
    public int ProductId { get; set; }
    public string ProductName { get; set; } = string.Empty;
    public string ProductSku { get; set; } = string.Empty;
    public string ProductUnit { get; set; } = "unit";
    public string Type { get; set; } = string.Empty; // StockIn / StockOut
    public int Quantity { get; set; }
    public int PreviousStock { get; set; }
    public int UpdatedStock { get; set; }
    public DateTime TransactionDate { get; set; }
    public string? PartnerName { get; set; }
    public string? Notes { get; set; }
    public int UserId { get; set; }
    public string UserName { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; }
}

public class TransactionQueryParams
{
    public string? Search { get; set; }
    public string? Type { get; set; } // StockIn, StockOut
    public int? ProductId { get; set; }
    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }
    public string? SortOrder { get; set; } // newest, oldest, qty_desc
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 50;
}
