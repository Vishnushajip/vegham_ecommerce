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
import '../../../core/widgets/layouts/app_shell_navigation.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../services/location/location_service.dart';
import '../../../services/storage/image_upload_service.dart';
import '../../admin/shops/repositories/shop_repository.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../shared/repositories/category_repository.dart';
import '../../../core/widgets/layouts/app_insight_widgets.dart';
import '../../../core/errors/app_exception.dart';

import '../../../core/widgets/icons/app_icon.dart';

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
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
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
        _gpsError = 'Capture the shop location before submitting.';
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
        'photographPath': ?photoPath,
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
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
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
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    final hasLocation = _latitude != null && _longitude != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppMobileTopBar(
        title: 'Register your shop',
        subtitle: 'Vegham Partner',
        trailing: AppProfileMenuButton(
          profile: AppProfileInfo(
            name: user?.name ?? 'Shop owner',
            email: user?.email ?? '',
            roleLabel: 'Shop Owner',
            phone: user?.mobileNumber,
          ),
          compact: true,
          onLogout: () => ref.read(authProvider.notifier).logout(),
        ),
      ),
      body: SingleChildScrollView(
        child: AppContentContainer(
          maxWidth: 680 + AppSpacing.lg * 2,
          child: AppFadeIn(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppPageHeader(
                    title: 'Register your shop',
                    subtitle:
                        'An admin reviews every new shop before it goes live.',
                    icon: AppIcons.shop,
                  ),
                  SizedBox(height: gap + AppSpacing.xs),
                  AppSectionCard(
                    title: 'Shop',
                    icon: AppIcons.shopLocation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _PhotoPicker(
                          bytes: _imageBytes,
                          onPick: _submitting ? null : _pickPhoto,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _shopName,
                          label: 'Shop name',
                          hint: 'e.g. Malabar Fresh Mart',
                          validator: (v) =>
                              AppValidators.minLength(v, 2, label: 'Shop name'),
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
                            label: 'Delivery zone',
                            hint: 'Choose zone',
                            value: _deliveryZone,
                            items: [
                              for (final z in AppConstants.deliveryZones)
                                AppDropdownItem(value: z, label: z),
                            ],
                            onChanged: (v) => setState(() => _deliveryZone = v),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: gap),
                  AppSectionCard(
                    title: 'Contact',
                    icon: AppIcons.phone,
                    tone: AppTone.sky,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          controller: _ownerName,
                          label: 'Owner name',
                          validator: (v) => AppValidators.minLength(
                            v,
                            2,
                            label: 'Owner name',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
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
                            hint: 'owner@example.com',
                            keyboardType: TextInputType.emailAddress,
                            validator: AppValidators.email,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: gap),
                  AppSectionCard(
                    title: 'Location',
                    icon: AppIcons.location,
                    tone: AppTone.amber,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppTextField(
                          controller: _address,
                          label: 'Address',
                          hint: 'Street, area and landmark',
                          maxLines: 3,
                          validator: (v) =>
                              AppValidators.minLength(v, 5, label: 'Address'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _LocationRow(
                          hasLocation: hasLocation,
                          coordinates: hasLocation
                              ? '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}'
                              : null,
                          error: _gpsError,
                          capturing: _capturingGps,
                          onCapture: _submitting ? null : _captureLocation,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: gap + AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppButton(
                      label: 'Submit for review',
                      isLoading: _submitting,
                      expandOnMobile: true,
                      onPressed: _submit,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.bytes, required this.onPick});

  final Uint8List? bytes;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPick,
      borderRadius: AppRadius.mdAll,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.mdAll,
            child: Container(
              width: 72,
              height: 72,
              color: AppColors.surfaceMuted,
              child: bytes == null
                  ? const AppIcon(AppIcons.camera, color: AppColors.icon)
                  : Image.memory(bytes!, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Shop photo', style: AppFonts.label),
                const SizedBox(height: 2),
                Text(
                  'Optional. A clear photo of the storefront.',
                  style: AppFonts.hint,
                ),
                const SizedBox(height: 6),
                Text(
                  bytes == null ? 'Upload photo' : 'Replace photo',
                  style: AppFonts.label.copyWith(color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  const _LocationRow({
    required this.hasLocation,
    required this.coordinates,
    required this.error,
    required this.capturing,
    required this.onCapture,
  });

  final bool hasLocation;
  final String? coordinates;
  final String? error;
  final bool capturing;
  final VoidCallback? onCapture;

  @override
  Widget build(BuildContext context) {
    final borderColor = error != null
        ? AppColors.error
        : hasLocation
        ? AppColors.success
        : AppColors.border;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: hasLocation
                  ? AppColors.successSurface
                  : AppColors.surfaceMuted,
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(
              hasLocation ? AppIcons.check : AppIcons.myLocation,
              size: 20,
              color: hasLocation ? AppColors.success : AppColors.icon,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasLocation ? 'Location captured' : 'Shop location',
                  style: AppFonts.label,
                ),
                Text(
                  error ?? coordinates ?? 'Use this device while at the shop.',
                  style: AppFonts.hint.copyWith(
                    color: error != null ? AppColors.error : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppButton(
            label: hasLocation ? 'Update' : 'Capture',
            variant: AppButtonVariant.outlined,
            height: 38,
            isLoading: capturing,
            onPressed: onCapture,
          ),
        ],
      ),
    );
  }
}
