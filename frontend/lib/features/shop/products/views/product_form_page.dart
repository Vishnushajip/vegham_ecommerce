import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/validators/app_validators.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/motion/app_fade_in.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../../services/storage/image_upload_service.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/repositories/category_repository.dart';
import '../../../../core/widgets/layouts/app_insight_widgets.dart';
import '../repositories/product_repository.dart';
import '../viewmodels/products_viewmodel.dart';

import '../../../../core/widgets/icons/app_icon.dart';

class ProductFormPage extends ConsumerStatefulWidget {
  const ProductFormPage({super.key, this.existingProduct, this.productId});

  final ProductModel? existingProduct;
  final String? productId;

  @override
  ConsumerState<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends ConsumerState<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _sellingPrice = TextEditingController();
  final _offerPrice = TextEditingController();
  final _quantity = TextEditingController(text: '10');
  final _description = TextEditingController();

  ProductModel? _product;
  String? _categoryId;
  String? _unit = AppConstants.productUnits.first.value;
  String? _categoryError;
  String? _unitError;
  Uint8List? _pickedBytes;
  bool _isAvailable = true;
  bool _isSaving = false;
  bool _isLoadingProduct = false;
  String? _loadError;
  String _savedSnapshot = '';

  bool get _isEdit => _product != null || widget.productId != null;

  String get _snapshot => [
    _name.text,
    _sellingPrice.text,
    _offerPrice.text,
    _quantity.text,
    _description.text,
    _categoryId,
    _unit,
    _isAvailable,
    _pickedBytes?.length,
  ].join('|');

  bool get _isDirty => _snapshot != _savedSnapshot;

  @override
  void initState() {
    super.initState();
    _product = widget.existingProduct;
    if (_product == null && widget.productId != null) {
      _product = ref
          .read(shopProductsProvider)
          .items
          .where((p) => p.id == widget.productId)
          .firstOrNull;
    }
    if (_product != null) {
      _populate(_product!);
    } else if (widget.productId != null) {
      _loadProductById(widget.productId!);
    }
    _savedSnapshot = _snapshot;
    for (final c in [
      _name,
      _sellingPrice,
      _offerPrice,
      _quantity,
      _description,
    ]) {
      c.addListener(_onEdited);
    }
  }

  void _onEdited() => setState(() {});

  void _populate(ProductModel p) {
    _name.text = p.name;
    _sellingPrice.text = AppFormatters.quantity(p.sellingPrice);
    _offerPrice.text = p.offerPrice != null
        ? AppFormatters.quantity(p.offerPrice!)
        : '';
    _quantity.text = AppFormatters.quantity(p.availableQuantity);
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
        _populate(loaded);
        _savedSnapshot = _snapshot;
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
    for (final c in [
      _name,
      _sellingPrice,
      _offerPrice,
      _quantity,
      _description,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ref.read(imageUploadServiceProvider).pickImage();
      if (picked != null && mounted) {
        setState(() => _pickedBytes = picked.bytes);
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    }
  }

  Future<bool> _confirmDiscard() async {
    if (!_isDirty || _isSaving) return !_isSaving;
    return AppConfirmationDialog.show(
      context: context,
      title: 'Discard changes?',
      message: 'Your edits to this product have not been saved.',
      confirmLabel: 'Discard',
      cancelLabel: 'Keep editing',
      isDestructive: true,
      icon: AppIcons.lock,
    );
  }

  Future<void> _leave() async {
    if (await _confirmDiscard() && mounted) context.go('/shop/products');
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final validForm = _formKey.currentState!.validate();
    setState(() {
      _categoryError = _categoryId == null ? 'Choose a category' : null;
      _unitError = _unit == null ? 'Choose a unit' : null;
    });
    if (!validForm || _categoryId == null || _unit == null) {
      AppSnackbar.show(context, 'Check the highlighted fields.', isError: true);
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
      if (!mounted) return;
      _savedSnapshot = _snapshot;
      AppSnackbar.show(
        context,
        _product == null ? 'Product added.' : 'Changes saved.',
        isSuccess: true,
      );
      context.go('/shop/products');
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String? get _discountLabel {
    final selling = double.tryParse(_sellingPrice.text.trim());
    final offer = double.tryParse(_offerPrice.text.trim());
    if (selling == null || offer == null || selling <= 0 || offer >= selling) {
      return null;
    }
    final percent = ((selling - offer) / selling * 100).round();
    return 'Customers save ${AppFormatters.price(selling - offer)} ($percent% off)';
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingProduct) {
      return const AppLoading(label: 'Loading product');
    }
    if (_loadError != null) {
      return AppError(
        message: _loadError!,
        onRetry: widget.productId != null
            ? () => _loadProductById(widget.productId!)
            : null,
      );
    }
    final isMobile = AppBreakpoints.isMobile(context);
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? [])
        .where((c) => c.type == 'PRODUCT' || c.type == 'BOTH')
        .toList();

    final actions = Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      alignment: WrapAlignment.end,
      children: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.outlined,
          onPressed: _isSaving ? null : _leave,
        ),
        AppButton(
          label: _isEdit ? 'Save changes' : 'Add product',
          icon: _isEdit ? AppIcons.check : AppIcons.add,
          isLoading: _isSaving,
          onPressed: _submit,
        ),
      ],
    );

    final details = AppSectionCard(
      title: 'Details',
      icon: AppIcons.products,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            label: 'Product name',
            hint: 'e.g. Kerala Matta Rice',
            validator: (v) =>
                AppValidators.minLength(v, 2, label: 'Product name'),
          ),
          const SizedBox(height: AppSpacing.md),
          AppFieldPair(
            first: AppDropdown<String>(
              label: 'Category',
              hint: 'Choose category',
              value: _categoryId,
              errorText: _categoryError,
              searchable: true,
              items: [
                for (final c in categories)
                  AppDropdownItem(value: c.id, label: c.name),
              ],
              onChanged: (v) => setState(() {
                _categoryId = v;
                _categoryError = null;
              }),
            ),
            second: AppDropdown<String>(
              label: 'Sold by',
              hint: 'Choose unit',
              value: _unit,
              errorText: _unitError,
              items: [
                for (final u in AppConstants.productUnits)
                  AppDropdownItem(value: u.value, label: u.label),
              ],
              onChanged: (v) => setState(() {
                _unit = v;
                _unitError = null;
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _description,
            label: 'Description',
            hint: 'Quality, weight, origin or anything customers should know',
            maxLines: 4,
            validator: (v) =>
                AppValidators.minLength(v, 5, label: 'Description'),
          ),
        ],
      ),
    );

    final discount = _discountLabel;
    final pricing = AppSectionCard(
      title: 'Price and stock',
      icon: AppIcons.offer,
      tone: AppTone.amber,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldPair(
            first: AppTextField(
              controller: _sellingPrice,
              label: 'Selling price (₹)',
              hint: '120',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) =>
                  AppValidators.positivePrice(v, label: 'Selling price'),
            ),
            second: AppTextField(
              controller: _offerPrice,
              label: 'Offer price (₹, optional)',
              hint: 'Leave blank for no offer',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (v) => AppValidators.offerPrice(v, _sellingPrice.text),
            ),
          ),
          if (discount != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                const AppIcon(
                  AppIcons.offer,
                  size: 15,
                  color: AppColors.success,
                ),
                const SizedBox(width: 6),
                Text(
                  discount,
                  style: AppFonts.hint.copyWith(color: AppColors.success),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppFieldPair(
            first: AppTextField(
              controller: _quantity,
              label: 'Quantity in stock',
              hint: '10',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: AppValidators.nonNegativeQuantity,
            ),
            second: const SizedBox.shrink(),
          ),
        ],
      ),
    );

    final hasImage = _pickedBytes != null || _product?.imagePath != null;
    final photo = AppSectionCard(
      title: 'Photo',
      icon: AppIcons.image,
      tone: AppTone.sky,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: AppColors.surfaceMuted,
            borderRadius: AppRadius.lgAll,
            child: InkWell(
              borderRadius: AppRadius.lgAll,
              onTap: _isSaving ? null : _pickImage,
              child: LayoutBuilder(
                builder: (context, constraints) => AspectRatio(
                  aspectRatio: constraints.maxWidth > 400
                      ? 16 / 9
                      : (isMobile ? 16 / 10 : 1),
                  child: hasImage
                      ? ClipRRect(
                          borderRadius: AppRadius.lgAll,
                          child: AppCachedImage(
                            storagePath: _product?.imagePath,
                            memoryBytes: _pickedBytes,
                            placeholderIcon: AppIcons.purchases,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const AppIcon(
                              AppIcons.addImage,
                              size: 34,
                              color: AppColors.primary,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text('Add a photo', style: AppFonts.label),
                            const SizedBox(height: 2),
                            Text(
                              'JPEG, PNG or WebP, up to 5 MB',
                              style: AppFonts.hint,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
          if (hasImage) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Replace photo',
              icon: AppIcons.upload,
              variant: AppButtonVariant.outlined,
              height: 38,
              onPressed: _isSaving ? null : _pickImage,
            ),
          ],
        ],
      ),
    );

    final visibility = AppSectionCard(
      title: 'Visibility',
      icon: AppIcons.visible,
      tone: AppTone.violet,
      child: _AvailabilityRow(
        value: _isAvailable,
        onChanged: (v) => setState(() => _isAvailable = v),
      ),
    );

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: AppContentContainer(
            innerMaxWidth: 1100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    AppIconButton(
                      icon: AppIcons.back,
                      tooltip: 'Back to products',
                      onPressed: _isSaving ? null : _leave,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _isEdit ? 'Edit product' : 'Add product',
                        style: AppFonts.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!isMobile) actions,
                  ],
                ),
                SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
                AppFadeIn(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = AppSpacing.md;
                      if (constraints.maxWidth >= 860) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  details,
                                  const SizedBox(height: gap),
                                  pricing,
                                ],
                              ),
                            ),
                            const SizedBox(width: gap),
                            SizedBox(
                              width: 320,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  photo,
                                  const SizedBox(height: gap),
                                  visibility,
                                ],
                              ),
                            ),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          photo,
                          const SizedBox(height: AppSpacing.sm),
                          details,
                          const SizedBox(height: AppSpacing.sm),
                          pricing,
                          const SizedBox(height: AppSpacing.sm),
                          visibility,
                        ],
                      );
                    },
                  ),
                ),
                if (isMobile) ...[
                  const SizedBox(height: AppSpacing.md),
                  actions,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AvailabilityRow extends StatelessWidget {
  const _AvailabilityRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value ? 'Shown to customers' : 'Hidden from customers',
                style: AppFonts.label,
              ),
              const SizedBox(height: 2),
              Text(
                'Products with no stock are hidden automatically.',
                style: AppFonts.hint,
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          activeThumbColor: AppColors.surface,
          activeTrackColor: AppColors.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
