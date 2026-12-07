import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/section_panel.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/category.dart';
import 'category_icon_helper.dart';

/// Halaman manajemen kategori: lihat, cari, tambah, ubah, dan hapus aman.
class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key});

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor({CategoryModel? category}) async {
    final nameController = TextEditingController(text: category?.name ?? '');
    final descController = TextEditingController(text: category?.description ?? '');
    var selectedIcon = category?.iconKey ?? 'category';
    final formKey = GlobalKey<FormState>();
    var isSaving = false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(category == null ? 'Tambah Kategori' : 'Edit Kategori'),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => AppValidators.requiredField(v, 'Nama kategori'),
                      decoration: const InputDecoration(labelText: 'Nama kategori'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descController,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: availableCategoryIcons.containsKey(selectedIcon)
                          ? selectedIcon
                          : 'category',
                      decoration: const InputDecoration(labelText: 'Ikon kategori'),
                      items: availableCategoryIcons.entries
                          .map((e) => DropdownMenuItem(
                                value: e.key,
                                child: Row(
                                  children: [
                                    Icon(categoryIconFromKey(e.key), size: 18),
                                    const SizedBox(width: 8),
                                    Text(e.value),
                                  ],
                                ),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) setDialogState(() => selectedIcon = value);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => isSaving = true);
                      final deps = StockroomScope.of(this.context);
                      try {
                        if (category == null) {
                          await deps.categories.create(
                            name: nameController.text.trim(),
                            description: descController.text.trim().isEmpty
                                ? null
                                : descController.text.trim(),
                            iconKey: selectedIcon,
                          );
                        } else {
                          await deps.categories.update(
                            category.id,
                            name: nameController.text.trim(),
                            description: descController.text.trim().isEmpty
                                ? null
                                : descController.text.trim(),
                            iconKey: selectedIcon,
                          );
                        }
                        await deps.products.load();
                        await deps.dashboard.load();
                        if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                      } catch (e) {
                        setDialogState(() => isSaving = false);
                        if (this.context.mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(e.toString())),
                          );
                        }
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    descController.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            category == null ? 'Kategori berhasil ditambahkan.' : 'Kategori diperbarui.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus kategori?',
      message: 'Kategori "${category.name}" akan dihapus permanen jika tidak digunakan produk.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    final deps = StockroomScope.of(context);
    try {
      await deps.categories.delete(category.id);
      await deps.dashboard.load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kategori berhasil dihapus.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = StockroomScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah'),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: deps.categories,
        builder: (context, _) {
          final ctrl = deps.categories;
          return RefreshIndicator(
            onRefresh: () => ctrl.load(),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                AppSearchBar(
                  controller: _searchController,
                  hintText: 'Cari nama atau deskripsi kategori...',
                  onChanged: (value) => ctrl.load(search: value),
                ),
                const SizedBox(height: 16),
                if (ctrl.isLoading && ctrl.categories.isEmpty)
                  const LoadingStateView(message: 'Memuat kategori...')
                else if (ctrl.errorMessage != null && ctrl.categories.isEmpty)
                  ErrorStateView(
                    message: ctrl.errorMessage!,
                    onRetry: () => ctrl.load(),
                  )
                else if (ctrl.categories.isEmpty)
                  EmptyStateView(
                    icon: Icons.category_outlined,
                    title: 'Belum ada kategori',
                    message: 'Tambahkan kategori baru untuk mengelompokkan produk inventaris.',
                    actionLabel: 'Tambah Kategori',
                    onAction: () => _openEditor(),
                  )
                else
                  SectionPanel(
                    padding: EdgeInsets.zero,
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: ctrl.categories.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final cat = ctrl.categories[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          leading: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              categoryIconFromKey(cat.iconKey),
                              color: AppColors.primary,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            cat.name,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          subtitle: Text(
                            cat.description?.isNotEmpty == true
                                ? cat.description!
                                : '${cat.productCount} produk terdaftar',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceMuted,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${cat.productCount} produk',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _openEditor(category: cat);
                                  } else {
                                    _deleteCategory(cat);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                                ],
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
      ),
    );
  }
}
