import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/validators/app_validators.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../services/location/location_service.dart';
import '../models/domain_models.dart';
import '../repositories/category_repository.dart';

class ShopFormDialog extends ConsumerStatefulWidget {
  const ShopFormDialog({
    super.key,
    this.existingShop,
    this.allowCategoryChange = true,
  });

  final ShopModel? existingShop;
  final bool allowCategoryChange;

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    ShopModel? existingShop,
    bool allowCategoryChange = true,
    String? title,
    String? subtitle,
  }) {
    return AppDialog.show<Map<String, dynamic>>(
      context: context,
      title: title ?? (existingShop == null ? 'Add shop' : 'Edit shop'),
      subtitle:
          subtitle ??
          (existingShop == null
              ? 'Create a shop on behalf of its owner.'
              : 'Update the shop profile customers and admins see.'),
      icon: existingShop == null ? AppIcons.shop : AppIcons.edit,
      maxWidth: AppBreakpoints.formMaxWidth,
      child: ShopFormDialog(
        existingShop: existingShop,
        allowCategoryChange: allowCategoryChange,
      ),
    );
  }

  @override
  ConsumerState<ShopFormDialog> createState() => _ShopFormDialogState();
}

class _ShopFormDialogState extends ConsumerState<ShopFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ownerName;
  late final TextEditingController _shopName;
  late final TextEditingController _mobile;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _lat;
  late final TextEditingController _lng;

  String? _categoryId;
  String? _deliveryZone;
  String? _categoryError;
  String? _locationError;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    final s = widget.existingShop;
    _ownerName = TextEditingController(text: s?.ownerName ?? '');
    _shopName = TextEditingController(text: s?.shopName ?? '');
    _mobile = TextEditingController(text: s?.mobileNumber ?? '');
    _email = TextEditingController(text: s?.email ?? '');
    _address = TextEditingController(text: s?.address ?? '');
    _lat = TextEditingController(
      text: s != null ? s.latitude.toString() : '11.2588',
    );
    _lng = TextEditingController(
      text: s != null ? s.longitude.toString() : '75.7804',
    );
    _categoryId = s?.categoryId;
    _deliveryZone = s?.deliveryZone ?? AppConstants.deliveryZones.first;
  }

  @override
  void dispose() {
    _ownerName.dispose();
    _shopName.dispose();
    _mobile.dispose();
    _email.dispose();
    _address.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final point = await ref
          .read(locationServiceProvider)
          .getCurrentLocation();
      if (!mounted) return;
      setState(() {
        _lat.text = point.latitude.toStringAsFixed(6);
        _lng.text = point.longitude.toStringAsFixed(6);
      });
    } catch (e) {
      if (mounted) setState(() => _locationError = AppException.describe(e));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _submit() {
    final validForm = _formKey.currentState!.validate();
    setState(() {
      _categoryError = _categoryId == null ? 'Select a category' : null;
    });
    if (!validForm || _categoryId == null) return;

    Navigator.of(context).pop({
      'ownerName': _ownerName.text.trim(),
      'shopName': _shopName.text.trim(),
      'mobileNumber': _mobile.text.replaceAll(RegExp(r'[\s-]'), '').trim(),
      'email': _email.text.trim().toLowerCase(),
      if (widget.allowCategoryChange) 'categoryId': _categoryId,
      'address': _address.text.trim(),
      'deliveryZone': _deliveryZone,
      'latitude': double.parse(_lat.text.trim()),
      'longitude': double.parse(_lng.text.trim()),
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = (categoriesAsync.valueOrNull ?? [])
        .where((c) => c.type == 'SHOP' || c.type == 'BOTH')
        .toList();

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FormSectionLabel(label: 'Shop & owner'),
          AppFieldPair(
            first: AppTextField(
              controller: _shopName,
              label: 'Shop name',
              hint: 'e.g. FreshMart Express',
              prefixIcon: AppIcons.shop,
              validator: (v) =>
                  AppValidators.minLength(v, 2, label: 'Shop name'),
            ),
            second: AppTextField(
              controller: _ownerName,
              label: 'Owner name',
              hint: 'Owner full name',
              prefixIcon: AppIcons.user,
              validator: (v) =>
                  AppValidators.minLength(v, 2, label: 'Owner name'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppFieldPair(
            first: AppTextField(
              controller: _mobile,
              label: 'Shop phone',
              hint: '+919876543210',
              prefixIcon: AppIcons.phone,
              keyboardType: TextInputType.phone,
              validator: AppValidators.phone,
            ),
            second: AppTextField(
              controller: _email,
              label: 'Shop email',
              hint: 'shop@example.com',
              prefixIcon: AppIcons.mail,
              keyboardType: TextInputType.emailAddress,
              validator: AppValidators.email,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppFieldPair(
            first: AppDropdown<String>(
              label: 'Category',
              hint: 'Choose category',
              value: _categoryId,
              errorText: _categoryError,
              searchable: true,
              enabled: widget.allowCategoryChange,
              maxWidth: double.infinity,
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
              label: 'Delivery zone',
              hint: 'Choose zone',
              value: _deliveryZone,
              maxWidth: double.infinity,
              items: [
                for (final z in AppConstants.deliveryZones)
                  AppDropdownItem(value: z, label: z),
              ],
              onChanged: (v) => setState(() => _deliveryZone = v),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const _FormSectionLabel(label: 'Address & location'),
          AppTextField(
            controller: _address,
            label: 'Address',
            hint: 'Street, area, landmark, city',
            prefixIcon: AppIcons.location,
            maxLines: 2,
            validator: (v) => AppValidators.minLength(v, 5, label: 'Address'),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppFieldPair(
            stackBelow: 280,
            first: AppTextField(
              controller: _lat,
              label: 'Latitude',
              validator: AppValidators.latitude,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
            ),
            second: AppTextField(
              controller: _lng,
              label: 'Longitude',
              validator: AppValidators.longitude,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: _locating ? 'Finding location…' : 'Use current location',
              icon: AppIcons.myLocation,
              variant: AppButtonVariant.ghost,
              height: 40,
              isLoading: _locating,
              onPressed: _locating ? null : _useCurrentLocation,
            ),
          ),
          if (_locationError != null) ...[
            const SizedBox(height: 4),
            Text(
              _locationError!,
              style: AppFonts.hint.copyWith(color: AppColors.error),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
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
                label: widget.existingShop == null
                    ? 'Add shop'
                    : 'Save changes',
                icon: AppIcons.check,
                onPressed: _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormSectionLabel extends StatelessWidget {
  const _FormSectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(label.toUpperCase(), style: AppFonts.overline),
    );
  }
}
