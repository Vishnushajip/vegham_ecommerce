import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/validators/app_validators.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../../services/storage/image_upload_service.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../repositories/product_repository.dart';
import '../viewmodels/products_viewmodel.dart';
import '../../../../core/errors/app_exception.dart';

class ProductFormPage extends ConsumerStatefulWidget {
  const ProductFormPage({super.key, this.existingProduct, this.productId});

  final ProductModel? existingProduct;
  final String? productId;

  @override
  ConsumerState<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends ConsumerState<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _sellingPrice;
  late final TextEditingController _offerPrice;
  late final TextEditingController _quantity;
  late final TextEditingController _description;

  ProductModel? _product;
  String? _categoryId;
  String? _unit;
  String? _categoryError;
  String? _unitError;
  Uint8List? _pickedBytes;
  bool _isAvailable = true;
  bool _isSaving = false;
  bool _isLoadingProduct = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _product = widget.existingProduct;
    if (_product == null && widget.productId != null) {
      final items = ref.read(shopProductsProvider).items;
      _product = items.where((p) => p.id == widget.productId).firstOrNull;
    }
    _name = TextEditingController();
    _sellingPrice = TextEditingController();
    _offerPrice = TextEditingController();
    _quantity = TextEditingController(text: '10');
    _description = TextEditingController();
    _unit = AppConstants.productUnits.first.value;

    if (_product != null) {
      _populateFromProduct(_product!);
    } else if (widget.productId != null) {
      _loadProductById(widget.productId!);
    }
  }

  void _populateFromProduct(ProductModel p) {
    _name.text = p.name;
    _sellingPrice.text = p.sellingPrice.toString();
    _offerPrice.text = p.offerPrice != null ? p.offerPrice.toString() : '';
    _quantity.text = p.availableQuantity.toString();
    _description.text = p.description;
    _categoryId = p.categoryId;
    _unit = p.unit;
    _isAvailable = p.isAvailable;
  }

  Future<void> _loadProductById(String id) async {
    setState(() {
      _isLoadingProduct = true;
      _loadError = null;
    });
    try {
      final loaded = await ref
          .read(productRepositoryProvider)
          .fetchProductById(id);
      if (!mounted) return;
      setState(() {
        _product = loaded;
        _populateFromProduct(loaded);
        _isLoadingProduct = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = AppException.describe(e);
        _isLoadingProduct = false;
      });
    }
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
      _unitError = _unit == null ? 'Select a unit' : null;
    });
    if (!validForm || _categoryId == null || _unit == null) {
      AppSnackbar.show(
        context,
        'Please fix the highlighted validation errors.',
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);
    final offerRaw = _offerPrice.text.trim();
    final qty = double.parse(_quantity.text.trim());
    final draft = ProductDraft(
      imageBytes: _pickedBytes,
      payload: {
        'name': _name.text.trim(),
        'categoryId': _categoryId,
        if (_product?.imagePath != null) 'imagePath': _product!.imagePath,
        'sellingPrice': double.parse(_sellingPrice.text.trim()),
        'offerPrice': offerRaw.isEmpty ? null : double.parse(offerRaw),
        'unit': _unit,
        'availableQuantity': qty,
        'description': _description.text.trim(),
        'isAvailable': qty > 0 && _isAvailable,
      },
    );

    try {
      await ref
          .read(shopProductsProvider.notifier)
          .saveProduct(existing: _product, draft: draft);
      if (mounted) {
        AppSnackbar.show(
          context,
          _product == null ? 'Product added.' : 'Product updated.',
          isSuccess: true,
        );
        context.go('/shop/products');
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = _product != null || widget.productId != null;
    if (_isLoadingProduct) {
      return const AppLoading(label: 'Loading product details...');
    }
    if (_loadError != null) {
      return AppError(
        message: _loadError!,
        onRetry: widget.productId != null
            ? () => _loadProductById(widget.productId!)
            : null,
      );
    }
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? [])
        .where((c) => c.type == 'PRODUCT' || c.type == 'BOTH')
        .toList();

    return SingleChildScrollView(
      child: AppContentContainer(
        maxWidth: 820,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TextButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => context.go('/shop/products'),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Products'),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: AppColors.textMuted,
                ),
                Text(
                  isEdit ? 'Edit Product' : 'Add Product',
                  style: AppFonts.note.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            AppPageHeader(
              title: isEdit ? 'Edit Product' : 'Add New Product',
              subtitle:
                  'Provide accurate pricing, stock, unit, and description.',
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.xlAll,
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.softShadow,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        AppCachedImage(
                          storagePath: _product?.imagePath,
                          memoryBytes: _pickedBytes,
                          width: 88,
                          height: 88,
                          placeholderIcon: Icons.shopping_bag_outlined,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Product Image', style: AppFonts.label),
                              const SizedBox(height: 4),
                              Text(
                                'JPEG, PNG or WebP (max 5 MB).',
                                style: AppFonts.hint,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              AppButton(
                                label:
                                    _pickedBytes == null &&
                                        _product?.imagePath == null
                                    ? 'Upload Image'
                                    : 'Replace Image',
                                variant: AppButtonVariant.outlined,
                                icon: Icons.upload_outlined,
                                height: 38,
                                onPressed: _isSaving ? null : _pickImage,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      controller: _name,
                      label: 'Product Name *',
                      hint: 'e.g. Organic Brown Rice',
                      validator: (v) =>
                          AppValidators.minLength(v, 2, label: 'Product name'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoCol = constraints.maxWidth >= 500;
                        final catField = AppDropdown<String>(
                          label: 'Category *',
                          hint: 'Select category',
                          value: _categoryId,
                          errorText: _categoryError,
                          searchable: true,
                          items: categories
                              .map(
                                (c) =>
                                    AppDropdownItem(value: c.id, label: c.name),
                              )
                              .toList(),
                          onChanged: (v) => setState(() {
                            _categoryId = v;
                            _categoryError = null;
                          }),
                        );
                        final unitField = AppDropdown<String>(
                          label: 'Unit *',
                          hint: 'Select unit',
                          value: _unit,
                          errorText: _unitError,
                          items: AppConstants.productUnits
                              .map(
                                (u) => AppDropdownItem(
                                  value: u.value,
                                  label: u.label,
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() {
                            _unit = v;
                            _unitError = null;
                          }),
                        );
                        if (!twoCol) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              catField,
                              const SizedBox(height: AppSpacing.md),
                              unitField,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: catField),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: unitField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final threeCol = constraints.maxWidth >= 520;
                        final sellingField = AppTextField(
                          controller: _sellingPrice,
                          label: 'Selling Price (₹) *',
                          hint: '120',
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (v) => AppValidators.positivePrice(
                            v,
                            label: 'Selling price',
                          ),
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
                          label: 'Available Quantity *',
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
                            const SizedBox(height: AppSpacing.md),
                            qtyField,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _description,
                      label: 'Description *',
                      hint: 'Describe the product quality, weight, or origin',
                      maxLines: 4,
                      validator: (v) =>
                          AppValidators.minLength(v, 5, label: 'Description'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: AppColors.primary,
                      title: Text(
                        'Available for delivery',
                        style: AppFonts.label,
                      ),
                      subtitle: Text(
                        'Zero-quantity products are automatically marked out of stock.',
                        style: AppFonts.hint,
                      ),
                      value: _isAvailable,
                      onChanged: (v) => setState(() => _isAvailable = v),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const Divider(height: 1),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        AppButton(
                          label: 'Cancel',
                          variant: AppButtonVariant.outlined,
                          onPressed: _isSaving
                              ? null
                              : () => context.go('/shop/products'),
                        ),
                        AppButton(
                          label: isEdit ? 'Save Changes' : 'Add Product',
                          icon: isEdit
                              ? Icons.save_outlined
                              : Icons.add_rounded,
                          isLoading: _isSaving,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
