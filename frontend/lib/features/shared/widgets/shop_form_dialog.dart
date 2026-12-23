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

class ShopFormDialog extends ConsumerStatefulWidget {
  const ShopFormDialog({super.key, this.existingShop});

  final ShopModel? existingShop;

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    ShopModel? existingShop,
  }) {
    return AppDialog.show<Map<String, dynamic>>(
      context: context,
      title: existingShop == null ? 'Add shop' : 'Edit shop',
      maxWidth: AppBreakpoints.formMaxWidth,
      child: ShopFormDialog(existingShop: existingShop),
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

  Future<void> _submit() async {
    final validForm = _formKey.currentState!.validate();
    if (_categoryId == null) {
      setState(() => _categoryError = 'Select a category');
    } else {
      setState(() => _categoryError = null);
    }
    if (!validForm || _categoryId == null) return;

    Navigator.of(context).pop({
      'ownerName': _ownerName.text.trim(),
      'shopName': _shopName.text.trim(),
      'mobileNumber': _mobile.text.replaceAll(RegExp(r'[\s-]'), '').trim(),
      'email': _email.text.trim().toLowerCase(),
      'categoryId': _categoryId,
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
          AppTextField(
            controller: _shopName,
            label: 'Shop name',
            hint: 'e.g. FreshMart Express',
            validator: (v) => AppValidators.minLength(v, 2, label: 'Shop name'),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _ownerName,
            label: 'Owner name',
            hint: 'Owner full name',
            validator: (v) =>
                AppValidators.minLength(v, 2, label: 'Owner name'),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppFieldPair(
            first: AppTextField(
              controller: _mobile,
              label: 'Mobile number',
              hint: '+919876543210',
              keyboardType: TextInputType.phone,
              validator: AppValidators.phone,
            ),
            second: AppTextField(
              controller: _email,
              label: 'Email',
              hint: 'shop@example.com',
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
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _address,
            label: 'Address',
            hint: 'Street, area, landmark, city',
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
                onPressed: _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RejectReasonDialog extends StatefulWidget {
  const RejectReasonDialog({super.key, required this.shopName});

  final String shopName;

  static Future<String?> show(BuildContext context, String shopName) {
    return AppDialog.show<String>(
      context: context,
      title: 'Reject shop',
      maxWidth: 460,
      child: RejectReasonDialog(shopName: shopName),
    );
  }

  @override
  State<RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<RejectReasonDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'The owner of ${widget.shopName} will see this reason.',
          style: AppFonts.note.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _reason,
          label: 'Reason (optional)',
          hint: 'e.g. Storefront photo is unclear',
          maxLines: 3,
        ),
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
              label: 'Reject',
              variant: AppButtonVariant.danger,
              onPressed: () => Navigator.of(context).pop(_reason.text.trim()),
            ),
          ],
        ),
      ],
    );
  }
}
