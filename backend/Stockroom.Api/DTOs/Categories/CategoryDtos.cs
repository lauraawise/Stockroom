using System.ComponentModel.DataAnnotations;

namespace Stockroom.Api.DTOs.Categories;

public class CategoryDto
{
    public int Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string IconKey { get; set; } = "category";
    public int ProductCount { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class CreateCategoryRequest
{
    [Required(ErrorMessage = "Nama kategori wajib diisi.")]
    [StringLength(80, MinimumLength = 2, ErrorMessage = "Nama kategori minimal 2 karakter.")]
    public string Name { get; set; } = string.Empty;

    [StringLength(300)]
    public string? Description { get; set; }

    [StringLength(40)]
    public string IconKey { get; set; } = "category";
}

public class UpdateCategoryRequest : CreateCategoryRequest
{
}
