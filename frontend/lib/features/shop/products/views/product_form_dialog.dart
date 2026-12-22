import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/validators/app_validators.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../../../../services/storage/image_upload_service.dart';
import '../viewmodels/products_viewmodel.dart';
import '../../../../core/errors/app_exception.dart';

class ProductFormDialog extends ConsumerStatefulWidget {
  const ProductFormDialog({super.key, this.existingProduct});

  final ProductModel? existingProduct;

  static Future<ProductDraft?> show(
    BuildContext context, {
    ProductModel? existingProduct,
  }) {
    return AppDialog.show<ProductDraft>(
      context: context,
      title: existingProduct == null ? 'Add Product' : 'Edit Product',
      maxWidth: AppBreakpoints.formMaxWidth,
      child: ProductFormDialog(existingProduct: existingProduct),
    );
  }

  @override
  ConsumerState<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends ConsumerState<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _sellingPrice;
  late final TextEditingController _offerPrice;
  late final TextEditingController _quantity;
  late final TextEditingController _description;

  String? _categoryId;
  String? _unit;
  String? _categoryError;
  Uint8List? _pickedBytes;
  bool _isAvailable = true;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    _name = TextEditingController(text: p?.name ?? '');
    _sellingPrice = TextEditingController(
      text: p != null ? p.sellingPrice.toString() : '',
    );
    _offerPrice = TextEditingController(
      text: p?.offerPrice != null ? p!.offerPrice.toString() : '',
    );
    _quantity = TextEditingController(
      text: p != null ? p.availableQuantity.toString() : '10',
    );
    _description = TextEditingController(text: p?.description ?? '');
    _categoryId = p?.categoryId;
    _unit = p?.unit ?? AppConstants.productUnits.first.value;
    _isAvailable = p?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _sellingPrice.dispose();
    _offerPrice.dispose();
    _quantity.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ref.read(imageUploadServiceProvider).pickImage();
      if (picked != null && mounted) {
        setState(() => _pickedBytes = picked.bytes);
      }
    } catch (e) {
      if (mounted)
        AppSnackbar.show(context, AppException.describe(e), isError: true);
    }
  }

  Future<void> _submit() async {
    final validForm = _formKey.currentState!.validate();
    setState(() {
      _categoryError = _categoryId == null ? 'Select a product category' : null;
    });
    if (!validForm || _categoryId == null) return;

    final offerRaw = _offerPrice.text.trim();
    final qty = double.parse(_quantity.text.trim());
    Navigator.of(context).pop(
      ProductDraft(
        imageBytes: _pickedBytes,
        payload: {
          'name': _name.text.trim(),
          'categoryId': _categoryId,
          if (widget.existingProduct?.imagePath != null)
            'imagePath': widget.existingProduct!.imagePath,
          'sellingPrice': double.parse(_sellingPrice.text.trim()),
          'offerPrice': offerRaw.isEmpty ? null : double.parse(offerRaw),
          'unit': _unit,
          'availableQuantity': qty,
          'description': _description.text.trim(),
          'isAvailable': qty > 0 && _isAvailable,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? [])
        .where((c) => c.type == 'PRODUCT' || c.type == 'BOTH')
        .toList();

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppCachedImage(
                storagePath: widget.existingProduct?.imagePath,
                memoryBytes: _pickedBytes,
                width: 80,
                height: 80,
                placeholderIcon: Icons.shopping_bag_outlined,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppButton(
                    label:
                        _pickedBytes == null &&
                            widget.existingProduct?.imagePath == null
                        ? 'Upload Image'
                        : 'Replace Image',
                    variant: AppButtonVariant.outlined,
                    icon: Icons.upload_outlined,
                    onPressed: _pickImage,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _name,
            label: 'Product Name',
            hint: 'e.g. Organic Brown Rice',
            validator: (v) =>
                AppValidators.minLength(v, 2, label: 'Product name'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppDropdown<String>(
                label: 'Category',
                hint: 'Select category',
                value: _categoryId,
                errorText: _categoryError,
                searchable: true,
                items: categories
                    .map((c) => AppDropdownItem(value: c.id, label: c.name))
                    .toList(),
                onChanged: (v) => setState(() {
                  _categoryId = v;
                  _categoryError = null;
                }),
              ),
              AppDropdown<String>(
                label: 'Unit',
                hint: 'Select unit',
                value: _unit,
                items: AppConstants.productUnits
                    .map((u) => AppDropdownItem(value: u.value, label: u.label))
                    .toList(),
                onChanged: (v) => setState(() => _unit = v),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final threeCol = constraints.maxWidth >= 520;
              final sellingField = AppTextField(
                controller: _sellingPrice,
                label: 'Selling Price (₹)',
                hint: '120',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) =>
                    AppValidators.positivePrice(v, label: 'Selling price'),
              );
              final offerField = AppTextField(
                controller: _offerPrice,
                label: 'Offer Price (₹)',
                hint: 'Optional',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) =>
                    AppValidators.offerPrice(v, _sellingPrice.text),
              );
              final qtyField = AppTextField(
                controller: _quantity,
                label: 'Available Quantity',
                hint: '10',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: AppValidators.nonNegativeQuantity,
              );
              if (threeCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: sellingField),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: offerField),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: qtyField),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: sellingField),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: offerField),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  qtyField,
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _description,
            label: 'Description',
            hint: 'Describe the product quality, weight, or origin',
            maxLines: 3,
            validator: (v) =>
                AppValidators.minLength(v, 5, label: 'Description'),
          ),
          const SizedBox(height: AppSpacing.xs),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            activeTrackColor: AppColors.primary,
            title: Text('Available for delivery', style: AppFonts.label),
            subtitle: Text(
              'Zero-quantity products are automatically marked out of stock.',
              style: AppFonts.hint,
            ),
            value: _isAvailable,
            onChanged: (v) => setState(() => _isAvailable = v),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.outlined,
                onPressed: () => Navigator.of(context).pop(),
              ),
              AppButton(
                label: widget.existingProduct == null
                    ? 'Add Product'
                    : 'Save Changes',
                onPressed: _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
