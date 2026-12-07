import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/section_panel.dart';
import '../../../core/widgets/state_views.dart';
import '../../products/presentation/product_editor_dialog.dart';
import '../../transactions/domain/inventory_transaction.dart';
import '../../transactions/presentation/stock_movement_sheet.dart';
import '../../transactions/presentation/transaction_detail_sheet.dart';
import 'widgets/stock_movement_chart.dart';

/// Dashboard inventaris real-time yang terhubung langsung ke REST API.
class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.onNavigateTab,
  });

  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final deps = StockroomScope.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: deps.dashboard,
      builder: (context, _) {
        final ctrl = deps.dashboard;

        if (ctrl.isLoading && ctrl.summary == null) {
          return const LoadingStateView(message: 'Memuat ringkasan dashboard...');
        }

        if (ctrl.errorMessage != null && ctrl.summary == null) {
          return ErrorStateView(
            message: ctrl.errorMessage!,
            onRetry: () => ctrl.load(),
          );
        }

        final summary = ctrl.summary;
        if (summary == null) {
          return EmptyStateView(
            icon: Icons.dashboard_outlined,
            title: 'Data dashboard belum tersedia',
            message: 'Tarik ke bawah atau tekan tombol muat ulang untuk mengambil data inventaris.',
            actionLabel: 'Muat Ulang',
            onAction: () => ctrl.load(),
          );
        }

        return RefreshIndicator(
          onRefresh: () => deps.refreshAllData(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 880;
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  wide ? 28 : 20,
                  20,
                  wide ? 28 : 20,
                  96,
                ),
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
                            AppFormatters.dateHeader(DateTime.now()),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Dashboard',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Pantau kesehatan stok dan pergerakan barang secara real-time.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => showProductEditorDialog(context),
                            icon: const Icon(Icons.add_box_outlined, size: 17),
                            label: const Text('Produk Baru'),
                          ),
                          FilledButton.icon(
                            onPressed: () => showStockMovementDialog(
                              context,
                              initialType: TransactionType.stockIn,
                            ),
                            icon: const Icon(Icons.south_west_rounded, size: 17),
                            label: const Text('Stok Masuk'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.success,
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: () => showStockMovementDialog(
                              context,
                              initialType: TransactionType.stockOut,
                            ),
                            icon: const Icon(Icons.north_east_rounded, size: 17),
                            label: const Text('Stok Keluar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  MetricCardGrid(
                    cards: [
                      MetricCard(
                        title: 'Total Produk',
                        value: AppFormatters.number(summary.totalProducts),
                        subtitle: '${summary.totalCategories} kategori',
                        icon: Icons.inventory_2_outlined,
                        tint: AppColors.accentSoft,
                        accent: AppColors.primary,
                        onTap: () => onNavigateTab(1),
                      ),
                      MetricCard(
                        title: 'Total Stok & Nilai',
                        value: AppFormatters.compactRupiah(summary.totalInventoryValue),
                        subtitle: '${AppFormatters.number(summary.totalStockQuantity)} unit',
                        icon: Icons.account_balance_wallet_outlined,
                        tint: AppColors.successSoft,
                        accent: AppColors.success,
                        onTap: () => onNavigateTab(3),
                      ),
                      MetricCard(
                        title: 'Stok Menipis / Habis',
                        value: '${summary.lowStockCount + summary.outOfStockCount}',
                        subtitle: '${summary.outOfStockCount} habis',
                        icon: Icons.warning_amber_rounded,
                        tint: summary.outOfStockCount > 0
                            ? AppColors.errorSoft
                            : AppColors.warningSoft,
                        accent: summary.outOfStockCount > 0
                            ? AppColors.error
                            : const Color(0xFFB56203),
                        onTap: () {
                          deps.products.setStockStatus('alert');
                          onNavigateTab(1);
                        },
                      ),
                      MetricCard(
                        title: 'Transaksi Hari Ini',
                        value: '${summary.todayTransactionsCount}',
                        subtitle:
                            '+${summary.stockInQuantityPeriod} / -${summary.stockOutQuantityPeriod}',
                        icon: Icons.swap_horiz_rounded,
                        tint: const Color(0xFFF1EAFE),
                        accent: const Color(0xFF7048C6),
                        onTap: () => onNavigateTab(2),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: _buildChartPanel(context, ctrl, summary),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 4,
                          child: _buildLowStockPanel(context, ctrl),
                        ),
                      ],
                    )
                  else ...[
                    _buildChartPanel(context, ctrl, summary),
                    const SizedBox(height: 16),
                    _buildLowStockPanel(context, ctrl),
                  ],
                  const SizedBox(height: 16),
                  _buildRecentActivityPanel(context, summary),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildChartPanel(BuildContext context, dynamic ctrl, dynamic summary) {
    return SectionPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Pergerakan Stok',
            subtitle:
                'Masuk: ${summary.stockInQuantityPeriod} unit (${summary.stockInCountPeriod}x) • Keluar: ${summary.stockOutQuantityPeriod} unit (${summary.stockOutCountPeriod}x)',
            trailing: SegmentedButton<int>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
              segments: const [
                ButtonSegment(value: 7, label: Text('7H')),
                ButtonSegment(value: 14, label: Text('14H')),
                ButtonSegment(value: 30, label: Text('30H')),
              ],
              selected: {ctrl.selectedDays},
              onSelectionChanged: (s) => ctrl.load(days: s.first),
            ),
          ),
          const SizedBox(height: 18),
          StockMovementChart(points: ctrl.chartPoints),
        ],
      ),
    );
  }

  Widget _buildLowStockPanel(BuildContext context, dynamic ctrl) {
    final items = ctrl.lowStockItems;
    final theme = Theme.of(context);
    return SectionPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Perlu Perhatian',
            subtitle: 'Produk di bawah atau mencapai batas minimum',
            trailing: TextButton(
              onPressed: () {
                StockroomScope.of(context).products.setStockStatus('alert');
                onNavigateTab(1);
              },
              child: const Text('Semua'),
            ),
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Semua stok produk dalam kondisi aman.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.success),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final item = items[index];
                final out = item.isOutOfStock;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: out ? AppColors.errorSoft : AppColors.warningSoft,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          out ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
                          size: 18,
                          color: out ? AppColors.error : const Color(0xFFB56203),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${item.sku} • Min ${item.minStockThreshold} ${item.unit}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${item.quantity} ${item.unit}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: out ? AppColors.error : const Color(0xFFB56203),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildRecentActivityPanel(BuildContext context, dynamic summary) {
    final recent = summary.recentTransactions;
    final theme = Theme.of(context);
    return SectionPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Aktivitas Terbaru',
            subtitle: 'Pergerakan stok terakhir yang tercatat',
            trailing: TextButton(
              onPressed: () => onNavigateTab(2),
              child: const Text('Lihat Semua'),
            ),
          ),
          const SizedBox(height: 6),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: Text('Belum ada aktivitas transaksi.')),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final tx = recent[index];
                final inbound = tx.isInbound;
                final color = inbound ? AppColors.success : const Color(0xFFD87532);
                final soft = inbound ? AppColors.successSoft : AppColors.warningSoft;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => showTransactionDetailSheet(context, tx),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: soft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      inbound ? Icons.south_west_rounded : Icons.north_east_rounded,
                      size: 18,
                      color: color,
                    ),
                  ),
                  title: Text(
                    tx.productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${tx.type.label} • ${AppFormatters.dateTime(tx.transactionDate)} • ${tx.userName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: Text(
                    '${inbound ? '+' : '-'}${tx.quantity} ${tx.productUnit}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
