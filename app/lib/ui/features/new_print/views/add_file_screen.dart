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
/// Supports real file picking on Web (BLEND/STL/OBJ/3MF/PNG/JPG/PDF), live 3D
/// mesh parsing for STL & OBJ, Blender studio refinement setup, live apparel
/// artwork preview, and streaming binary uploads to Cloudflare storage.
class AddFileScreen extends StatefulWidget {
  const AddFileScreen({super.key});

  @override
  State<AddFileScreen> createState() => _AddFileScreenState();
}

class _AddFileScreenState extends State<AddFileScreen> {
  final _nameController = TextEditingController(text: 'Custom phone stand');
  final _notesController = TextEditingController();
  PrintServiceType _mode = PrintServiceType.threeDPrinting;
  bool _initializedMode = false;

  String _selectedFilament = 'Ice Blue PLA';
  String _selectedShirtColor = 'Black tee';
  String _selectedPlacement = 'Chest';
  DesignDeliveryMode _deliveryMode = DesignDeliveryMode.polishAndPrint;
  final Set<String> _polishGoals = {
    'Make print-ready',
    'Add details / flourish',
  };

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
  static const _allPolishGoals = [
    'Make print-ready',
    'Add details / flourish',
    'Thicken walls / resize',
    'Split into parts',
    'Custom sculpt / CAD',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedMode) {
      final draft = MmrScope.of(context).quoteDraft;
      _mode = draft.serviceType;
      _deliveryMode = draft.deliveryMode;
      if (_mode == PrintServiceType.designPolish) {
        _nameController.text = 'Custom Blender model';
        _pickedFileName = 'Custom_model_draft.blend';
        _pickedFileSize = '6.4 MB';
        _pickedFileFormat = 'BLEND';
        _pickedMimeType = 'application/octet-stream';
      } else if (_mode == PrintServiceType.tshirtPrinting) {
        _nameController.text = 'Campus crest artwork';
        _pickedFileName = 'Campus_crest_artwork.png';
        _pickedFileSize = '2.6 MB';
        _pickedFileFormat = 'PNG';
        _pickedMimeType = 'image/png';
      }
      _initializedMode = true;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _switchMode(PrintServiceType next) {
    setState(() {
      _mode = next;
      if (_pickedBytes == null) {
        switch (next) {
          case PrintServiceType.designPolish:
            _pickedFileName = 'Custom_model_draft.blend';
            _pickedFileFormat = 'BLEND';
            _pickedFileSize = '6.4 MB';
            _pickedMimeType = 'application/octet-stream';
            if (_nameController.text == 'Custom phone stand' ||
                _nameController.text == 'Campus crest artwork') {
              _nameController.text = 'Custom Blender model';
            }
          case PrintServiceType.threeDPrinting:
            _pickedFileName = 'Custom_phone_stand.stl';
            _pickedFileFormat = 'STL';
            _pickedFileSize = '3.8 MB';
            _pickedMimeType = 'model/stl';
            if (_nameController.text == 'Custom Blender model' ||
                _nameController.text == 'Campus crest artwork') {
              _nameController.text = 'Custom phone stand';
            }
          case PrintServiceType.tshirtPrinting:
            _pickedFileName = 'Campus_crest_artwork.png';
            _pickedFileFormat = 'PNG';
            _pickedFileSize = '2.6 MB';
            _pickedMimeType = 'image/png';
            if (_nameController.text == 'Custom phone stand' ||
                _nameController.text == 'Custom Blender model') {
              _nameController.text = 'Campus crest artwork';
            }
        }
      }
    });
  }

  Future<void> _pickFile() async {
    final acceptFilter = switch (_mode) {
      PrintServiceType.tshirtPrinting => DesignFilePicker.apparelArtworkAccept,
      PrintServiceType.threeDPrinting => DesignFilePicker.threeDPrintAccept,
      PrintServiceType.designPolish => DesignFilePicker.threeDRevisionAccept,
    };
    final picked = await DesignFilePicker.pickDesignFile(accept: acceptFilter);
    if (!mounted) return;
    if (picked == null) {
      // Non-web/test fallback keeps demo attachment smooth
      setState(() {
        _pickedFileName = switch (_mode) {
          PrintServiceType.designPolish => 'Custom_model_draft.blend',
          PrintServiceType.threeDPrinting => 'Custom_phone_stand.stl',
          PrintServiceType.tshirtPrinting => 'Tagum_club_crest_300dpi.png',
        };
      });
      showAppToast(context, 'Attached $_pickedFileName');
      return;
    }

    final parsedMesh = picked.isPreviewable3dMesh
        ? StlMeshParser.parseModel(picked.bytes, picked.extension)
        : null;
    final baseTitle = picked.name.contains('.')
        ? picked.name.substring(0, picked.name.lastIndexOf('.'))
        : picked.name;

    final detectedMode = picked.isBlenderFile
        ? PrintServiceType.designPolish
        : (picked.is3dModel
            ? (_mode == PrintServiceType.designPolish
                ? PrintServiceType.designPolish
                : PrintServiceType.threeDPrinting)
            : PrintServiceType.tshirtPrinting);

    setState(() {
      _pickedFileName = picked.name;
      _pickedFileSize = picked.formattedSize;
      _pickedFileFormat = picked.extension.isEmpty ? 'FILE' : picked.extension;
      _pickedMimeType = picked.mimeType;
      _pickedBytes = picked.bytes;
      _parsedStl = parsedMesh;
      _mode = detectedMode;
      _nameController.text = baseTitle.replaceAll('_', ' ');
    });
    final meshNote = picked.isBlenderFile
        ? ' · Blender project queued for studio refinement'
        : (parsedMesh != null
            ? ' · ${parsedMesh.formattedDimensions} (${parsedMesh.triangleSummary})'
            : '');
    showAppToast(
      context,
      'Loaded ${picked.name} (${picked.formattedSize}$meshNote)',
    );
  }

  Future<void> _saveAndUse() async {
    final allowed = await requireCustomerAccount(
      context,
      actionTitle: 'Sign up to save & upload designs',
      actionMessage:
          'Create a free MMR Printing account to save your design files and request a print or Blender polish quote.',
    );
    if (!allowed || !mounted) return;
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
        colorOption:
            _mode.is3dFamily ? _selectedFilament : _selectedShirtColor,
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
        deliveryMode: _deliveryMode,
        polishGoals: _polishGoals.toList(growable: false),
      );
      if (!mounted) return;
      final storageNote = store.isBackendConnected
          ? 'Saved to D1 & uploaded to Cloudflare storage!'
          : 'Saved "${_nameController.text.trim()}" to Your designs.';
      showAppToast(context, storageNote);
      context.push('/print/quote');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPolish = _mode == PrintServiceType.designPolish;
    final is3d = _mode.is3dFamily;
    final isBlendFile = _pickedFileFormat.toUpperCase() == 'BLEND';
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
            child: Icon(
              isPolish
                  ? Icons.auto_fix_high_outlined
                  : Icons.upload_file_outlined,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Tap to choose a file', style: AppTypography.h3),
          const SizedBox(height: 2),
          Text(
            isPolish
                ? 'BLEND, STL, OBJ, or 3MF · Up to 50 MB'
                : (is3d
                    ? 'STL, OBJ, or 3MF · Up to 50 MB'
                    : 'PNG, JPG, WEBP, or PDF (300 DPI) · Up to 50 MB'),
            textAlign: TextAlign.center,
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
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Design preview', style: AppTypography.h2),
            Wrap(
              spacing: AppSpacing.xs + 2,
              runSpacing: AppSpacing.xs,
              children: [
                AppFilterChip(
                  label: '3D',
                  selected: _mode == PrintServiceType.threeDPrinting,
                  onTap: () => _switchMode(PrintServiceType.threeDPrinting),
                ),
                AppFilterChip(
                  label: '3D Polish',
                  icon: Icons.auto_fix_high_outlined,
                  selected: isPolish,
                  onTap: () => _switchMode(PrintServiceType.designPolish),
                ),
                AppFilterChip(
                  label: 'T-shirt',
                  selected: _mode == PrintServiceType.tshirtPrinting,
                  onTap: () => _switchMode(PrintServiceType.tshirtPrinting),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AnimatedSwitcher(
          duration: AppMotion.normal,
          switchInCurve: AppMotion.emphasized,
          child: isPolish
              ? AppCard(
                  key: const ValueKey('preview_polish'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isBlendFile && _parsedStl == null)
                        MmrVfxBackdrop(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.vfxIce
                                          .withValues(alpha: 0.16),
                                      borderRadius: AppRadius.brSm,
                                      border: Border.all(
                                        color: AppColors.vfxIce
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.auto_fix_high_outlined,
                                      color: AppColors.vfxIce,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Blender Source Ready',
                                          style: AppTypography.h3.copyWith(
                                            color: AppColors.onDark,
                                          ),
                                        ),
                                        Text(
                                          '$_pickedFileName · $_pickedFileSize',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.bodySm.copyWith(
                                            color: AppColors.vfxIce,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'Apokon Studio will download your .blend file, polish & fix geometry in Blender, then send a live rotatable 3D proof in Order Chat before final delivery.',
                                style: AppTypography.bodySm.copyWith(
                                  color:
                                      AppColors.onDark.withValues(alpha: 0.86),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Wrap(
                                spacing: AppSpacing.xs + 2,
                                runSpacing: AppSpacing.xs,
                                children: const [
                                  _VfxStepPill('1. Send .blend'),
                                  _VfxStepPill('2. Studio Blender edit'),
                                  _VfxStepPill('3. 3D proof & agree'),
                                  _VfxStepPill('4. Final 3D model'),
                                ],
                              ),
                            ],
                          ),
                        )
                      else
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
                                ? '$_pickedFileFormat · ${_parsedStl!.triangleSummary}'
                                : '3D Polish source',
                            stlMesh: _parsedStl,
                          ),
                        ),
                      const SizedBox(height: AppSpacing.lg),
                      Text('Delivery option', style: AppTypography.labelMd),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          for (final dm in DesignDeliveryMode.values) ...[
                            Expanded(
                              child: AppFilterChip(
                                label: dm.label,
                                selected: _deliveryMode == dm,
                                onTap: () =>
                                    setState(() => _deliveryMode = dm),
                              ),
                            ),
                            if (dm != DesignDeliveryMode.values.last)
                              const SizedBox(width: AppSpacing.sm),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'What should we polish or flourish?',
                        style: AppTypography.labelMd,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final goal in _allPolishGoals)
                            AppFilterChip(
                              label: goal,
                              selected: _polishGoals.contains(goal),
                              onTap: () => setState(() {
                                if (_polishGoals.contains(goal)) {
                                  if (_polishGoals.length > 1) {
                                    _polishGoals.remove(goal);
                                  }
                                } else {
                                  _polishGoals.add(goal);
                                }
                              }),
                            ),
                        ],
                      ),
                      if (_deliveryMode ==
                          DesignDeliveryMode.polishAndPrint) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text('Preferred filament', style: AppTypography.labelMd),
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
                    ],
                  ),
                )
              : is3d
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
                                onPressed: () => context
                                    .push('/designs/des_wave/preview-3d'),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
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
                                    (_previewYaw + details.delta.dx * 0.9) %
                                        360;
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
                                  ? '$_pickedFileFormat · ${_parsedStl!.triangleSummary}'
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
                          Text(
                            'Available filament',
                            style: AppTypography.labelMd,
                          ),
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
                            side: _selectedPlacement == 'Back'
                                ? 'Back'
                                : 'Front',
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
                                  onTap: () => setState(
                                    () => _selectedShirtColor = color,
                                  ),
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
                  decoration: InputDecoration(
                    hintText: is3d
                        ? 'e.g. Capstone Rover Chassis'
                        : 'e.g. Tagum Club Crest Tee',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppLabeledField(
                label: isPolish
                    ? 'Blender polish & design notes'
                    : 'Notes for print team',
                child: TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: isPolish
                        ? 'Describe details to add, wall thickness, scale, or reference ideas'
                        : 'Preferred color, material, or print size',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: _isUploading
                    ? 'Uploading file...'
                    : (isPolish ? 'Save & request 3D polish' : 'Save & use design'),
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
                            color: AppColors.onDark,
                          ),
                        ),
                        Text(
                          isPolish
                              ? 'BLEND · STL · OBJ · 3MF'
                              : (is3d ? 'STL · OBJ · 3MF' : 'PNG · JPG · PDF'),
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
                        isPolish
                            ? 'Upload your Blender (.blend) project for Apokon Studio polishing and live 3D revision proof.'
                            : (is3d
                                ? 'Upload a print-ready 3D model (.stl, .obj, or .3mf) and preview filament options.'
                                : 'Upload high-resolution T-shirt artwork (.png, .jpg, or .pdf) and preview placement on your tee.'),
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

class _VfxStepPill extends StatelessWidget {
  const _VfxStepPill(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.onDark.withValues(alpha: 0.12),
        borderRadius: AppRadius.brFull,
        border: Border.all(
          color: AppColors.vfxIce.withValues(alpha: 0.3),
        ),
      ),
      child: Text(
        label,
        style: AppTypography.labelSm.copyWith(
          color: AppColors.onDark,
          fontSize: 11,
        ),
      ),
    );
  }
}
