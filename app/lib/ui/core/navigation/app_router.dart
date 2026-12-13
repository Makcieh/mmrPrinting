import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../features/admin/views/admin_dashboard_screen.dart';
import '../../features/admin/views/admin_messages_screen.dart';
import '../../features/admin/views/admin_orders_screen.dart';
import '../../features/admin/views/admin_pickup_release_screen.dart';
import '../../features/admin/views/admin_printing_queue_screen.dart';
import '../../features/admin/views/admin_proof_review_screen.dart';
import '../../features/admin/views/admin_shop_screen.dart';
import '../../features/auth/views/sign_in_form_screen.dart';
import '../../features/auth/views/sign_up_screen.dart';
import '../../features/auth/views/welcome_screen.dart';
import '../../features/chat/views/order_chat_screen.dart';
import '../../features/designs/views/design_preview_3d_screen.dart';
import '../../features/designs/views/design_preview_tee_screen.dart';
import '../../features/designs/views/your_designs_screen.dart';
import '../../features/home/views/home_screen.dart';
import '../../features/new_print/views/add_file_screen.dart';
import '../../features/new_print/views/new_print_design_screen.dart';
import '../../features/new_print/views/new_print_quote_screen.dart';
import '../../features/new_print/views/new_print_service_screen.dart';
import '../../features/orders/views/order_statuses_screen.dart';
import '../../features/shop/views/ready_made_shop_screen.dart';
import '../../features/shop/views/shop_product_detail_screen.dart';
import '../motion/app_motion_widgets.dart';
import '../theme/app_tokens.dart';
import 'app_shells.dart';

/// Centralized horizontal shared-axis transition used across all 20 screens.
CustomTransitionPage<void> buildAppPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.normal,
    reverseTransitionDuration: AppMotion.fast,
    transitionsBuilder: mmrSharedAxisTransition,
  );
}

GoRouter createMmrRouter({
  required MmrStore store,
  String initialLocation = '/welcome',
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: store,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (loc.startsWith('/admin') && !store.isAdminMode) {
        return '/sign-in';
      }
      return null;
    },
    errorBuilder: (context, state) => const WelcomeScreen(),
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) => '/welcome',
      ),

      // ---------------------------------------------------------------------
      // Auth Flow (Screens 01 - 03)
      // ---------------------------------------------------------------------
      GoRoute(
        path: '/welcome',
        pageBuilder: (context, state) =>
            buildAppPage(state: state, child: const WelcomeScreen()),
      ),
      GoRoute(
        path: '/sign-in',
        pageBuilder: (context, state) =>
            buildAppPage(state: state, child: const SignInFormScreen()),
      ),
      GoRoute(
        path: '/sign-up',
        pageBuilder: (context, state) =>
            buildAppPage(state: state, child: const SignUpScreen()),
      ),

      // ---------------------------------------------------------------------
      // Customer 4-Tab Shell (Home, Print, Orders, Designs)
      // ---------------------------------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return CustomerNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/print',
                builder: (context, state) => const NewPrintServiceScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (context, state) => const OrderStatusesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/designs',
                builder: (context, state) => const YourDesignsScreen(),
              ),
            ],
          ),
        ],
      ),

      // Customer Secondary & Detail Routes (Screens 06, 08, 09, 10, 12, 13, 14)
      GoRoute(
        path: '/shop',
        pageBuilder: (context, state) =>
            buildAppPage(state: state, child: const ReadyMadeShopScreen()),
      ),
      GoRoute(
        path: '/shop/:id',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: ShopProductDetailScreen(
            productId: state.pathParameters['id'] ?? 'prod_cyber_ronin',
          ),
        ),
      ),
      GoRoute(
        path: '/print/design',
        pageBuilder: (context, state) =>
            buildAppPage(state: state, child: const NewPrintDesignScreen()),
      ),
      GoRoute(
        path: '/print/add-file',
        pageBuilder: (context, state) =>
            buildAppPage(state: state, child: const AddFileScreen()),
      ),
      GoRoute(
        path: '/print/quote',
        pageBuilder: (context, state) =>
            buildAppPage(state: state, child: const NewPrintQuoteScreen()),
      ),
      GoRoute(
        path: '/designs/:id/preview-3d',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: DesignPreview3dScreen(
            designId: state.pathParameters['id'] ?? 'des_wave',
          ),
        ),
      ),
      GoRoute(
        path: '/orders/:orderId/preview-3d',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: DesignPreview3dScreen(
            orderId: state.pathParameters['orderId'] ?? 'ord_0243',
          ),
        ),
      ),
      GoRoute(
        path: '/designs/:id/preview-tee',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: DesignPreviewTeeScreen(
            designId: state.pathParameters['id'] ?? 'des_campus_tee',
          ),
        ),
      ),
      GoRoute(
        path: '/orders/:orderId/preview-tee',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: DesignPreviewTeeScreen(
            orderId: state.pathParameters['orderId'] ?? 'ord_0241',
          ),
        ),
      ),
      GoRoute(
        path: '/chat/:orderId',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: OrderChatScreen(
            orderId: state.pathParameters['orderId'] ?? 'ord_0241',
          ),
        ),
      ),

      // ---------------------------------------------------------------------
      // Admin 4-Tab Shell (Dashboard, Orders, Shop, Messages) + 3 Stage Routes
      // ---------------------------------------------------------------------
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AdminNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/dashboard',
                builder: (context, state) => const AdminDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/orders',
                builder: (context, state) => const AdminOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/shop',
                builder: (context, state) => const AdminShopScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/messages',
                builder: (context, state) => const AdminMessagesScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/admin/orders/:id/proof',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: AdminProofReviewScreen(
            orderId: state.pathParameters['id'] ?? 'ord_0241',
          ),
        ),
      ),
      GoRoute(
        path: '/admin/orders/:id/printing',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: AdminPrintingQueueScreen(
            orderId: state.pathParameters['id'] ?? 'ord_0244',
          ),
        ),
      ),
      GoRoute(
        path: '/admin/orders/:id/pickup',
        pageBuilder: (context, state) => buildAppPage(
          state: state,
          child: AdminPickupReleaseScreen(
            orderId: state.pathParameters['id'] ?? 'ord_0239',
          ),
        ),
      ),
    ],
  );
}
