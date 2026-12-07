import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/section_panel.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/inventory_transaction.dart';
import 'stock_movement_sheet.dart';
import 'transaction_detail_sheet.dart';

/// Halaman riwayat transaksi stok masuk dan keluar dengan pencarian, filter, dan pengurutan.
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _record(TransactionType type) async {
    final created = await showStockMovementDialog(context, initialType: type);
    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${created.type.label}: ${created.productName} sekarang ${created.updatedStock} ${created.productUnit}.',
          ),
        ),
      );
    }
  }

  Future<void> _pickDateRange() async {
    final ctrl = StockroomScope.of(context).transactions;
    final initial = (ctrl.startDate != null && ctrl.endDate != null)
        ? DateTimeRange(start: ctrl.startDate!, end: ctrl.endDate!)
        : DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 7)),
            end: DateTime.now(),
          );
    final range = await showDateRangePicker(
      context: context,
      initialDateRange: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (range != null) {
      await ctrl.setDateRange(range.start, range.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = StockroomScope.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: deps.transactions,
      builder: (context, _) {
        final ctrl = deps.transactions;
        final inboundCount = ctrl.transactions.where((t) => t.isInbound).length;
        final outboundCount = ctrl.transactions.where((t) => !t.isInbound).length;

        return RefreshIndicator(
          onRefresh: () => ctrl.load(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            children: [
              LayoutBuilder(
                builder: (context, box) {
                  final compact = box.maxWidth < 540;
                  return Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Transaksi Stok',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Riwayat pergerakan stok masuk & keluar untuk audit gudang.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: () => _record(TransactionType.stockIn),
                            icon: const Icon(Icons.south_west_rounded, size: 17),
                            label: Text(compact ? 'Masuk' : 'Stok Masuk'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.success,
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: () => _record(TransactionType.stockOut),
                            icon: const Icon(Icons.north_east_rounded, size: 17),
                            label: Text(compact ? 'Keluar' : 'Stok Keluar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              MetricCardGrid(
                cards: [
                  MetricCard(
                    title: 'Transaksi Masuk',
                    value: '$inboundCount',
                    subtitle: 'Inbound',
                    icon: Icons.south_west_rounded,
                    tint: AppColors.successSoft,
                    accent: AppColors.success,
                  ),
                  MetricCard(
                    title: 'Transaksi Keluar',
                    value: '$outboundCount',
                    subtitle: 'Outbound',
                    icon: Icons.north_east_rounded,
                    tint: AppColors.warningSoft,
                    accent: const Color(0xFFB56203),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppSearchBar(
                controller: _searchController,
                hintText: 'Cari kode transaksi, produk, SKU, atau pemasok...',
                onChanged: (value) => ctrl.setSearch(value),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: ctrl.filterType == null,
                      onSelected: (_) => ctrl.setTypeFilter(null),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Stok Masuk'),
                      selected: ctrl.filterType == TransactionType.stockIn,
                      onSelected: (_) => ctrl.setTypeFilter(TransactionType.stockIn),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Stok Keluar'),
                      selected: ctrl.filterType == TransactionType.stockOut,
                      onSelected: (_) => ctrl.setTypeFilter(TransactionType.stockOut),
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      avatar: const Icon(Icons.date_range_outlined, size: 16),
                      label: Text(
                        ctrl.startDate != null && ctrl.endDate != null
                            ? '${AppFormatters.shortDate(ctrl.startDate!)} - ${AppFormatters.shortDate(ctrl.endDate!)}'
                            : 'Rentang Tanggal',
                      ),
                      onPressed: _pickDateRange,
                    ),
                    if (ctrl.startDate != null) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Reset tanggal',
                        onPressed: () => ctrl.setDateRange(null, null),
                        icon: const Icon(Icons.clear_rounded, size: 18),
                      ),
                    ],
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Urutkan transaksi',
                      onSelected: ctrl.setSortOrder,
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'newest', child: Text('Terbaru')),
                        PopupMenuItem(value: 'oldest', child: Text('Terlama')),
                        PopupMenuItem(value: 'qty_desc', child: Text('Jumlah Terbesar')),
                      ],
                      child: Chip(
                        avatar: const Icon(Icons.sort_rounded, size: 16),
                        label: Text(
                          ctrl.sortOrder == 'oldest'
                              ? 'Terlama'
                              : (ctrl.sortOrder == 'qty_desc' ? 'Jumlah Terbesar' : 'Terbaru'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (ctrl.isLoading && ctrl.transactions.isEmpty)
                const LoadingStateView(message: 'Memuat riwayat transaksi...')
              else if (ctrl.errorMessage != null && ctrl.transactions.isEmpty)
                ErrorStateView(
                  message: ctrl.errorMessage!,
                  onRetry: () => ctrl.load(),
                )
              else if (ctrl.transactions.isEmpty)
                EmptyStateView(
                  icon: Icons.swap_horiz_rounded,
                  title: 'Belum ada transaksi',
                  message: 'Catat pergerakan stok masuk atau keluar untuk mulai memantau riwayat inventaris.',
                  actionLabel: 'Catat Stok Masuk',
                  onAction: () => _record(TransactionType.stockIn),
                )
              else
                SectionPanel(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: ctrl.transactions.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final tx = ctrl.transactions[index];
                      final inbound = tx.isInbound;
                      final accent = inbound ? AppColors.success : const Color(0xFFD87532);
                      final soft = inbound ? AppColors.successSoft : AppColors.warningSoft;

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 6),
                        onTap: () => showTransactionDetailSheet(context, tx),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: soft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            inbound ? Icons.south_west_rounded : Icons.north_east_rounded,
                            color: accent,
                            size: 19,
                          ),
                        ),
                        title: Text(
                          tx.productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
                        subtitle: Text(
                          '${tx.transactionCode} • Stok ${tx.previousStock} → ${tx.updatedStock} ${tx.productUnit}\n${AppFormatters.dateTime(tx.transactionDate)} • ${tx.userName}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${inbound ? '+' : '-'}${tx.quantity} ${tx.productUnit}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tx.type.label,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
