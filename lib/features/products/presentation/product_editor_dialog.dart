import 'package:flutter/material.dart';
import '../../../core/app_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../categories/domain/category.dart';
import '../domain/product.dart';

/// Dialog tambah atau edit produk dengan validasi lengkap.
Future<ProductModel?> showProductEditorDialog(
  BuildContext context, {
  ProductModel? product,
}) async {
  final deps = StockroomScope.of(context);
  if (deps.categories.categories.isEmpty) {
    await deps.categories.load();
  }
  if (!context.mounted) return null;
  final categories = deps.categories.categories;
  if (categories.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tambahkan minimal satu kategori terlebih dahulu.')),
    );
    return null;
  }

  return showDialog<ProductModel>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ProductEditorDialog(
      categories: categories,
      product: product,
    ),
  );
}

class _ProductEditorDialog extends StatefulWidget {
  const _ProductEditorDialog({
    required this.categories,
    this.product,
  });

  final List<CategoryModel> categories;
  final ProductModel? product;

  @override
  State<_ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<_ProductEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.product?.name ?? '');
  late final _skuController = TextEditingController(text: widget.product?.sku ?? '');
  late final _descController = TextEditingController(text: widget.product?.description ?? '');
  late final _qtyController = TextEditingController(
    text: (widget.product?.quantity ?? 0).toString(),
  );
  late final _unitController = TextEditingController(text: widget.product?.unit ?? 'unit');
  late final _minController = TextEditingController(
    text: (widget.product?.minStockThreshold ?? 5).toString(),
  );
  late final _purchasePriceController = TextEditingController(
    text: widget.product != null ? widget.product!.purchasePrice.toStringAsFixed(0) : '',
  );
  late final _sellingPriceController = TextEditingController(
    text: widget.product?.sellingPrice != null
        ? widget.product!.sellingPrice!.toStringAsFixed(0)
        : '',
  );
  late final _imageUrlController = TextEditingController(
    text: widget.product?.imageUrl ?? '',
  );

  late int _categoryId = widget.product != null &&
          widget.categories.any((c) => c.id == widget.product!.categoryId)
      ? widget.product!.categoryId
      : widget.categories.first.id;

  bool _isSaving = false;
  String? _serverError;

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _descController.dispose();
    _qtyController.dispose();
    _unitController.dispose();
    _minController.dispose();
    _purchasePriceController.dispose();
    _sellingPriceController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _serverError = null;
    });

    final sellingText = _sellingPriceController.text.trim();
    final form = ProductFormData(
      name: _nameController.text.trim(),
      sku: _skuController.text.trim().toUpperCase(),
      description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
      categoryId: _categoryId,
      quantity: int.parse(_qtyController.text.trim()),
      unit: _unitController.text.trim().isEmpty ? 'unit' : _unitController.text.trim(),
      minStockThreshold: int.parse(_minController.text.trim()),
      purchasePrice: double.parse(_purchasePriceController.text.trim()),
      sellingPrice: sellingText.isEmpty ? null : double.parse(sellingText),
      imageUrl: _imageUrlController.text.trim().isEmpty
          ? null
          : _imageUrlController.text.trim(),
    );

    final deps = StockroomScope.of(context);
    try {
      final result = widget.product == null
          ? await deps.products.create(form)
          : await deps.products.update(widget.product!.id, form);
      await Future.wait([
        deps.categories.load(),
        deps.dashboard.load(),
        deps.reports.load(),
      ]);
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _serverError = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? 'Tambah Produk' : 'Edit Produk'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_serverError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      _serverError!,
                      style: const TextStyle(color: AppColors.error, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) => AppValidators.requiredField(v, 'Nama produk'),
                  decoration: const InputDecoration(labelText: 'Nama produk'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _skuController,
                  textCapitalization: TextCapitalization.characters,
                  validator: AppValidators.sku,
                  decoration: const InputDecoration(
                    labelText: 'Kode Produk / SKU',
                    hintText: 'Contoh: PRD-1008',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _categoryId,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: widget.categories
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _categoryId = value);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        validator: (v) => AppValidators.nonNegativeInt(v, 'Stok'),
                        decoration: const InputDecoration(labelText: 'Stok'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _unitController,
                        validator: (v) => AppValidators.requiredField(v, 'Satuan'),
                        decoration: const InputDecoration(
                          labelText: 'Satuan',
                          hintText: 'unit / pcs / rim',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _minController,
                  keyboardType: TextInputType.number,
                  validator: (v) => AppValidators.nonNegativeInt(v, 'Batas minimum'),
                  decoration: const InputDecoration(labelText: 'Batas minimum stok'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _purchasePriceController,
                        keyboardType: TextInputType.number,
                        validator: (v) => AppValidators.price(v, required: true),
                        decoration: const InputDecoration(labelText: 'Harga beli (Rp)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _sellingPriceController,
                        keyboardType: TextInputType.number,
                        validator: (v) => AppValidators.price(v, required: false),
                        decoration: const InputDecoration(labelText: 'Harga jual (opsional)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _imageUrlController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'URL Gambar Produk (opsional)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
