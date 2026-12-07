using System.ComponentModel.DataAnnotations;

namespace Stockroom.Api.DTOs.Products;

public class ProductDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string Sku { get; set; } = string.Empty;
    public string? Description { get; set; }
    public int CategoryId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public string CategoryIconKey { get; set; } = "category";
    public int Quantity { get; set; }
    public string Unit { get; set; } = "unit";
    public int MinStockThreshold { get; set; }
    public decimal PurchasePrice { get; set; }
    public decimal? SellingPrice { get; set; }
    public string? ImageUrl { get; set; }
    public bool IsLowStock { get; set; }
    public bool IsOutOfStock { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class CreateProductRequest
{
    [Required(ErrorMessage = "Nama produk wajib diisi.")]
    [StringLength(150, MinimumLength = 2)]
    public string Name { get; set; } = string.Empty;

    [Required(ErrorMessage = "SKU produk wajib diisi.")]
    [StringLength(64, MinimumLength = 3)]
    public string Sku { get; set; } = string.Empty;

    [StringLength(1000)]
    public string? Description { get; set; }

    [Range(1, int.MaxValue, ErrorMessage = "Kategori wajib dipilih.")]
    public int CategoryId { get; set; }

    [Range(0, int.MaxValue, ErrorMessage = "Stok awal tidak boleh negatif.")]
    public int Quantity { get; set; }

    [Required(ErrorMessage = "Satuan produk wajib diisi.")]
    [StringLength(30)]
    public string Unit { get; set; } = "unit";

    [Range(0, int.MaxValue, ErrorMessage = "Batas minimum stok tidak boleh negatif.")]
    public int MinStockThreshold { get; set; } = 5;

    [Range(0, double.MaxValue, ErrorMessage = "Harga beli tidak boleh negatif.")]
    public decimal PurchasePrice { get; set; }

    [Range(0, double.MaxValue, ErrorMessage = "Harga jual tidak boleh negatif.")]
    public decimal? SellingPrice { get; set; }

    [StringLength(500)]
    public string? ImageUrl { get; set; }
}

public class UpdateProductRequest : CreateProductRequest
{
}

public class ProductQueryParams
{
    public string? Search { get; set; }
    public int? CategoryId { get; set; }
    public string? StockStatus { get; set; } // all, low, out
    public string? SortBy { get; set; } // name, stock_asc, stock_desc, price_desc, updated
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 50;
}
