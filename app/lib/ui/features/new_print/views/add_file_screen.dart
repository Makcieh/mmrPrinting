import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 09: Add a File (`Add a File — MMR Printing`)
class AddFileScreen extends StatefulWidget {
  const AddFileScreen({super.key});

  @override
  State<AddFileScreen> createState() => _AddFileScreenState();
}

class _AddFileScreenState extends State<AddFileScreen> {
  final _nameController = TextEditingController(text: 'Custom phone stand');
  final _notesController = TextEditingController();
  PrintServiceType _mode = PrintServiceType.threeDPrinting;
  String _selectedFilament = 'Ice Blue PLA';
  String _selectedShirtColor = 'Black tee';
  String _selectedPlacement = 'Chest';
  String _pickedFileName = 'Custom_phone_stand.stl';

  static const _filaments = [
    'Ice Blue PLA',
    'Matte Charcoal PLA',
    'Violet PLA+',
    'Slate PETG',
  ];

  static const _shirtColors = ['Black tee', 'Off-White', 'Charcoal', 'Navy'];
  static const _placements = ['Chest', 'Full', 'Back'];

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveAndUse() async {
    if (_nameController.text.trim().isEmpty) {
      showAppToast(context, 'Please enter a design name.');
      return;
    }
    final store = MmrScope.of(context);
    await store.addDesign(
      title: _nameController.text,
      serviceType: _mode,
      colorOption: _mode == PrintServiceType.threeDPrinting
          ? _selectedFilament
          : _selectedShirtColor,
      placement:
          _mode == PrintServiceType.tshirtPrinting ? _selectedPlacement : null,
      notes: _notesController.text,
      fileName: _pickedFileName,
    );
    if (!mounted) return;
    showAppToast(context, 'Saved "${_nameController.text.trim()}" to Your designs.');
    context.push('/print/quote');
  }

  @override
  Widget build(BuildContext context) {
    final is3d = _mode == PrintServiceType.threeDPrinting;

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  AppIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/designs'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Add a file', style: AppTypography.h3),
                        Text('STL · 3MF · PNG', style: AppTypography.bodySm),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Upload a design file', style: AppTypography.h1),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Add a 3D model or apparel artwork to your saved designs.',
                style: AppTypography.bodyMd,
              ),
              const SizedBox(height: AppSpacing.lg),

              // Upload dropzone card
              AppCard(
                onTap: () {
                  setState(() {
                    _pickedFileName = is3d
                        ? 'Custom_phone_stand.stl'
                        : 'Tagum_club_crest_300dpi.png';
                  });
                  showAppToast(context, 'Attached $_pickedFileName');
                },
                backgroundColor: AppColors.surface,
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.accentSubtle,
                        borderRadius: AppRadius.brSm,
                      ),
                      child: const Icon(
                        Icons.upload_file_outlined,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Tap to choose a file', style: AppTypography.h3),
                    const SizedBox(height: 2),
                    Text(
                      'STL, 3MF, PNG, or PDF · Up to 50 MB',
                      style: AppTypography.bodySm,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppStatusBadge(
                      label: _pickedFileName,
                      tone: AppBadgeTone.accent,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Preview mode toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Design preview', style: AppTypography.h2),
                  Row(
                    children: [
                      AppFilterChip(
                        label: '3D',
                        selected: is3d,
                        onTap: () => setState(() {
                          _mode = PrintServiceType.threeDPrinting;
                          _pickedFileName = 'Custom_phone_stand.stl';
                        }),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppFilterChip(
                        label: 'T-shirt',
                        selected: !is3d,
                        onTap: () => setState(() {
                          _mode = PrintServiceType.tshirtPrinting;
                          _pickedFileName = 'Campus_crest_artwork.png';
                        }),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              if (is3d)
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$_pickedFileName · Drag to rotate',
                            style: AppTypography.bodySm,
                          ),
                          TextButton(
                            onPressed: () =>
                                context.push('/designs/des_wave/preview-3d'),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Full view'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const AppMediaSlot(
                        icon: Icons.view_in_ar_outlined,
                        caption: 'Interactive 3D Mesh Canvas (Phase 2)',
                        height: 150,
                        badgeText: 'Mesh verified',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '96 × 72 × 84 mm · 3.8 MB',
                        style: AppTypography.bodySm,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('Available filament', style: AppTypography.labelMd),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final f in _filaments)
                            AppFilterChip(
                              label: f,
                              selected: _selectedFilament == f,
                              onTap: () =>
                                  setState(() => _selectedFilament = f),
                            ),
                        ],
                      ),
                    ],
                  ),
                )
              else
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppMediaSlot(
                        icon: Icons.checkroom_outlined,
                        caption: '$_selectedShirtColor · $_selectedPlacement',
                        height: 150,
                        badgeText: 'Safe print zone',
                        tintColor: AppColors.borderSubtle,
                        iconColor: AppColors.primary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('Shirt color', style: AppTypography.labelMd),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final color in _shirtColors)
                            AppFilterChip(
                              label: color,
                              selected: _selectedShirtColor == color,
                              onTap: () =>
                                  setState(() => _selectedShirtColor = color),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text('Placement', style: AppTypography.labelMd),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          for (final p in _placements) ...[
                            Expanded(
                              child: AppFilterChip(
                                label: p,
                                selected: _selectedPlacement == p,
                                onTap: () =>
                                    setState(() => _selectedPlacement = p),
                              ),
                            ),
                            if (p != _placements.last)
                              const SizedBox(width: AppSpacing.sm),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Final alignment is confirmed in your MMR Printing proof.',
                        style: AppTypography.bodySm,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),

              AppLabeledField(
                label: 'Design name',
                requiredField: true,
                helperText: 'Shown in Your designs and quote requests.',
                child: TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Custom phone stand',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppLabeledField(
                label: 'Notes for print team',
                child: TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Preferred color, material, or print size',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Save & use design',
                trailingIcon: Icons.arrow_forward,
                onPressed: _saveAndUse,
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Text(
                  'Files are saved to Your designs for future quotes.',
                  style: AppTypography.bodySm,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
