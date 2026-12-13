# Phase 2 Handoff — Design System & Animations (Claude Opus 5.5)

Phase 1 (Scaffold & Flow) is complete across **all 20 Google Stitch screens** (Flutter app in `app/`) and the **Cloudflare Workers + D1 + R2 API** (`backend/`).

## Source of Truth
- Full Google Stitch Design System specification exported from Stitch MCP:
  - [`docs/DESIGN_SYSTEM.md`](./DESIGN_SYSTEM.md) (**Stitch Craft System**)

## Clean Styling & Motion Boundaries (Start Here)
All 20 screens intentionally route their styling, containers, buttons, alerts, and transitions through centralized core files so upgrading visuals & animations upgrades the entire app without breaking flows or business logic:

1. **Design Tokens & Motion Curves**
   - `app/lib/ui/core/theme/app_tokens.dart`
     - `AppColors` (includes `vfxAbyss`, `vfxCobalt`, `vfxIce` atmospheric tokens ready for hero/splash polish)
     - `AppSpacing`, `AppRadius`, `AppTypography`, `AppMotion`
   - `app/lib/ui/core/theme/app_theme.dart`
     - Wire Google Fonts (`Inter`), custom `ThemeExtension` surfaces/shadows, and Material states.
2. **Shared Primitives**
   - `app/lib/ui/core/widgets/app_buttons.dart` — add tactile press-scale micro-interactions, hover states, and haptics.
   - `app/lib/ui/core/widgets/app_cards.dart` — refine elevation shadows, card entrance animations, `AppMediaSlot` artwork/3D/apparel visual polish, and `AppStatusBadge`/`AppFilterChip` transitions.
   - `app/lib/ui/core/widgets/app_inputs.dart` — animate `AppStepProgressHeader` and `AppOrderTrackerBar` progress fills.
   - `app/lib/ui/core/widgets/app_dialogs.dart` — enhance modal dialog entry transitions and backdrop blur.
3. **Global Page Transitions & Bottom Navigation**
   - `app/lib/ui/core/navigation/app_router.dart` (`buildAppPage`) — upgrade fade transitions to shared-axis / hero / spring route transitions.
   - `app/lib/ui/core/navigation/app_shells.dart` — polish Customer (4-tab) and Admin (3-tab) bottom navigation bars.

## Screen Map (All 20 Stitch Screens Wired)
- **Auth (3):** `/welcome`, `/sign-in`, `/sign-up`
- **Customer (11):** `/home`, `/orders`, `/shop`, `/print`, `/print/design`, `/print/add-file`, `/print/quote`, `/designs`, `/designs/:id/preview-3d`, `/designs/:id/preview-tee`, `/chat/:orderId`
- **Admin (6):** `/admin/orders`, `/admin/shop`, `/admin/messages`, `/admin/orders/:id/proof`, `/admin/orders/:id/printing`, `/admin/orders/:id/pickup`
