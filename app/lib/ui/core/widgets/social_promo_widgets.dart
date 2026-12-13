import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/repositories/mmr_store.dart';
import '../../../data/services/external_url_launcher.dart';
import '../motion/app_motion_widgets.dart';
import '../theme/app_tokens.dart';
import 'app_dialogs.dart';
import 'app_studio_visuals.dart';

/// Atmospheric Stitch social media promotion banner featured on Customer Home
/// and Ready-Made Shop so customers can follow MMR Printing for print reels,
/// new anime tee drops, and 3D capstone showcases.
class SocialMediaPromoCard extends StatelessWidget {
  const SocialMediaPromoCard({super.key});

  void _openChannel(
    BuildContext context, {
    required String label,
    required String url,
  }) {
    selectionHaptic();
    final opened = ExternalUrlLauncher.openUrl(url);
    if (!opened) {
      Clipboard.setData(ClipboardData(text: url));
      showAppToast(context, 'Copied $label link ($url).');
    } else {
      showAppToast(context, 'Opening MMR Printing on $label...');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = MmrScope.of(context).studioConfig;

    return MmrVfxBackdrop(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.vfxIce.withValues(alpha: 0.16),
                  borderRadius: AppRadius.brSm,
                  border: Border.all(
                    color: AppColors.vfxIce.withValues(alpha: 0.4),
                  ),
                ),
                child: const Icon(
                  Icons.campaign_outlined,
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
                      'FOLLOW ${cfg.studioName.toUpperCase()}',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.vfxIce,
                        fontSize: 10,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      'See 3D timelapses, new tee drops & promos',
                      style: AppTypography.h3.copyWith(
                        color: AppColors.onDark,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: cfg.socialHandle));
                  showAppToast(context, 'Copied ${cfg.socialHandle}!');
                },
                borderRadius: AppRadius.brFull,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.onDark.withValues(alpha: 0.12),
                    borderRadius: AppRadius.brFull,
                    border: Border.all(
                      color: AppColors.vfxIce.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    cfg.socialHandle,
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.vfxIce,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _SocialPill(
                icon: Icons.facebook,
                label: 'Facebook',
                color: const Color(0xFF3B82F6),
                onTap: () => _openChannel(
                  context,
                  label: 'Facebook',
                  url: cfg.facebookUrl,
                ),
              ),
              _SocialPill(
                icon: Icons.camera_alt_outlined,
                label: 'Instagram',
                color: const Color(0xFFEC4899),
                onTap: () => _openChannel(
                  context,
                  label: 'Instagram',
                  url: cfg.instagramUrl,
                ),
              ),
              _SocialPill(
                icon: Icons.music_note_outlined,
                label: 'TikTok',
                color: const Color(0xFF22D3EE),
                onTap: () => _openChannel(
                  context,
                  label: 'TikTok',
                  url: cfg.tiktokUrl,
                ),
              ),
              _SocialPill(
                icon: Icons.chat_bubble_outline,
                label: 'Messenger',
                color: const Color(0xFF60A5FA),
                onTap: () => _openChannel(
                  context,
                  label: 'Messenger',
                  url: cfg.messengerUrl,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact social follow strip for Welcome screen & footers.
class SocialMediaCompactRow extends StatelessWidget {
  const SocialMediaCompactRow({super.key, this.onDark = false});
  final bool onDark;

  void _open(BuildContext context, String label, String url) {
    selectionHaptic();
    final opened = ExternalUrlLauncher.openUrl(url);
    if (!opened) {
      Clipboard.setData(ClipboardData(text: url));
      showAppToast(context, 'Copied $label link.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = MmrScope.of(context).studioConfig;
    final fg = onDark ? AppColors.vfxIce : AppColors.accent;
    final bg = onDark
        ? AppColors.onDark.withValues(alpha: 0.1)
        : AppColors.accentSubtle;
    final border = onDark
        ? AppColors.vfxIce.withValues(alpha: 0.28)
        : AppColors.border;

    Widget chip(IconData icon, String label, String url) {
      return InkWell(
        onTap: () => _open(context, label, url),
        borderRadius: AppRadius.brFull,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.brFull,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppTypography.labelSm.copyWith(
                  color: onDark ? AppColors.onDark : AppColors.primary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Wrap(
      spacing: AppSpacing.xs + 2,
      runSpacing: AppSpacing.xs + 2,
      alignment: WrapAlignment.center,
      children: [
        chip(Icons.facebook, 'Facebook', cfg.facebookUrl),
        chip(Icons.camera_alt_outlined, 'Instagram', cfg.instagramUrl),
        chip(Icons.music_note_outlined, 'TikTok', cfg.tiktokUrl),
      ],
    );
  }
}

class _SocialPill extends StatelessWidget {
  const _SocialPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.brSm,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.onDark.withValues(alpha: 0.1),
              borderRadius: AppRadius.brSm,
              border: Border.all(
                color: color.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.onDark,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.open_in_new,
                  size: 12,
                  color: AppColors.onDark.withValues(alpha: 0.65),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
