using Stockroom.Api.DTOs.Common;
using Stockroom.Api.DTOs.Inventory;

namespace Stockroom.Api.Interfaces;

public interface IInventoryService
{
    Task<TransactionDto> RecordStockInAsync(int userId, StockMovementRequest request, CancellationToken ct = default);
    Task<TransactionDto> RecordStockOutAsync(int userId, StockMovementRequest request, CancellationToken ct = default);
    Task<PagedResult<TransactionDto>> GetTransactionsAsync(TransactionQueryParams query, CancellationToken ct = default);
    Task<TransactionDto> GetTransactionByIdAsync(int id, CancellationToken ct = default);
}
