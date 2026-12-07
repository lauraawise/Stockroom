using Microsoft.EntityFrameworkCore;
using Stockroom.Api.Models;

namespace Stockroom.Api.Data;

/// <summary>
/// Entity Framework Core database context for the Stockroom inventory system.
/// </summary>
public class StockroomDbContext : DbContext
{
    public StockroomDbContext(DbContextOptions<StockroomDbContext> options) : base(options)
    {
    }

    public DbSet<User> Users => Set<User>();
    public DbSet<Category> Categories => Set<Category>();
    public DbSet<Product> Products => Set<Product>();
    public DbSet<InventoryTransaction> InventoryTransactions => Set<InventoryTransaction>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.Entity<User>(entity =>
        {
            entity.ToTable("Users");
            entity.HasKey(u => u.Id);
            entity.Property(u => u.FullName).IsRequired().HasMaxLength(120);
            entity.Property(u => u.Email).IsRequired().HasMaxLength(180);
            entity.Property(u => u.PasswordHash).IsRequired().HasMaxLength(512);
            entity.Property(u => u.Role).IsRequired().HasMaxLength(32).HasDefaultValue("Staff");
            entity.Property(u => u.AvatarInitials).IsRequired().HasMaxLength(4).HasDefaultValue("ST");
            entity.Property(u => u.PasswordResetCode).HasMaxLength(16);
            entity.HasIndex(u => u.Email).IsUnique();
        });

        modelBuilder.Entity<Category>(entity =>
        {
            entity.ToTable("Categories");
            entity.HasKey(c => c.Id);
            entity.Property(c => c.Name).IsRequired().HasMaxLength(80);
            entity.Property(c => c.Description).HasMaxLength(300);
            entity.Property(c => c.IconKey).IsRequired().HasMaxLength(40).HasDefaultValue("category");
            entity.HasIndex(c => c.Name).IsUnique();
        });

        modelBuilder.Entity<Product>(entity =>
        {
            entity.ToTable("Products", t =>
            {
                t.HasCheckConstraint("CK_Products_Quantity_NonNegative", "[Quantity] >= 0");
                t.HasCheckConstraint("CK_Products_MinStock_NonNegative", "[MinStockThreshold] >= 0");
                t.HasCheckConstraint("CK_Products_PurchasePrice_NonNegative", "[PurchasePrice] >= 0");
            });

            entity.HasKey(p => p.Id);
            entity.Property(p => p.Name).IsRequired().HasMaxLength(150);
            entity.Property(p => p.Sku).IsRequired().HasMaxLength(64);
            entity.Property(p => p.Description).HasMaxLength(1000);
            entity.Property(p => p.Unit).IsRequired().HasMaxLength(30).HasDefaultValue("unit");
            entity.Property(p => p.PurchasePrice).HasPrecision(18, 2);
            entity.Property(p => p.SellingPrice).HasPrecision(18, 2);
            entity.Property(p => p.ImageUrl).HasMaxLength(500);

            entity.HasIndex(p => p.Sku)
                .IsUnique()
                .HasFilter("[IsDeleted] = 0");
            entity.HasIndex(p => p.Name);
            entity.HasIndex(p => p.CategoryId);

            entity.HasOne(p => p.Category)
                .WithMany(c => c.Products)
                .HasForeignKey(p => p.CategoryId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<InventoryTransaction>(entity =>
        {
            entity.ToTable("InventoryTransactions", t =>
            {
                t.HasCheckConstraint("CK_InventoryTransactions_Quantity_Positive", "[Quantity] > 0");
                t.HasCheckConstraint("CK_InventoryTransactions_PreviousStock_NonNegative", "[PreviousStock] >= 0");
                t.HasCheckConstraint("CK_InventoryTransactions_UpdatedStock_NonNegative", "[UpdatedStock] >= 0");
            });

            entity.HasKey(t => t.Id);
            entity.Property(t => t.TransactionCode).IsRequired().HasMaxLength(40);
            entity.Property(t => t.PartnerName).HasMaxLength(150);
            entity.Property(t => t.Notes).HasMaxLength(500);

            entity.HasIndex(t => t.TransactionCode).IsUnique();
            entity.HasIndex(t => t.ProductId);
            entity.HasIndex(t => t.UserId);
            entity.HasIndex(t => t.TransactionDate);
            entity.HasIndex(t => t.Type);

            entity.HasOne(t => t.Product)
                .WithMany(p => p.Transactions)
                .HasForeignKey(t => t.ProductId)
                .OnDelete(DeleteBehavior.Restrict);

            entity.HasOne(t => t.User)
                .WithMany(u => u.Transactions)
                .HasForeignKey(t => t.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });
    }
}
