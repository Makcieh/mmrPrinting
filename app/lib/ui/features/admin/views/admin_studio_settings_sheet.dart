import 'package:flutter/material.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../data/services/design_file_picker.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';

/// Admin-only Studio Settings & Production Security modal sheet:
/// 1. Live GCash account name, number, real GCash QR photo, Apokon address & hours
/// 2. Change Admin Studio password (PBKDF2-SHA256 in Cloudflare D1)
/// 3. Clear seeded sample demo accounts & orders before public launch
Future<void> showAdminStudioSettingsSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (ctx) => const _AdminStudioSettingsSheetBody(),
  );
}

class _AdminStudioSettingsSheetBody extends StatefulWidget {
  const _AdminStudioSettingsSheetBody();

  @override
  State<_AdminStudioSettingsSheetBody> createState() =>
      _AdminStudioSettingsSheetBodyState();
}

class _AdminStudioSettingsSheetBodyState
    extends State<_AdminStudioSettingsSheetBody> {
  late final TextEditingController _addressController;
  late final TextEditingController _hoursController;
  late final TextEditingController _phoneController;
  late final TextEditingController _gcashNameController;
  late final TextEditingController _gcashNumberController;
  late final TextEditingController _socialHandleController;
  late final TextEditingController _facebookController;
  late final TextEditingController _instagramController;
  late final TextEditingController _tiktokController;
  late final TextEditingController _messengerController;
  final _currentPassController = TextEditingController();
  final _newPassController = TextEditingController();

  bool _initialized = false;
  bool _savingConfig = false;
  bool _uploadingQr = false;
  bool _updatingPassword = false;
  bool _resettingDemo = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final cfg = MmrScope.of(context).studioConfig;
      _addressController = TextEditingController(text: cfg.studioAddress);
      _hoursController = TextEditingController(text: cfg.studioHours);
      _phoneController = TextEditingController(text: cfg.contactPhone);
      _gcashNameController = TextEditingController(text: cfg.gcashAccountName);
      _gcashNumberController = TextEditingController(text: cfg.gcashNumber);
      _socialHandleController = TextEditingController(text: cfg.socialHandle);
      _facebookController = TextEditingController(text: cfg.facebookUrl);
      _instagramController = TextEditingController(text: cfg.instagramUrl);
      _tiktokController = TextEditingController(text: cfg.tiktokUrl);
      _messengerController = TextEditingController(text: cfg.messengerUrl);
      _initialized = true;
    }
  }

  @override
  void dispose() {
    if (_initialized) {
      _addressController.dispose();
      _hoursController.dispose();
      _phoneController.dispose();
      _gcashNameController.dispose();
      _gcashNumberController.dispose();
      _socialHandleController.dispose();
      _facebookController.dispose();
      _instagramController.dispose();
      _tiktokController.dispose();
      _messengerController.dispose();
    }
    _currentPassController.dispose();
    _newPassController.dispose();
    super.dispose();
  }

  Future<void> _saveStudioConfig(MmrStore store) async {
    setState(() => _savingConfig = true);
    try {
      final err = await store.updateStudioConfig(
        store.studioConfig.copyWith(
          studioAddress: _addressController.text.trim(),
          studioHours: _hoursController.text.trim(),
          contactPhone: _phoneController.text.trim(),
          gcashAccountName: _gcashNameController.text.trim(),
          gcashNumber: _gcashNumberController.text.trim(),
          socialHandle: _socialHandleController.text.trim(),
          facebookUrl: _facebookController.text.trim(),
          instagramUrl: _instagramController.text.trim(),
          tiktokUrl: _tiktokController.text.trim(),
          messengerUrl: _messengerController.text.trim(),
        ),
      );
      if (!mounted) return;
      showAppToast(
        context,
        err ?? 'Studio details, GCash & Social Media links updated live!',
      );
    } finally {
      if (mounted) setState(() => _savingConfig = false);
    }
  }

  Future<void> _uploadGcashQr(MmrStore store) async {
    final picked = await DesignFilePicker.pickDesignFile(
      accept: '.png,.jpg,.jpeg,.webp',
    );
    if (picked == null || !mounted) return;
    setState(() => _uploadingQr = true);
    try {
      final err = await store.uploadGcashQrImage(
        bytes: picked.bytes,
        fileName: picked.name,
        contentType: picked.mimeType,
      );
      if (!mounted) return;
      showAppToast(
        context,
        err ?? 'Uploaded live GCash QR (${picked.name})!',
      );
    } finally {
      if (mounted) setState(() => _uploadingQr = false);
    }
  }

  Future<void> _changePassword(MmrStore store) async {
    final current = _currentPassController.text;
    final next = _newPassController.text;
    if (current.isEmpty || next.length < 8) {
      showAppToast(
        context,
        'Enter your current password and a new password (8+ chars).',
      );
      return;
    }
    setState(() => _updatingPassword = true);
    try {
      final err = await store.changePassword(
        currentPassword: current,
        newPassword: next,
      );
      if (!mounted) return;
      if (err == null) {
        _currentPassController.clear();
        _newPassController.clear();
        showAppToast(context, 'Admin password updated securely!');
      } else {
        showAppToast(context, err);
      }
    } finally {
      if (mounted) setState(() => _updatingPassword = false);
    }
  }

  Future<void> _confirmResetDemoData(MmrStore store) async {
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.cleaning_services_outlined,
      title: 'Clear sample demo data?',
      message:
          'This removes seeded demo customer accounts (Michael, Carla, Joshua) and sample demo orders so your studio starts clean. Your Admin account, shop catalog, and studio settings are preserved.',
      confirmLabel: 'Clear demo data',
      confirmTone: AppButtonTone.primary,
    );
    if (!confirmed || !mounted) return;
    setState(() => _resettingDemo = true);
    try {
      final err = await store.resetDemoData();
      if (!mounted) return;
      showAppToast(
        context,
        err ?? 'Sample demo data cleared — ready for real customers!',
      );
    } finally {
      if (mounted) setState(() => _resettingDemo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final cfg = store.studioConfig;

    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.94,
        builder: (ctx, scrollController) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                controller: scrollController,
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
                ),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: AppRadius.brFull,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Studio Settings', style: AppTypography.h2),
                            Text(
                              'GCash payment, Apokon pickup info & Admin security',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                      AppIconButton(
                        icon: Icons.close,
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 1. Live GCash & Apokon Studio Info
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'GCash & Pickup Details',
                                style: AppTypography.h3,
                              ),
                            ),
                            const AppStatusBadge(
                              label: 'Live in app',
                              tone: AppBadgeTone.success,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'GCash Account Name',
                          child: TextField(controller: _gcashNameController),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'GCash Mobile Number',
                          child: TextField(
                            controller: _gcashNumberController,
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: AppColors.neutralBg,
                                borderRadius: AppRadius.brSm,
                                border: Border.all(color: AppColors.border),
                              ),
                              child: cfg.gcashQrBytes != null
                                  ? ClipRRect(
                                      borderRadius: AppRadius.brSm,
                                      child: Image.memory(
                                        cfg.gcashQrBytes!,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  : cfg.gcashQrUrl != null
                                      ? ClipRRect(
                                          borderRadius: AppRadius.brSm,
                                          child: Image.network(
                                            cfg.gcashQrUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) =>
                                                const Icon(Icons.qr_code_2),
                                          ),
                                        )
                                      : Icon(
                                          Icons.qr_code_2,
                                          color: AppColors.accent,
                                        ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppButton(
                                label: _uploadingQr
                                    ? 'Uploading QR...'
                                    : 'Upload real GCash QR photo',
                                tone: AppButtonTone.secondary,
                                leadingIcon: Icons.upload_file_outlined,
                                compact: true,
                                onPressed: _uploadingQr
                                    ? null
                                    : () => _uploadGcashQr(store),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: AppSpacing.xl),
                        AppLabeledField(
                          label: 'Studio Pickup Address',
                          child: TextField(controller: _addressController),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'Studio Hours',
                          child: TextField(controller: _hoursController),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'Contact Phone',
                          child: TextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                        const Divider(height: AppSpacing.xl),
                        Text(
                          'Social Media Accounts',
                          style: AppTypography.labelMd.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppLabeledField(
                          label: 'Studio Social Handle',
                          child: TextField(controller: _socialHandleController),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'Facebook URL',
                          child: TextField(controller: _facebookController),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'Instagram URL',
                          child: TextField(controller: _instagramController),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'TikTok URL',
                          child: TextField(controller: _tiktokController),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'Messenger URL',
                          child: TextField(controller: _messengerController),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: _savingConfig
                              ? 'Saving...'
                              : 'Save studio, GCash & social links',
                          tone: AppButtonTone.accent,
                          leadingIcon: Icons.save_outlined,
                          onPressed: _savingConfig
                              ? null
                              : () => _saveStudioConfig(store),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 2. Admin Password Security
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Admin Account Password', style: AppTypography.h3),
                        const SizedBox(height: 2),
                        Text(
                          'Update the password for admin@mmrprinting.ph (hashed with PBKDF2-SHA256 in D1).',
                          style: AppTypography.bodySm,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'Current password',
                          child: TextField(
                            controller: _currentPassController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              hintText: 'Enter current password',
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppLabeledField(
                          label: 'New password (8+ characters)',
                          child: TextField(
                            controller: _newPassController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              hintText: 'Choose a strong studio password',
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: _updatingPassword
                              ? 'Updating password...'
                              : 'Update Admin password',
                          tone: AppButtonTone.secondary,
                          leadingIcon: Icons.lock_reset_outlined,
                          onPressed: _updatingPassword
                              ? null
                              : () => _changePassword(store),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // 3. Production Launch Cleanup
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Production Launch Reset', style: AppTypography.h3),
                        const SizedBox(height: 2),
                        Text(
                          'Remove seeded sample customer accounts & demo orders before launching to Tagum City customers. Keeps your Admin account and Ready-Made Shop catalog intact.',
                          style: AppTypography.bodySm,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppButton(
                          label: _resettingDemo
                              ? 'Clearing demo data...'
                              : 'Clear sample demo orders & accounts',
                          tone: AppButtonTone.secondary,
                          leadingIcon: Icons.cleaning_services_outlined,
                          onPressed: _resettingDemo
                              ? null
                              : () => _confirmResetDemoData(store),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
