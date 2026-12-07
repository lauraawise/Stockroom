import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/metric_card.dart';
import '../../../core/widgets/section_panel.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../categories/presentation/categories_page.dart';
import '../../categories/presentation/category_icon_helper.dart';
import '../domain/product.dart';
import 'product_detail_page.dart';
import 'product_editor_dialog.dart';

/// Halaman katalog produk dengan pencarian, filter kategori/status, penyortiran, dan CRUD.
class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor({ProductModel? product}) async {
    final result = await showProductEditorDialog(context, product: product);
    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            product == null ? 'Produk "${result.name}" ditambahkan.' : 'Produk diperbarui.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus produk?',
      message: '“${product.name}” akan dihapus dari daftar produk aktif.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final deps = StockroomScope.of(context);
    try {
      await deps.products.delete(product.id);
      await Future.wait([deps.categories.load(), deps.dashboard.load(), deps.reports.load()]);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produk berhasil dihapus.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  String _sortLabel(String sortBy) {
    return switch (sortBy) {
      'stock_asc' => 'Stok Terendah',
      'stock_desc' => 'Stok Tertinggi',
      'price_desc' => 'Harga Tertinggi',
      'updated' => 'Terbaru',
      _ => 'Nama A-Z',
    };
  }

  @override
  Widget build(BuildContext context) {
    final deps = StockroomScope.of(context);
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([deps.products, deps.categories]),
      builder: (context, _) {
        final ctrl = deps.products;
        final categories = deps.categories.categories;
        final lowCount = ctrl.products.where((p) => p.isLowStock || p.isOutOfStock).length;

        return RefreshIndicator(
          onRefresh: () async {
            await Future.wait([ctrl.load(), deps.categories.load()]);
          },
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
                        'Katalog Produk',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Kelola barang, kategori, SKU, dan ambang batas stok.',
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
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CategoriesPage()),
                          );
                        },
                        icon: const Icon(Icons.category_outlined, size: 17),
                        label: const Text('Kelola Kategori'),
                      ),
                      FilledButton.icon(
                        onPressed: () => _openEditor(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Tambah Produk'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              MetricCardGrid(
                cards: [
                  MetricCard(
                    title: 'Produk Ditampilkan',
                    value: '${ctrl.totalCount}',
                    subtitle: '${categories.length} kategori',
                    icon: Icons.inventory_2_outlined,
                    tint: AppColors.accentSoft,
                    accent: AppColors.primary,
                  ),
                  MetricCard(
                    title: 'Perlu Perhatian',
                    value: '$lowCount',
                    subtitle: 'Menipis / Habis',
                    icon: Icons.warning_amber_rounded,
                    tint: AppColors.warningSoft,
                    accent: const Color(0xFFB56203),
                    onTap: () => ctrl.setStockStatus(
                      ctrl.stockStatus == 'alert' ? 'all' : 'alert',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppSearchBar(
                controller: _searchController,
                hintText: 'Cari nama produk, SKU, atau deskripsi...',
                onChanged: (value) => ctrl.setSearch(value),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Kategori'),
                      selected: ctrl.selectedCategoryId == null,
                      onSelected: (_) => ctrl.setCategoryFilter(null),
                    ),
                    const SizedBox(width: 8),
                    for (final cat in categories) ...[
                      ChoiceChip(
                        label: Text('${cat.name} (${cat.productCount})'),
                        selected: ctrl.selectedCategoryId == cat.id,
                        onSelected: (_) => ctrl.setCategoryFilter(cat.id),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('Stok Menipis / Habis'),
                      selected: ctrl.stockStatus == 'alert',
                      onSelected: (selected) =>
                          ctrl.setStockStatus(selected ? 'alert' : 'all'),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Stok Habis'),
                      selected: ctrl.stockStatus == 'out',
                      onSelected: (selected) =>
                          ctrl.setStockStatus(selected ? 'out' : 'all'),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Urutkan produk',
                      onSelected: ctrl.setSortBy,
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'name', child: Text('Nama A-Z')),
                        PopupMenuItem(value: 'stock_asc', child: Text('Stok Terendah')),
                        PopupMenuItem(value: 'stock_desc', child: Text('Stok Tertinggi')),
                        PopupMenuItem(value: 'price_desc', child: Text('Harga Tertinggi')),
                        PopupMenuItem(value: 'updated', child: Text('Terbaru Diperbarui')),
                      ],
                      child: Chip(
                        avatar: const Icon(Icons.sort_rounded, size: 16),
                        label: Text('Urut: ${_sortLabel(ctrl.sortBy)}'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (ctrl.isLoading && ctrl.products.isEmpty)
                const LoadingStateView(message: 'Memuat katalog produk...')
              else if (ctrl.errorMessage != null && ctrl.products.isEmpty)
                ErrorStateView(
                  message: ctrl.errorMessage!,
                  onRetry: () => ctrl.load(),
                )
              else if (ctrl.products.isEmpty)
                EmptyStateView(
                  icon: Icons.inventory_2_outlined,
                  title: 'Produk tidak ditemukan',
                  message: 'Coba ubah kata kunci pencarian atau tambahkan produk baru.',
                  actionLabel: 'Tambah Produk',
                  onAction: () => _openEditor(),
                )
              else
                SectionPanel(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: ctrl.products.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final product = ctrl.products[index];
                      return InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProductDetailPage(initialProduct: product),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  categoryIconFromKey(product.categoryIconKey),
                                  color: AppColors.secondary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${product.sku} • ${product.categoryName} • ${AppFormatters.rupiah(product.purchasePrice)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontSize: 11.5,
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusBadge.stockStatus(
                                quantity: product.quantity,
                                minThreshold: product.minStockThreshold,
                                unit: product.unit,
                              ),
                              PopupMenuButton<String>(
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.more_vert, size: 19),
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _openEditor(product: product);
                                  } else if (action == 'delete') {
                                    _deleteProduct(product);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                                ],
                              ),
                            ],
                          ),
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
