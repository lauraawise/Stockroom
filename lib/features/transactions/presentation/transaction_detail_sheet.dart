import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../domain/inventory_transaction.dart';

/// Menampilkan rincian lengkap transaksi inventaris untuk keperluan audit.
Future<void> showTransactionDetailSheet(
  BuildContext context,
  InventoryTransactionModel tx,
) {
  final inbound = tx.isInbound;
  final accent = inbound ? AppColors.success : AppColors.warning;
  final soft = inbound ? AppColors.successSoft : AppColors.warningSoft;

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: soft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    inbound ? Icons.south_west_rounded : Icons.north_east_rounded,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.type.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      Text(
                        tx.transactionCode,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${inbound ? '+' : '-'}${tx.quantity} ${tx.productUnit}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Divider(height: 1),
            const SizedBox(height: 14),
            _DetailRow(label: 'Produk', value: '${tx.productName} (${tx.productSku})'),
            _DetailRow(
              label: 'Perubahan Stok',
              value: '${tx.previousStock} → ${tx.updatedStock} ${tx.productUnit}',
            ),
            _DetailRow(
              label: 'Tanggal Transaksi',
              value: AppFormatters.dateTime(tx.transactionDate),
            ),
            _DetailRow(
              label: inbound ? 'Pemasok / Sumber' : 'Penerima / Tujuan',
              value: tx.partnerName?.isNotEmpty == true ? tx.partnerName! : '-',
            ),
            _DetailRow(label: 'Dicatat Oleh', value: tx.userName),
            _DetailRow(
              label: 'Catatan',
              value: tx.notes?.isNotEmpty == true ? tx.notes! : '-',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
