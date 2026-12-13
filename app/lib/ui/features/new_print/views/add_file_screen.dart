import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../data/services/design_file_picker.dart';
import '../../../../domain/models/models.dart';
import '../../../../domain/services/stl_mesh_parser.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 09: Add a File (`Add a File — MMR Printing`)
/// Supports real file picking on Web (STL/3MF/PNG/JPG/PDF), live uploaded image
/// preview on the apparel mockup, and streaming binary uploads to Cloudflare R2.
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
  String _pickedFileSize = '3.8 MB';
  String _pickedFileFormat = 'STL';
  String _pickedMimeType = 'model/stl';
  Uint8List? _pickedBytes;
  ParsedStlMesh? _parsedStl;
  double _previewYaw = 35;
  double _previewPitch = 24;
  bool _isUploading = false;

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

  Future<void> _pickFile() async {
    final picked = await DesignFilePicker.pickDesignFile();
    if (!mounted) return;
    if (picked == null) {
      // Non-web/test fallback keeps demo attachment smooth
      setState(() {
        _pickedFileName = _mode == PrintServiceType.threeDPrinting
            ? 'Custom_phone_stand.stl'
            : 'Tagum_club_crest_300dpi.png';
      });
      showAppToast(context, 'Attached $_pickedFileName');
      return;
    }

    final is3dFile = picked.is3dModel;
    final parsedMesh =
        picked.extension == 'STL' ? StlMeshParser.parse(picked.bytes) : null;
    final baseTitle = picked.name.contains('.')
        ? picked.name.substring(0, picked.name.lastIndexOf('.'))
        : picked.name;

    setState(() {
      _pickedFileName = picked.name;
      _pickedFileSize = picked.formattedSize;
      _pickedFileFormat = picked.extension.isEmpty ? 'FILE' : picked.extension;
      _pickedMimeType = picked.mimeType;
      _pickedBytes = picked.bytes;
      _parsedStl = parsedMesh;
      _mode = is3dFile
          ? PrintServiceType.threeDPrinting
          : PrintServiceType.tshirtPrinting;
      _nameController.text = baseTitle.replaceAll('_', ' ');
    });
    final meshNote = parsedMesh != null
        ? ' · ${parsedMesh.formattedDimensions} (${parsedMesh.triangleSummary})'
        : '';
    showAppToast(
      context,
      'Loaded ${picked.name} (${picked.formattedSize}$meshNote)',
    );
  }

  Future<void> _saveAndUse() async {
    if (_nameController.text.trim().isEmpty) {
      showAppToast(context, 'Please enter a design name.');
      return;
    }
    setState(() => _isUploading = true);
    final store = MmrScope.of(context);
    try {
      await store.addDesign(
        title: _nameController.text,
        serviceType: _mode,
        colorOption: _mode == PrintServiceType.threeDPrinting
            ? _selectedFilament
            : _selectedShirtColor,
        placement: _mode == PrintServiceType.tshirtPrinting
            ? _selectedPlacement
            : null,
        notes: _notesController.text,
        fileName: _pickedFileName,
        fileFormat: _pickedFileFormat,
        fileSizeLabel: _pickedFileSize,
        fileBytes: _pickedBytes,
        mimeType: _pickedMimeType,
        parsedStl: _parsedStl,
      );
      if (!mounted) return;
      final storageNote = store.isBackendConnected
          ? 'Saved to D1 & uploaded to Cloudflare R2!'
          : 'Saved "${_nameController.text.trim()}" to Your designs.';
      showAppToast(context, storageNote);
      context.push('/print/quote');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final is3d = _mode == PrintServiceType.threeDPrinting;
    final hasImageBytes = _pickedBytes != null &&
        (_pickedFileFormat == 'PNG' ||
            _pickedFileFormat == 'JPG' ||
            _pickedFileFormat == 'JPEG');

    final isWide = MediaQuery.sizeOf(context).width >= 860;
    final previewCanvasHeight = isWide ? 340.0 : 172.0;

    final uploadDropzone = AppCard(
      onTap: _pickFile,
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
            'STL, 3MF, PNG, JPG, or PDF · Up to 50 MB',
            style: AppTypography.bodySm,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppStatusBadge(
            label: '$_pickedFileName · $_pickedFileSize',
            tone: AppBadgeTone.accent,
          ),
        ],
      ),
    );

    final previewPane = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
                    if (_pickedBytes == null) {
                      _pickedFileName = 'Custom_phone_stand.stl';
                      _pickedFileFormat = 'STL';
                    }
                  }),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppFilterChip(
                  label: 'T-shirt',
                  selected: !is3d,
                  onTap: () => setState(() {
                    _mode = PrintServiceType.tshirtPrinting;
                    if (_pickedBytes == null) {
                      _pickedFileName = 'Campus_crest_artwork.png';
                      _pickedFileFormat = 'PNG';
                    }
                  }),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AnimatedSwitcher(
          duration: AppMotion.normal,
          switchInCurve: AppMotion.emphasized,
          child: is3d
              ? AppCard(
                  key: const ValueKey('preview_3d'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '$_pickedFileName · Drag to rotate',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySm,
                            ),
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
                      GestureDetector(
                        onPanUpdate: (details) {
                          setState(() {
                            _previewYaw =
                                (_previewYaw + details.delta.dx * 0.9) % 360;
                            _previewPitch =
                                (_previewPitch + details.delta.dy * 0.5)
                                    .clamp(-40, 82);
                          });
                        },
                        child: Interactive3dModelCanvas(
                          filamentName: _selectedFilament,
                          modelHint: _nameController.text,
                          yawDegrees: _previewYaw,
                          pitchDegrees: _previewPitch,
                          height: previewCanvasHeight,
                          badgeText: _parsedStl != null
                              ? 'STL · ${_parsedStl!.triangleSummary}'
                              : 'Mesh verified',
                          stlMesh: _parsedStl,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${_parsedStl?.formattedDimensions ?? '96 × 72 × 84 mm'} · $_pickedFileSize',
                        style: AppTypography.bodySm.copyWith(
                          fontFeatures: AppTypography.tabular,
                        ),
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
              : AppCard(
                  key: const ValueKey('preview_tee'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ApparelMockupCanvas(
                        shirtColorName: _selectedShirtColor,
                        placement: _selectedPlacement,
                        side:
                            _selectedPlacement == 'Back' ? 'Back' : 'Front',
                        height: previewCanvasHeight,
                        badgeText: hasImageBytes
                            ? 'Live artwork preview'
                            : 'Safe print zone',
                        artworkBytes: hasImageBytes ? _pickedBytes : null,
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
        ),
      ],
    );

    final detailsFormPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isWide) ...[
          uploadDropzone,
          const SizedBox(height: AppSpacing.lg),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                label:
                    _isUploading ? 'Uploading to R2...' : 'Save & use design',
                trailingIcon: Icons.arrow_forward,
                onPressed: _isUploading ? null : _saveAndUse,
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
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          MmrVfxHeader(
            child: AdaptivePageContainer(
              child: Row(
                children: [
                  MmrGlassIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/designs'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add a file',
                          style: AppTypography.h3.copyWith(
                            color: AppColors.surface,
                          ),
                        ),
                        Text(
                          'STL · 3MF · PNG · JPG',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.vfxIce,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: AppBreakpoints.pagePadding(context),
              children: [
                AdaptivePageContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Upload a design file', style: AppTypography.h1),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Add a 3D model or apparel artwork to your saved designs.',
                        style: AppTypography.bodyMd,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (!isWide) ...[
                        uploadDropzone,
                        const SizedBox(height: AppSpacing.xl),
                      ],
                      AdaptiveSplitPane(
                        breakpoint: 860,
                        primaryFlex: 6,
                        secondaryFlex: 5,
                        primary: previewPane,
                        secondary: detailsFormPane,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
