import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/mmr_store.dart';
import '../theme/app_tokens.dart';
import 'app_buttons.dart';
import 'app_cards.dart';
import 'app_vfx_headers.dart';

class _AiChatEntry {
  const _AiChatEntry({
    required this.isAi,
    required this.text,
  });

  final bool isAi;
  final String text;
}

/// Opens the interactive MMR Printing AI Studio Assistant modal sheet.
/// Backed by Cloudflare Worker `/api/ai/assistant` (Gemini 2.5 Flash when
/// `GEMINI_API_KEY` is configured + live D1-grounded Studio Intelligence fallback).
Future<void> showMmrAiAssistantSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const _MmrAiAssistantSheet(),
  );
}

class _MmrAiAssistantSheet extends StatefulWidget {
  const _MmrAiAssistantSheet();

  @override
  State<_MmrAiAssistantSheet> createState() => _MmrAiAssistantSheetState();
}

class _MmrAiAssistantSheetState extends State<_MmrAiAssistantSheet> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<_AiChatEntry> _entries = [
    const _AiChatEntry(
      isAi: true,
      text:
          'Hi! I\'m MMR AI, your Apokon Print Studio assistant. Ask me about 3D printing pricing, T-shirt DTF artwork prep, Blender (.blend) polishing, GCash payment, or your order status!',
    ),
  ];
  bool _thinking = false;

  static const _customerPrompts = [
    'How much for 3D printing & tees?',
    'How does Blender .blend Polish work?',
    'Best file for T-shirt printing?',
    'GCash & Apokon pickup hours?',
    'Check my order status',
  ];

  static const _adminPrompts = [
    'Give me a sales snapshot',
    'How does Counter Release QR verification work?',
    'What are our current service rates?',
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: AppMotion.fast,
          curve: AppMotion.emphasized,
        );
      }
    });
  }

  Future<void> _ask(MmrStore store, String prompt) async {
    final clean = prompt.trim();
    if (clean.isEmpty || _thinking) return;

    setState(() {
      _entries.add(_AiChatEntry(isAi: false, text: clean));
      _thinking = true;
    });
    _inputController.clear();
    _scrollToBottom();

    final history = _entries
        .take(8)
        .map((e) => {'role': e.isAi ? 'model' : 'user', 'text': e.text})
        .toList();

    final reply = await store.askStudioAi(clean, history: history);
    if (!mounted) return;
    setState(() {
      _entries.add(_AiChatEntry(isAi: true, text: reply));
      _thinking = false;
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final prompts = store.isAdminMode ? _adminPrompts : _customerPrompts;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (ctx, _) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.xl),
              ),
              child: Container(
                color: AppColors.neutralBg,
                child: Column(
                  children: [
                    // Atmospheric VFX AI Header
                    MmrVfxHeader(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.vfxIce.withValues(alpha: 0.16),
                              borderRadius: AppRadius.brSm,
                              border: Border.all(
                                color: AppColors.vfxIce.withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Icon(
                              Icons.auto_awesome,
                              color: AppColors.vfxIce,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MMR AI Assistant',
                                  style: AppTypography.h3.copyWith(
                                    color: AppColors.onDark,
                                  ),
                                ),
                                Text(
                                  'Instant quotes · File prep · Live order help',
                                  style: AppTypography.bodySm.copyWith(
                                    color: AppColors.vfxIce,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          MmrGlassIconButton(
                            icon: Icons.close,
                            tooltip: 'Close AI Assistant',
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),

                    // Conversation thread
                    Expanded(
                      child: ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: _entries.length + (_thinking ? 1 : 0),
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          if (_thinking && index == _entries.length) {
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm + 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceRaised,
                                  borderRadius: AppRadius.brMd,
                                  border: Border.all(color: AppColors.border),
                                  boxShadow: AppShadows.chatBubble,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.accent,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Text(
                                      'MMR AI is thinking...',
                                      style: AppTypography.bodySm,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          final entry = _entries[index];
                          final alignRight = !entry.isAi;
                          return Align(
                            alignment: alignRight
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  gradient: alignRight
                                      ? const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            AppColors.vfxAbyss,
                                            AppColors.vfxCobalt,
                                          ],
                                        )
                                      : null,
                                  color: alignRight
                                      ? null
                                      : AppColors.surfaceRaised,
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(18),
                                    topRight: const Radius.circular(18),
                                    bottomLeft:
                                        Radius.circular(alignRight ? 18 : 5),
                                    bottomRight:
                                        Radius.circular(alignRight ? 5 : 18),
                                  ),
                                  border: Border.all(
                                    color: alignRight
                                        ? AppColors.vfxIce.withValues(alpha: 0.3)
                                        : AppColors.border,
                                  ),
                                  boxShadow: alignRight
                                      ? AppShadows.chatBubbleSelf
                                      : AppShadows.chatBubble,
                                ),
                                child: Text(
                                  entry.text,
                                  style: AppTypography.bodyMd.copyWith(
                                    color: alignRight
                                        ? AppColors.onDark
                                        : AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Quick action shortcuts + prompts + input
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.sm + 2,
                        AppSpacing.md,
                        AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border(
                          top: BorderSide(color: AppColors.border),
                        ),
                        boxShadow: AppShadows.overlay,
                      ),
                      child: SafeArea(
                        top: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final p in prompts) ...[
                                    ActionChip(
                                      label: Text(
                                        p,
                                        style: AppTypography.bodySm.copyWith(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      backgroundColor: AppColors.neutralBg,
                                      side: BorderSide(color: AppColors.border),
                                      onPressed: () => _ask(store, p),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                  ],
                                ],
                              ),
                            ),
                            if (!store.isAdminMode) ...[
                              const SizedBox(height: AppSpacing.xs + 2),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    AppFilterChip(
                                      label: 'Start Print Quote',
                                      icon: Icons.view_in_ar_outlined,
                                      selected: false,
                                      onTap: () {
                                        Navigator.of(context).pop();
                                        context.go('/print');
                                      },
                                    ),
                                    const SizedBox(width: AppSpacing.xs + 2),
                                    AppFilterChip(
                                      label: 'Ready-Made Shop',
                                      icon: Icons.storefront_outlined,
                                      selected: false,
                                      onTap: () {
                                        Navigator.of(context).pop();
                                        context.push('/shop');
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _inputController,
                                    textInputAction: TextInputAction.send,
                                    onSubmitted: (v) => _ask(store, v),
                                    decoration: const InputDecoration(
                                      hintText:
                                          'Ask MMR AI about 3D prints, tees, or orders...',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                AppIconButton(
                                  icon: Icons.send,
                                  tooltip: 'Ask MMR AI',
                                  onPressed: _thinking
                                      ? null
                                      : () =>
                                          _ask(store, _inputController.text),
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
            ),
          ),
        );
      },
    );
  }
}
