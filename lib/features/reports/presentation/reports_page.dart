import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/csv_export_helper.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/section_panel.dart';
import '../../../core/widgets/state_views.dart';
import '../../dashboard/domain/dashboard_data.dart';
import '../../dashboard/presentation/widgets/stock_movement_chart.dart';

/// Halaman Laporan & Analitik Inventaris dengan filter tanggal dan ekspor CSV.
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  bool _exporting = false;

  Future<void> _pickDateRange() async {
    final ctrl = StockroomScope.of(context).reports;
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: ctrl.startDate, end: ctrl.endDate),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      await ctrl.load(startDate: picked.start, endDate: picked.end);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      final csv = await StockroomScope.of(context).reports.exportCsv();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Ekspor Laporan CSV'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: SelectableText(
                csv,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Data CSV disalin ke clipboard.')),
                  );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text('Salin Teks'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final shared = await exportCsvAsFile(csv);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (!shared && mounted) {
                  await Clipboard.setData(ClipboardData(text: csv));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Simpan file tidak tersedia di platform ini; CSV disalin ke clipboard.'),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.share_rounded, size: 17),
              label: const Text('Simpan / Bagikan File'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = StockroomScope.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: deps.reports,
      builder: (context, _) {
        final ctrl = deps.reports;

        if (ctrl.isLoading && ctrl.inventoryReport == null) {
          return const LoadingStateView(message: 'Menghitung laporan analitik...');
        }

        if (ctrl.errorMessage != null && ctrl.inventoryReport == null) {
          return ErrorStateView(
            message: ctrl.errorMessage!,
            onRetry: () => ctrl.load(),
          );
        }

        final inv = ctrl.inventoryReport;
        final mov = ctrl.movementReport;
        if (inv == null || mov == null) {
          return EmptyStateView(
            icon: Icons.bar_chart_rounded,
            title: 'Laporan belum dimuat',
            message: 'Muat ulang untuk melihat ringkasan valuasi dan pergerakan stok.',
            actionLabel: 'Muat Laporan',
            onAction: () => ctrl.load(),
          );
        }

        final chartPoints = mov.dailySeries
            .map((d) => StockMovementPoint(
                  date: d.date,
                  label: d.label,
                  stockIn: d.stockInQuantity,
                  stockOut: d.stockOutQuantity,
                ))
            .toList();

        final maxCatValue = inv.categoryDistribution.fold<double>(
          1.0,
          (prev, c) => math.max(prev, c.totalValue),
        );

        return RefreshIndicator(
          onRefresh: () => ctrl.load(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Laporan & Analitik',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Valuasi persediaan, tren keluar-masuk, dan kesehatan stok.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickDateRange,
                        icon: const Icon(Icons.date_range_outlined, size: 17),
                        label: Text(
                          '${AppFormatters.shortDate(ctrl.startDate)} - ${AppFormatters.shortDate(ctrl.endDate)}',
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _exporting ? null : _exportCsv,
                        icon: const Icon(Icons.download_rounded, size: 17),
                        label: Text(_exporting ? 'Mengekspor...' : 'Ekspor CSV'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              MetricCardGrid(
                cards: [
                  MetricCard(
                    title: 'Total Nilai Inventaris',
                    value: AppFormatters.compactRupiah(inv.totalInventoryValue),
                    subtitle: '${inv.totalProducts} produk',
                    icon: Icons.monetization_on_outlined,
                    tint: AppColors.accentSoft,
                    accent: AppColors.primary,
                  ),
                  MetricCard(
                    title: 'Total Stok Masuk',
                    value: '${AppFormatters.number(mov.totalStockInQuantity)} unit',
                    subtitle: '${mov.totalStockInTransactions} transaksi',
                    icon: Icons.south_west_rounded,
                    tint: AppColors.successSoft,
                    accent: AppColors.success,
                  ),
                  MetricCard(
                    title: 'Total Stok Keluar',
                    value: '${AppFormatters.number(mov.totalStockOutQuantity)} unit',
                    subtitle: '${mov.totalStockOutTransactions} transaksi',
                    icon: Icons.north_east_rounded,
                    tint: AppColors.warningSoft,
                    accent: const Color(0xFFB56203),
                  ),
                  MetricCard(
                    title: 'Stok Kritis',
                    value: '${inv.lowStockCount + inv.outOfStockCount}',
                    subtitle: '${inv.outOfStockCount} habis',
                    icon: Icons.report_problem_outlined,
                    tint: AppColors.errorSoft,
                    accent: AppColors.error,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SectionPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'Perbandingan Stok Masuk vs Keluar',
                      subtitle: 'Berdasarkan rentang tanggal terpilih',
                    ),
                    const SizedBox(height: 16),
                    StockMovementChart(points: chartPoints),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'Distribusi Kategori',
                      subtitle: 'Nilai aset persediaan per kategori',
                    ),
                    const SizedBox(height: 14),
                    if (inv.categoryDistribution.isEmpty)
                      const Text('Belum ada data kategori.')
                    else
                      for (final cat in inv.categoryDistribution) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${cat.categoryName} (${cat.productCount} produk • ${AppFormatters.number(cat.totalQuantity)} unit)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.rupiah(cat.totalValue),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: (cat.totalValue / maxCatValue).clamp(0.03, 1.0),
                                  minHeight: 8,
                                  backgroundColor: AppColors.surfaceMuted,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'Produk Paling Aktif',
                      subtitle: 'Produk dengan volume pergerakan tertinggi',
                    ),
                    const SizedBox(height: 10),
                    if (mov.topMovedProducts.isEmpty)
                      const Text('Belum ada pergerakan stok pada rentang ini.')
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: mov.topMovedProducts.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final item = mov.topMovedProducts[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.accentSoft,
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            title: Text(
                              item.productName,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                            subtitle: Text(
                              '${item.sku} • ${item.transactionCount} transaksi',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                            trailing: Text(
                              '+${item.totalIn} / -${item.totalOut} ${item.unit}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: AppColors.primary,
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: 'Laporan Stok Menipis & Habis',
                      subtitle:
                          '${inv.lowStockCount} menipis • ${inv.outOfStockCount} habis',
                    ),
                    const SizedBox(height: 10),
                    if (inv.outOfStockItems.isEmpty && inv.lowStockItems.isEmpty)
                      const Text(
                        'Semua produk berada di atas ambang batas minimum.',
                        style: TextStyle(color: AppColors.success),
                      )
                    else
                      for (final item in [...inv.outOfStockItems, ...inv.lowStockItems])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Row(
                            children: [
                              Icon(
                                item.quantity == 0
                                    ? Icons.cancel_outlined
                                    : Icons.warning_amber_rounded,
                                size: 18,
                                color: item.quantity == 0
                                    ? AppColors.error
                                    : const Color(0xFFB56203),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${item.name} (${item.sku})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              Text(
                                '${item.quantity} / min ${item.minStockThreshold} ${item.unit}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                  color: item.quantity == 0
                                      ? AppColors.error
                                      : const Color(0xFFB56203),
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
