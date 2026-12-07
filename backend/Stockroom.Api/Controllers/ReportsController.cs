using System.Text;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Stockroom.Api.DTOs.Common;
using Stockroom.Api.DTOs.Reports;
using Stockroom.Api.Interfaces;

namespace Stockroom.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/reports")]
public class ReportsController : ControllerBase
{
    private readonly IReportService _reportService;

    public ReportsController(IReportService reportService)
    {
        _reportService = reportService;
    }

    [HttpGet("inventory")]
    public async Task<ActionResult<ApiResponse<InventoryReportDto>>> GetInventoryReport(CancellationToken ct)
    {
        var report = await _reportService.GetInventoryReportAsync(ct);
        return Ok(ApiResponse<InventoryReportDto>.Ok(report));
    }

    [HttpGet("stock-movements")]
    public async Task<ActionResult<ApiResponse<StockMovementReportDto>>> GetStockMovementReport(
        [FromQuery] DateTime? startDate,
        [FromQuery] DateTime? endDate,
        CancellationToken ct)
    {
        var report = await _reportService.GetStockMovementReportAsync(startDate, endDate, ct);
        return Ok(ApiResponse<StockMovementReportDto>.Ok(report));
    }

    [HttpGet("export/csv")]
    public async Task<IActionResult> ExportCsv(CancellationToken ct)
    {
        var csv = await _reportService.ExportInventoryCsvAsync(ct);
        var bytes = Encoding.UTF8.GetBytes(csv);
        var fileName = $"stockroom-laporan-{DateTime.UtcNow:yyyyMMdd}.csv";
        return File(bytes, "text/csv; charset=utf-8", fileName);
    }
}
