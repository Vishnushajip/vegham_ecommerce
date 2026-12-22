import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/validators/app_validators.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../services/location/location_service.dart';
import '../../../services/storage/image_upload_service.dart';
import '../../admin/shops/repositories/shop_repository.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../shared/repositories/category_repository.dart';
import '../../../core/errors/app_exception.dart';

class ShopRegistrationView extends ConsumerStatefulWidget {
  const ShopRegistrationView({super.key});

  @override
  ConsumerState<ShopRegistrationView> createState() =>
      _ShopRegistrationViewState();
}

class _ShopRegistrationViewState extends ConsumerState<ShopRegistrationView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ownerName;
  final _shopName = TextEditingController();
  late final TextEditingController _mobile;
  late final TextEditingController _email;
  final _address = TextEditingController();

  String? _categoryId;
  String? _deliveryZone = AppConstants.deliveryZones.first;
  String? _categoryError;
  Uint8List? _imageBytes;
  String? _uploadedPhotoPath;
  double? _latitude;
  double? _longitude;
  String? _gpsError;
  bool _capturingGps = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _ownerName = TextEditingController(text: user?.name ?? '');
    _mobile = TextEditingController(text: user?.mobileNumber ?? '');
    _email = TextEditingController(text: user?.email ?? '');
  }

  @override
  void dispose() {
    _ownerName.dispose();
    _shopName.dispose();
    _mobile.dispose();
    _email.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await ref.read(imageUploadServiceProvider).pickImage();
      if (picked != null && mounted) {
        setState(() {
          _imageBytes = picked.bytes;
          _uploadedPhotoPath = null;
        });
      }
    } catch (e) {
      if (mounted)
        AppSnackbar.show(context, AppException.describe(e), isError: true);
    }
  }

  Future<void> _captureLocation() async {
    setState(() {
      _capturingGps = true;
      _gpsError = null;
    });
    try {
      final point = await ref
          .read(locationServiceProvider)
          .getCurrentLocation();
      if (mounted) {
        setState(() {
          _latitude = point.latitude;
          _longitude = point.longitude;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _gpsError = AppException.describe(e));
    } finally {
      if (mounted) setState(() => _capturingGps = false);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final validForm = _formKey.currentState!.validate();
    setState(() {
      _categoryError = _categoryId == null ? 'Select a shop category' : null;
      if (_latitude == null || _longitude == null) {
        _gpsError = 'Capture GPS location before submitting.';
      }
    });
    if (!validForm ||
        _categoryId == null ||
        _latitude == null ||
        _longitude == null) {
      return;
    }

    setState(() => _submitting = true);
    try {
      if (_imageBytes != null && _uploadedPhotoPath == null) {
        _uploadedPhotoPath = await ref
            .read(imageUploadServiceProvider)
            .uploadImage(folder: 'shops', bytes: _imageBytes!);
      }
      final photoPath = _uploadedPhotoPath;

      final created = await ref.read(shopRepositoryProvider).registerShop({
        'ownerName': _ownerName.text.trim(),
        'shopName': _shopName.text.trim(),
        'mobileNumber': _mobile.text.replaceAll(RegExp(r'[\s-]'), '').trim(),
        'email': _email.text.trim().toLowerCase(),
        'categoryId': _categoryId,
        'address': _address.text.trim(),
        'deliveryZone': _deliveryZone,
        if (photoPath != null) 'photographPath': photoPath,
        'latitude': _latitude,
        'longitude': _longitude,
      });

      if (mounted) {
        ref.read(authProvider.notifier).setShop(created);
        AppSnackbar.show(
          context,
          'Shop submitted for approval.',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted)
        AppSnackbar.show(context, AppException.describe(e), isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = (ref.watch(categoriesProvider).valueOrNull ?? [])
        .where((c) => c.type == 'SHOP' || c.type == 'BOTH')
        .toList();

    final user = ref.watch(authProvider).user;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Register Your Shop'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppProfileMenuButton(
              name: user?.name ?? 'Shop Owner',
              email: user?.email ?? '',
              roleLabel: 'Shop Owner',
              subtitle: 'New Registration',
              compact: true,
              onLogout: () => ref.read(authProvider.notifier).logout(),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: AppContentContainer(
          maxWidth: AppBreakpoints.formMaxWidth,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Shop Details', style: AppFonts.sectionTitle),
                    const SizedBox(height: 4),
                    Text(
                      'Your shop will remain pending until reviewed and approved by an administrator.',
                      style: AppFonts.note,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Shop Photograph', style: AppFonts.label),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        AppCachedImage(
                          memoryBytes: _imageBytes,
                          width: 96,
                          height: 96,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: AppButton(
                              label: _imageBytes == null
                                  ? 'Upload Photo'
                                  : 'Change Photo',
                              variant: AppButtonVariant.outlined,
                              icon: Icons.photo_camera_outlined,
                              onPressed: _submitting ? null : _pickPhoto,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _shopName,
                      label: 'Shop Name',
                      hint: 'Enter your shop name',
                      validator: (v) =>
                          AppValidators.minLength(v, 2, label: 'Shop name'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _ownerName,
                      label: 'Owner Name',
                      hint: 'Enter owner name',
                      validator: (v) =>
                          AppValidators.minLength(v, 2, label: 'Owner name'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoCol = constraints.maxWidth >= 500;
                        final mobileField = AppTextField(
                          controller: _mobile,
                          label: 'Mobile Number',
                          hint: '+919876543210',
                          keyboardType: TextInputType.phone,
                          validator: AppValidators.phone,
                        );
                        final emailField = AppTextField(
                          controller: _email,
                          label: 'Email Address',
                          hint: 'owner@example.com',
                          keyboardType: TextInputType.emailAddress,
                          validator: AppValidators.email,
                        );
                        if (!twoCol) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              mobileField,
                              const SizedBox(height: AppSpacing.md),
                              emailField,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: mobileField),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: emailField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        AppDropdown<String>(
                          label: 'Shop Category',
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
                        ),
                        AppDropdown<String>(
                          label: 'Delivery Zone',
                          hint: 'Select Zone 1–6',
                          value: _deliveryZone,
                          items: AppConstants.deliveryZones
                              .map((z) => AppDropdownItem(value: z, label: z))
                              .toList(),
                          onChanged: (v) => setState(() => _deliveryZone = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _address,
                      label: 'Shop Address',
                      hint: 'Full street address and landmark',
                      maxLines: 3,
                      validator: (v) =>
                          AppValidators.minLength(v, 5, label: 'Address'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('GPS Location', style: AppFonts.label),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppButton(
                          label: _latitude == null
                              ? 'Capture GPS Location'
                              : 'Recapture Location',
                          variant: AppButtonVariant.outlined,
                          icon: Icons.my_location_rounded,
                          isLoading: _capturingGps,
                          onPressed: _submitting ? null : _captureLocation,
                        ),
                        if (_latitude != null && _longitude != null)
                          Text(
                            '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                            style: AppFonts.note.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    if (_gpsError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _gpsError!,
                        style: AppFonts.hint.copyWith(color: AppColors.error),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Align(
                      alignment: Alignment.centerRight,
                      child: AppButton(
                        label: 'Submit Registration',
                        isLoading: _submitting,
                        expandOnMobile: true,
                        onPressed: _submit,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
