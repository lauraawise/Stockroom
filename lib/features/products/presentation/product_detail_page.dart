import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/section_panel.dart';
import '../../../core/widgets/status_badge.dart';
import '../../categories/presentation/category_icon_helper.dart';
import '../../transactions/domain/inventory_transaction.dart';
import '../../transactions/presentation/stock_movement_sheet.dart';
import '../domain/product.dart';
import 'product_editor_dialog.dart';

/// Halaman detail produk beserta aksi cepat Stok Masuk / Keluar, Edit, dan Hapus.
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.initialProduct});

  final ProductModel initialProduct;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late ProductModel _product = widget.initialProduct;
  bool _refreshing = false;

  Future<void> _reload() async {
    setState(() => _refreshing = true);
    try {
      final updated = await StockroomScope.of(context).products.getDetail(_product.id);
      if (mounted) setState(() => _product = updated);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _edit() async {
    final updated = await showProductEditorDialog(context, product: _product);
    if (updated != null && mounted) {
      setState(() => _product = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produk berhasil diperbarui.')),
      );
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus produk?',
      message: 'Produk "${_product.name}" akan dihapus dari katalog aktif.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final deps = StockroomScope.of(context);
    try {
      await deps.products.delete(_product.id);
      await Future.wait([deps.categories.load(), deps.dashboard.load(), deps.reports.load()]);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produk dihapus.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _recordMovement(TransactionType type) async {
    final tx = await showStockMovementDialog(
      context,
      initialType: type,
      initialProduct: _product,
    );
    if (tx != null && mounted) {
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${tx.type.label} dicatat. Stok baru: ${tx.updatedStock} ${_product.unit}.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        actions: [
          IconButton(
            tooltip: 'Edit produk',
            onPressed: _edit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Hapus produk',
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_refreshing) const LinearProgressIndicator(minHeight: 2),
            SectionPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          categoryIconFromKey(_product.categoryIconKey),
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _product.name,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_product.sku} • ${_product.categoryName}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  StatusBadge.stockStatus(
                    quantity: _product.quantity,
                    minThreshold: _product.minStockThreshold,
                    unit: _product.unit,
                  ),
                  if (_product.description?.isNotEmpty == true) ...[
                    const SizedBox(height: 14),
                    Text(
                      _product.description!,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _recordMovement(TransactionType.stockIn),
                          icon: const Icon(Icons.south_west_rounded, size: 18),
                          label: const Text('Stok Masuk'),
                          style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _product.quantity <= 0
                              ? null
                              : () => _recordMovement(TransactionType.stockOut),
                          icon: const Icon(Icons.north_east_rounded, size: 18),
                          label: const Text('Stok Keluar'),
                          style: FilledButton.styleFrom(backgroundColor: AppColors.warning),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Informasi Stok & Harga',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(label: 'ID Produk', value: '#${_product.id}'),
                  _InfoRow(
                    label: 'Stok Tersedia',
                    value: '${AppFormatters.number(_product.quantity)} ${_product.unit}',
                  ),
                  _InfoRow(
                    label: 'Batas Minimum',
                    value: '${AppFormatters.number(_product.minStockThreshold)} ${_product.unit}',
                  ),
                  _InfoRow(
                    label: 'Harga Beli',
                    value: AppFormatters.rupiah(_product.purchasePrice),
                  ),
                  _InfoRow(
                    label: 'Harga Jual',
                    value: _product.sellingPrice != null
                        ? AppFormatters.rupiah(_product.sellingPrice!)
                        : '-',
                  ),
                  _InfoRow(
                    label: 'Total Nilai Stok',
                    value: AppFormatters.rupiah(_product.totalAssetValue),
                  ),
                  _InfoRow(
                    label: 'Dibuat',
                    value: AppFormatters.dateTime(_product.createdAt),
                  ),
                  _InfoRow(
                    label: 'Diperbarui',
                    value: AppFormatters.dateTime(_product.updatedAt),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
