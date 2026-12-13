import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../domain/models/models.dart';
import '../../domain/services/stl_mesh_parser.dart';
import '../../ui/core/theme/app_tokens.dart';
import '../services/cloudflare_api_client.dart';
import '../services/platform_storage.dart';

/// Central reactive application store with:
/// - Optimistic instant UI updates across all 20 screens
/// - Persistent session + Cloudflare Worker URL in browser localStorage
/// - Live Cloudflare D1 hydration (`GET /api/bootstrap`) & R2 binary uploads
class MmrStore extends ChangeNotifier {
  MmrStore({
    CloudflareApiClient? apiClient,
    bool initialAsAdmin = false,
  }) : _apiClient = apiClient ?? CloudflareApiClient() {
    _seedInitialData();
    _restorePersistedState();
    if (initialAsAdmin) {
      _currentUser = const AppUser(
        id: 'usr_admin',
        fullName: 'MMR Studio Admin',
        email: 'admin@mmrprinting.ph',
        role: UserRole.admin,
        customerTag: 'Studio',
      );
    }
    if (_apiClient.isConfigured) {
      Future.microtask(syncWithBackend);
      _startAutoRefreshLoop();
    }
  }

  static const _kTokenKey = 'mmr_session_token';
  static const _kUserKey = 'mmr_session_user';
  static const _kApiUrlKey = 'mmr_cloudflare_api_url';
  static const _kThemeKey = 'mmr_theme_mode';

  final CloudflareApiClient _apiClient;
  Timer? _autoRefreshTimer;
  DateTime? _lastSyncedAt;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    AppColors.isDark = mode == ThemeMode.dark;
    PlatformStorage.write(_kThemeKey, mode == ThemeMode.dark ? 'dark' : 'light');
    notifyListeners();
  }

  void toggleThemeMode() {
    setThemeMode(isDarkMode ? ThemeMode.light : ThemeMode.dark);
  }

  void _startAutoRefreshLoop() {
    _autoRefreshTimer?.cancel();
    if (!_apiClient.isConfigured) return;
    _autoRefreshTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        if (!_isSyncing && _apiClient.isConfigured && hasRegisteredAccount) {
          syncWithBackend(silent: true);
        }
      },
    );
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _apiClient.dispose();
    super.dispose();
  }

  bool _isBackendConnected = false;
  bool get isBackendConnected => _isBackendConnected;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  String get backendUrl => _apiClient.baseUrl;
  String? _lastSyncMessage;
  String? get lastSyncMessage => _lastSyncMessage;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  bool get isGuest => _currentUser?.role == UserRole.guest;
  bool get isAdminMode => _currentUser?.role == UserRole.admin;
  bool get hasRegisteredAccount =>
      _currentUser != null && _currentUser!.role != UserRole.guest;

  QuoteDraft _quoteDraft = const QuoteDraft();
  QuoteDraft get quoteDraft => _quoteDraft;

  StudioConfig _studioConfig = const StudioConfig();
  StudioConfig get studioConfig => _studioConfig;

  final List<SavedDesign> _designs = [];
  List<SavedDesign> get designs =>
      isGuest ? const [] : List.unmodifiable(_designs);

  final List<ShopProduct> _shopProducts = [];
  List<ShopProduct> get shopProducts => List.unmodifiable(_shopProducts);

  final Map<String, int> _bagQuantities = {};
  Map<String, int> get bagQuantities =>
      isGuest ? const {} : Map.unmodifiable(_bagQuantities);

  final List<PrintOrder> _orders = [];
  List<PrintOrder> get allOrders =>
      isGuest ? const [] : List.unmodifiable(_orders);

  List<PrintOrder> get customerOrders => isGuest
      ? const []
      : _orders.where((o) => o.isCurrentCustomer).toList(growable: false);

  final Map<String, List<OrderMessage>> _messagesByOrder = {};

  int get totalBagItems => isGuest
      ? 0
      : _bagQuantities.values.fold(0, (sum, qty) => sum + qty);

  int get totalBagPricePhp {
    if (isGuest) return 0;
    var total = 0;
    for (final entry in _bagQuantities.entries) {
      final product =
          _shopProducts.where((p) => p.id == entry.key).firstOrNull;
      if (product != null) {
        total += product.pricePhp * entry.value;
      }
    }
    return total;
  }

  int get totalCustomerUnreadMessages => isGuest
      ? 0
      : customerOrders.fold(
          0,
          (sum, order) => sum + order.unreadCount,
        );

  PrintOrder? getOrderById(String id) {
    return _orders.where((o) => o.id == id).firstOrNull;
  }

  SavedDesign? getDesignById(String? id) {
    if (id == null) return null;
    return _designs.where((d) => d.id == id).firstOrNull;
  }

  ShopProduct? getShopProductById(String? id) {
    if (id == null) return null;
    return _shopProducts.where((p) => p.id == id).firstOrNull;
  }

  List<OrderMessage> getMessagesForOrder(String orderId) {
    return List.unmodifiable(_messagesByOrder[orderId] ?? const []);
  }

  // -------------------------------------------------------------------------
  // Session Restore & Live Cloudflare D1 Hydration
  // -------------------------------------------------------------------------
  void _restorePersistedState() {
    final savedTheme = PlatformStorage.read(_kThemeKey);
    if (savedTheme == 'dark') {
      _themeMode = ThemeMode.dark;
      AppColors.isDark = true;
    } else {
      _themeMode = ThemeMode.light;
      AppColors.isDark = false;
    }
    if (!_apiClient.isConfigured) {
      final savedUrl = PlatformStorage.read(_kApiUrlKey);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        _apiClient.setBaseUrl(savedUrl);
      }
    }
    final savedToken = PlatformStorage.read(_kTokenKey);
    if (savedToken != null && savedToken.isNotEmpty) {
      _apiClient.setAuthToken(savedToken);
    }
    final savedUserJson = PlatformStorage.read(_kUserKey);
    if (savedUserJson != null && savedUserJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(savedUserJson) as Map<String, dynamic>;
        _currentUser = AppUser.fromApiJson(decoded);
      } catch (_) {}
    }
  }

  void _persistSession(AppUser? user, {String? token}) {
    if (user == null) {
      PlatformStorage.delete(_kUserKey);
      PlatformStorage.delete(_kTokenKey);
      _apiClient.setAuthToken(null);
      return;
    }
    PlatformStorage.write(_kUserKey, jsonEncode(user.toJson()));
    if (token != null) {
      PlatformStorage.write(_kTokenKey, token);
      _apiClient.setAuthToken(token);
    }
  }

  /// Hydrates shop products, saved designs, orders, and chat threads from
  /// the Cloudflare Workers + D1 `/api/bootstrap` endpoint if configured.
  Future<bool> syncWithBackend({bool silent = false}) async {
    if (!_apiClient.isConfigured) {
      _isBackendConnected = false;
      _lastSyncMessage = 'Running in offline demo mode';
      if (!silent) notifyListeners();
      return false;
    }

    _isSyncing = true;
    if (!silent) notifyListeners();

    try {
      final data = await _apiClient.getJson('/api/bootstrap');
      if (data == null) {
        _isBackendConnected = false;
        _lastSyncMessage = 'No response from Worker';
        return false;
      }

      if (data['studioConfig'] is Map<String, dynamic>) {
        _studioConfig = StudioConfig.fromApiJson(
          data['studioConfig'] as Map<String, dynamic>,
          resolveFileUrl: _apiClient.resolveFileUrl,
        ).copyWith(gcashQrBytes: _studioConfig.gcashQrBytes);
      }

      if (data['shopProducts'] is List) {
        final remoteProducts = (data['shopProducts'] as List)
            .whereType<Map<String, dynamic>>()
            .map(ShopProduct.fromApiJson)
            .toList();
        if (remoteProducts.isNotEmpty) {
          _shopProducts
            ..clear()
            ..addAll(remoteProducts);
        }
      }

      // Only hydrate private designs/orders/messages for authenticated users
      if (data['user'] is Map<String, dynamic>) {
        _currentUser =
            AppUser.fromApiJson(data['user'] as Map<String, dynamic>);
        _persistSession(_currentUser);
        final activeUserId = _currentUser!.id;

        if (data['designs'] is List) {
          final localDesignMap = {for (final d in _designs) d.id: d};
          final remoteDesigns = (data['designs'] as List)
              .whereType<Map<String, dynamic>>()
              .map((row) {
            final r2Key = row['r2_object_key'] as String?;
            final remote = SavedDesign.fromApiJson(
              row,
              resolvedFileUrl: _apiClient.resolveFileUrl(r2Key),
            );
            final local = localDesignMap[remote.id];
            return local == null
                ? remote
                : remote.copyWith(
                    previewBytes: local.previewBytes,
                    rawFileBytes: local.rawFileBytes,
                    stlMesh: local.stlMesh,
                  );
          }).toList();
          _designs
            ..clear()
            ..addAll(remoteDesigns);
        }

        if (data['orders'] is List) {
          final localOrderMap = {for (final o in _orders) o.id: o};
          final remoteOrders = (data['orders'] as List)
              .whereType<Map<String, dynamic>>()
              .map((row) {
            final remote = PrintOrder.fromApiJson(
              row,
              currentUserId: activeUserId,
              resolveFileUrl: _apiClient.resolveFileUrl,
            );
            final local = localOrderMap[remote.id];
            return local == null
                ? remote
                : remote.copyWith(
                    customerFileBytes: local.customerFileBytes,
                    revisedFileBytes: local.revisedFileBytes,
                    revisedStlMesh: local.revisedStlMesh,
                    finalDeliveryBytes: local.finalDeliveryBytes,
                    pickupProofBytes: local.pickupProofBytes,
                  );
          }).toList();
          _orders
            ..clear()
            ..addAll(remoteOrders);
        }

        if (data['messages'] is List) {
          final grouped = <String, List<OrderMessage>>{};
          for (final row in (data['messages'] as List)
              .whereType<Map<String, dynamic>>()) {
            final msg = OrderMessage.fromApiJson(row);
            grouped.putIfAbsent(msg.orderId, () => []).add(msg);
          }
          _messagesByOrder
            ..clear()
            ..addAll(grouped);
        }
      }

      _isBackendConnected = true;
      _lastSyncedAt = DateTime.now();
      _lastSyncMessage = 'Synced live with Cloudflare D1';
      return true;
    } catch (e) {
      _isBackendConnected = false;
      _lastSyncMessage = 'Worker unreachable — using local data';
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Lightweight live chat refresh for an active Order Chat screen.
  Future<bool> syncOrderMessages(String orderId) async {
    if (!_apiClient.isConfigured || !hasRegisteredAccount) return false;
    try {
      final res = await _apiClient.getJson('/api/orders/$orderId/messages');
      final items = res?['items'];
      if (items is List) {
        final fetched = items
            .whereType<Map<String, dynamic>>()
            .map(OrderMessage.fromApiJson)
            .toList();
        final current = _messagesByOrder[orderId] ?? const [];
        final changed = fetched.length != current.length ||
            (fetched.isNotEmpty &&
                current.isNotEmpty &&
                (fetched.last.id != current.last.id ||
                    fetched.last.proofApproved != current.last.proofApproved));
        if (changed) {
          _messagesByOrder[orderId] = fetched;
          _lastSyncedAt = DateTime.now();
          notifyListeners();
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  /// Connects to a local (`http://127.0.0.1:8787`) or deployed Cloudflare Worker
  /// URL at runtime, persists it in localStorage, and syncs live D1 data.
  Future<bool> connectBackend(String url) async {
    final trimmed = url.trim();
    _apiClient.setBaseUrl(trimmed);
    if (trimmed.isEmpty) {
      PlatformStorage.delete(_kApiUrlKey);
      _isBackendConnected = false;
      _lastSyncMessage = 'Switched to offline demo mode';
      notifyListeners();
      return false;
    }
    PlatformStorage.write(_kApiUrlKey, trimmed);
    return syncWithBackend();
  }

  // -------------------------------------------------------------------------
  // Auth & Role Access (Dedicated Admin Account; Clean Guest Mode)
  // -------------------------------------------------------------------------
  static const _dedicatedAdminEmail = 'admin@mmrprinting.ph';
  static const _offlineAdminPassword = String.fromEnvironment(
    'ADMIN_DEMO_PASSWORD',
    defaultValue: 'mmrprint2026',
  );

  String _extractApiError(ApiException err, String fallback) {
    try {
      final decoded = jsonDecode(err.body);
      if (decoded is Map<String, dynamic> && decoded['error'] is String) {
        return decoded['error'] as String;
      }
    } catch (_) {}
    return fallback;
  }

  /// Signs in via live Cloudflare D1 PBKDF2 auth when configured, or verifies
  /// dedicated Admin Studio credentials offline. Returns an error message on
  /// failure, or `null` when sign-in succeeds.
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) {
      return 'Enter a valid email address.';
    }
    if (password.isEmpty) {
      return 'Enter your password.';
    }

    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.postJson('/api/auth/sign-in', {
          'email': normalized,
          'password': password,
        });
        if (res != null && res['user'] is Map<String, dynamic>) {
          _currentUser =
              AppUser.fromApiJson(res['user'] as Map<String, dynamic>);
          _persistSession(_currentUser, token: res['token'] as String?);
          _isBackendConnected = true;
          notifyListeners();
          await syncWithBackend();
          return null;
        }
        return 'Unable to sign in. Please try again.';
      } on ApiException catch (e) {
        return _extractApiError(e, 'Invalid email or password.');
      } catch (_) {
        // Network unreachable — fall through to strict offline check
      }
    }

    // Strict offline authentication for the dedicated Admin Studio account
    if (normalized == _dedicatedAdminEmail) {
      if (password != _offlineAdminPassword) {
        return 'Invalid email or password.';
      }
      _currentUser = const AppUser(
        id: 'usr_admin',
        fullName: 'MMR Studio Admin',
        email: _dedicatedAdminEmail,
        role: UserRole.admin,
        customerTag: 'Studio',
      );
      _persistSession(_currentUser);
      notifyListeners();
      return null;
    }

    _currentUser = AppUser(
      id: 'usr_michael',
      fullName: normalized == 'michael@example.com'
          ? 'Michael Alcantara'
          : normalized.split('@').first,
      email: normalized,
      role: UserRole.customer,
      customerTag:
          normalized == 'michael@example.com' ? 'Repeat buyer' : 'Customer',
    );
    _persistSession(_currentUser);
    notifyListeners();
    return null;
  }

  /// Registers a new customer account (never Admin) and initializes a clean
  /// personal workspace. Returns an error message on failure, or `null` on success.
  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty || !cleanEmail.contains('@') || password.length < 6) {
      return 'Full name, valid email, and password (6+ chars) are required.';
    }
    if (cleanEmail == _dedicatedAdminEmail) {
      return 'This email is reserved for the Studio Admin account.';
    }

    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.postJson('/api/auth/sign-up', {
          'fullName': cleanName,
          'email': cleanEmail,
          'password': password,
        });
        if (res != null && res['user'] is Map<String, dynamic>) {
          _currentUser =
              AppUser.fromApiJson(res['user'] as Map<String, dynamic>);
          _persistSession(_currentUser, token: res['token'] as String?);
          _designs.clear();
          _orders.clear();
          _messagesByOrder.clear();
          _bagQuantities.clear();
          _isBackendConnected = true;
          notifyListeners();
          await syncWithBackend();
          return null;
        }
      } on ApiException catch (e) {
        return _extractApiError(e, 'Could not create account.');
      } catch (_) {}
    }

    _currentUser = AppUser(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      fullName: cleanName,
      email: cleanEmail,
      role: UserRole.customer,
      customerTag: 'New customer',
    );
    // New customer starts with a clean workspace (no sample data)
    _designs.clear();
    _orders.removeWhere((o) => o.isCurrentCustomer);
    _bagQuantities.clear();
    _persistSession(_currentUser);
    notifyListeners();
    return null;
  }

  /// Enters Guest browsing mode named "Guest" with zero sample orders/designs.
  void continueAsGuest() {
    _currentUser = const AppUser(
      id: 'usr_guest',
      fullName: 'Guest',
      email: '',
      role: UserRole.guest,
      customerTag: 'Guest account',
    );
    _bagQuantities.clear();
    _persistSession(null);
    notifyListeners();
  }

  void signOut() {
    _currentUser = null;
    _bagQuantities.clear();
    _persistSession(null);
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Production Admin Studio Settings, Password Update & Demo Data Cleanup
  // -------------------------------------------------------------------------
  Future<String?> updateStudioConfig(StudioConfig next) async {
    _studioConfig = next;
    notifyListeners();
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.putJson('/api/admin/studio/config', {
          'studioName': next.studioName,
          'studioAddress': next.studioAddress,
          'studioHours': next.studioHours,
          'contactPhone': next.contactPhone,
          'gcashAccountName': next.gcashAccountName,
          'gcashNumber': next.gcashNumber,
          'facebookUrl': next.facebookUrl,
          'instagramUrl': next.instagramUrl,
          'tiktokUrl': next.tiktokUrl,
          'messengerUrl': next.messengerUrl,
          'socialHandle': next.socialHandle,
        });
        if (res?['studioConfig'] is Map<String, dynamic>) {
          _studioConfig = StudioConfig.fromApiJson(
            res!['studioConfig'] as Map<String, dynamic>,
            resolveFileUrl: _apiClient.resolveFileUrl,
          ).copyWith(gcashQrBytes: next.gcashQrBytes);
          notifyListeners();
        }
        return null;
      } on ApiException catch (e) {
        return _extractApiError(e, 'Could not update studio settings.');
      } catch (_) {
        return 'Saved locally (Cloudflare unreachable).';
      }
    }
    return null;
  }

  Future<String?> uploadGcashQrImage({
    required Uint8List bytes,
    required String fileName,
    String contentType = 'image/png',
  }) async {
    _studioConfig = _studioConfig.copyWith(gcashQrBytes: bytes);
    notifyListeners();
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.putBinary(
          '/api/admin/studio/gcash-qr',
          bytes: bytes,
          contentType: contentType,
          fileName: fileName,
        );
        if (res?['studioConfig'] is Map<String, dynamic>) {
          _studioConfig = StudioConfig.fromApiJson(
            res!['studioConfig'] as Map<String, dynamic>,
            resolveFileUrl: _apiClient.resolveFileUrl,
          ).copyWith(gcashQrBytes: bytes);
          notifyListeners();
        }
        return null;
      } on ApiException catch (e) {
        return _extractApiError(e, 'Could not upload GCash QR image.');
      } catch (_) {
        return 'Loaded locally (Cloudflare unreachable).';
      }
    }
    return null;
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 8) {
      return 'New password must be at least 8 characters.';
    }
    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/auth/change-password', {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        });
        return null;
      } on ApiException catch (e) {
        return _extractApiError(e, 'Could not update password.');
      } catch (_) {
        return 'Worker unreachable — password unchanged.';
      }
    }
    return null;
  }

  Future<String?> resetDemoData() async {
    const demoOrderIds = {
      'ord_0241',
      'ord_0243',
      'ord_0238',
      'ord_0235',
      'ord_0229',
      'ord_0244',
      'ord_0239',
    };
    const demoDesignIds = {
      'des_wave',
      'des_campus_tee',
      'des_keycap',
      'des_sensor',
      'des_rover_blend',
    };

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/admin/reset-demo-data', {});
      } on ApiException catch (e) {
        return _extractApiError(e, 'Could not clear demo data.');
      } catch (_) {
        return 'Worker unreachable — could not clear remote D1 demo data.';
      }
    }

    _orders.removeWhere((o) => demoOrderIds.contains(o.id));
    for (final id in demoOrderIds) {
      _messagesByOrder.remove(id);
    }
    _designs.removeWhere((d) => demoDesignIds.contains(d.id));
    notifyListeners();
    return null;
  }

  // -------------------------------------------------------------------------
  // New Print Wizard & Saved Designs (+ Real R2 Upload)
  // -------------------------------------------------------------------------
  void selectQuoteService(PrintServiceType serviceType) {
    final matchingDesign =
        _designs.where((d) => d.serviceType == serviceType).firstOrNull ??
            (serviceType.is3dFamily
                ? _designs.where((d) => d.serviceType.is3dFamily).firstOrNull
                : null);
    _quoteDraft = QuoteDraft(
      serviceType: serviceType,
      selectedDesignId: matchingDesign?.id,
      filamentOrColor:
          serviceType.is3dFamily ? 'Ice Blue PLA' : 'Jet Black',
      placement: serviceType.is3dFamily ? '' : 'Chest',
      quantity: _quoteDraft.quantity,
      notes: _quoteDraft.notes,
      deliveryMode:
          matchingDesign?.deliveryMode ?? _quoteDraft.deliveryMode,
      polishGoals: matchingDesign != null && matchingDesign.polishGoals.isNotEmpty
          ? matchingDesign.polishGoals
          : _quoteDraft.polishGoals,
    );
    notifyListeners();
  }

  void selectQuoteDesign(String designId) {
    final design = getDesignById(designId);
    _quoteDraft = _quoteDraft.copyWith(
      selectedDesignId: designId,
      serviceType: design?.serviceType ?? _quoteDraft.serviceType,
      filamentOrColor: design?.colorOption ?? _quoteDraft.filamentOrColor,
      placement: design?.placement ?? _quoteDraft.placement,
      deliveryMode: design?.deliveryMode ?? _quoteDraft.deliveryMode,
      polishGoals: design != null && design.polishGoals.isNotEmpty
          ? design.polishGoals
          : _quoteDraft.polishGoals,
    );
    notifyListeners();
  }

  void updateQuoteDeliveryMode(DesignDeliveryMode mode) {
    _quoteDraft = _quoteDraft.copyWith(deliveryMode: mode);
    notifyListeners();
  }

  void toggleQuotePolishGoal(String goal) {
    final next = List<String>.from(_quoteDraft.polishGoals);
    if (next.contains(goal)) {
      if (next.length > 1) next.remove(goal);
    } else {
      next.add(goal);
    }
    _quoteDraft = _quoteDraft.copyWith(polishGoals: next);
    notifyListeners();
  }

  void updateQuoteQuantity(int delta) {
    final next = (_quoteDraft.quantity + delta).clamp(1, 99);
    _quoteDraft = _quoteDraft.copyWith(quantity: next);
    notifyListeners();
  }

  void updateQuoteColor(String colorOption) {
    _quoteDraft = _quoteDraft.copyWith(filamentOrColor: colorOption);
    notifyListeners();
  }

  void updateQuotePlacement(String placement) {
    _quoteDraft = _quoteDraft.copyWith(placement: placement);
    notifyListeners();
  }

  void updateDesignOption(
    String designId, {
    String? colorOption,
    String? placement,
  }) {
    final idx = _designs.indexWhere((d) => d.id == designId);
    if (idx == -1) return;
    _designs[idx] = _designs[idx].copyWith(
      colorOption: colorOption,
      placement: placement,
    );
    notifyListeners();
  }

  Future<SavedDesign> addDesign({
    required String title,
    required PrintServiceType serviceType,
    required String colorOption,
    String? placement,
    String notes = '',
    String? fileName,
    String? fileFormat,
    String? fileSizeLabel,
    Uint8List? fileBytes,
    String? mimeType,
    ParsedStlMesh? parsedStl,
    DesignDeliveryMode deliveryMode = DesignDeliveryMode.polishAndPrint,
    List<String> polishGoals = const [],
  }) async {
    final isPolish = serviceType == PrintServiceType.designPolish;
    final is3d = serviceType.is3dFamily;
    final resolvedFormat = (fileFormat != null && fileFormat.isNotEmpty)
        ? fileFormat.toUpperCase()
        : (isPolish ? 'BLEND' : (is3d ? 'STL' : 'PNG'));
    final resolvedFileName = fileName ??
        '${title.trim().replaceAll(RegExp(r'\s+'), '_')}.${resolvedFormat.toLowerCase()}';
    final resolvedSize = fileSizeLabel ??
        (isPolish ? '6.4 MB' : (is3d ? '3.8 MB' : '2.4 MB'));
    final resolvedDims = parsedStl?.formattedDimensions ??
        (resolvedFormat == 'BLEND'
            ? 'Blender scene · Studio prep queued'
            : (is3d ? '96 × 72 × 84 mm' : '300 DPI · Transparent background'));
    final isImageBytes = fileBytes != null &&
        (resolvedFormat == 'PNG' ||
            resolvedFormat == 'JPG' ||
            resolvedFormat == 'JPEG');
    final resolvedRawBytes = fileBytes ??
        (resolvedFormat == 'BLEND'
            ? StlMeshParser.buildDemoBlendBytes(title.trim())
            : null);
    final effectiveGoals = isPolish && polishGoals.isEmpty
        ? const ['Make print-ready', 'Add details / flourish']
        : polishGoals;

    var design = SavedDesign(
      id: 'des_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      serviceType: serviceType,
      fileFormat: resolvedFormat,
      specSummary: isPolish
          ? '$resolvedFormat · ${deliveryMode.label}'
          : (is3d
              ? '$resolvedFormat · $resolvedDims'
              : '$resolvedFormat · 300 DPI · ${placement ?? 'Chest'} Print'),
      materialOrFabric: isPolish
          ? (deliveryMode == DesignDeliveryMode.digitalOnly
              ? 'Digital 3D (.STL / .BLEND)'
              : 'Blender Prep + PLA+')
          : (is3d ? 'PLA+' : '100% Cotton'),
      dimensionsOrDpi: resolvedDims,
      fileSizeLabel: resolvedSize,
      savedAgoLabel: 'Just now',
      colorOption: colorOption,
      placement: placement,
      notes: notes.trim(),
      verifiedLabel: resolvedFormat == 'BLEND'
          ? 'Blender source (.blend)'
          : (parsedStl != null
              ? 'Manifold mesh (${parsedStl.triangleSummary})'
              : (is3d ? 'Manifold mesh' : 'High-res artwork')),
      verifiedSubtitle: resolvedFormat == 'BLEND'
          ? 'Apokon Studio will edit & send 3D proof'
          : (is3d ? 'Ready for slicing' : '300 DPI · Ready for print'),
      previewBytes: isImageBytes ? fileBytes : null,
      rawFileName: resolvedFileName,
      rawFileBytes: resolvedRawBytes,
      stlMesh: parsedStl,
      deliveryMode: deliveryMode,
      polishGoals: effectiveGoals,
    );

    if (_apiClient.isConfigured) {
      try {
        final created = await _apiClient.postJson('/api/designs', {
          'userId': _currentUser?.id ?? 'usr_michael',
          'title': design.title,
          'serviceType': design.serviceType.apiValue,
          'fileFormat': design.fileFormat,
          'specSummary': design.specSummary,
          'materialOrFabric': design.materialOrFabric,
          'dimensionsOrDpi': design.dimensionsOrDpi,
          'fileSizeLabel': design.fileSizeLabel,
          'colorOption': design.colorOption,
          'placement': design.placement,
          'notes': design.notes,
          'deliveryMode': design.deliveryMode.apiValue,
          'polishGoals': design.polishGoals,
        });
        final remoteItem = created?['item'] as Map<String, dynamic>?;
        final remoteId = remoteItem?['id'] as String?;
        if (remoteId != null) {
          String? remoteFileUrl;
          if (resolvedRawBytes != null && resolvedRawBytes.isNotEmpty) {
            final upload = await _apiClient.putBinary(
              '/api/designs/$remoteId/file',
              bytes: resolvedRawBytes,
              contentType: mimeType ?? 'application/octet-stream',
              fileName: resolvedFileName,
            );
            remoteFileUrl = _apiClient.resolveFileUrl(
              upload?['fileUrl'] as String? ?? upload?['key'] as String?,
            );
          }
          design = SavedDesign.fromApiJson(
            remoteItem!,
            resolvedFileUrl: remoteFileUrl,
          ).copyWith(
            previewBytes: isImageBytes ? fileBytes : null,
            rawFileName: resolvedFileName,
            rawFileBytes: resolvedRawBytes,
            stlMesh: parsedStl,
            deliveryMode: deliveryMode,
            polishGoals: effectiveGoals,
          );
          _isBackendConnected = true;
        }
      } catch (_) {}
    }

    _designs.insert(0, design);
    _quoteDraft = _quoteDraft.copyWith(
      serviceType: serviceType,
      selectedDesignId: design.id,
      filamentOrColor: colorOption,
      placement: placement ?? 'Chest',
      notes: notes.trim(),
      deliveryMode: deliveryMode,
      polishGoals: effectiveGoals,
    );
    notifyListeners();
    return design;
  }

  Future<PrintOrder> submitQuoteRequest() async {
    final design = getDesignById(_quoteDraft.selectedDesignId);
    final title = design?.title ?? 'Custom Print';
    final qty = _quoteDraft.quantity;
    final nextNum = 245 + _orders.length;
    final isPolish = _quoteDraft.serviceType == PrintServiceType.designPolish;
    final is3d = _quoteDraft.serviceType.is3dFamily;
    final deliveryMode = isPolish
        ? _quoteDraft.deliveryMode
        : DesignDeliveryMode.polishAndPrint;
    final goals = isPolish
        ? (_quoteDraft.polishGoals.isNotEmpty
            ? _quoteDraft.polishGoals
            : const ['Make print-ready', 'Add details / flourish'])
        : const <String>[];

    final unitPrice = isPolish
        ? (deliveryMode == DesignDeliveryMode.digitalOnly ? 350 : 549)
        : (is3d ? 279 : 349);
    final totalPrice = isPolish && deliveryMode == DesignDeliveryMode.digitalOnly
        ? unitPrice
        : unitPrice * qty;

    final sourceFileName = design?.rawFileName ??
        (isPolish
            ? '${title.replaceAll(RegExp(r'\s+'), '_')}.blend'
            : null);
    final sourceBytes = design?.rawFileBytes ??
        (isPolish ? StlMeshParser.buildDemoBlendBytes(title) : null);

    final initialMessage = isPolish
        ? 'Hi MMR Printing! Sent $sourceFileName for 3D Design & Polish (${deliveryMode.label}). Goals: ${goals.join(', ')}.${_quoteDraft.notes.isNotEmpty ? ' Note: ${_quoteDraft.notes}' : ''}'
        : 'Hi MMR Printing! Requesting a quote for $title ($qty ${qty == 1 ? 'unit' : 'units'}) — ${_quoteDraft.filamentOrColor}.';
    final specSummary = isPolish
        ? '${deliveryMode.label} · ${design?.fileFormat ?? 'BLEND'}'
        : (is3d
            ? '$qty× ${_quoteDraft.filamentOrColor}'
            : '$qty× ${_quoteDraft.filamentOrColor} (${_quoteDraft.placement})');

    var order = PrintOrder(
      id: 'ord_0$nextNum',
      orderCode: 'MMR-0$nextNum',
      customerName: _currentUser?.fullName ?? 'Michael A.',
      customerInitials: _currentUser?.initials ?? 'MA',
      customerBadge: _currentUser?.customerTag ?? 'Repeat buyer',
      title: title,
      serviceType: _quoteDraft.serviceType,
      specSummary: specSummary,
      quantity: isPolish && deliveryMode == DesignDeliveryMode.digitalOnly
          ? 1
          : qty,
      pricePhp: totalPrice,
      status: isPolish ? OrderStatus.proofReview : OrderStatus.quoted,
      etaOrNote: isPolish
          ? 'Blender file received · Studio refining model'
          : 'Quote request sent · Awaiting studio confirmation',
      pickupCode: '#0$nextNum',
      assignedStation: is3d
          ? 'Bambu Lab P1S · Bay 02'
          : 'DTF Heat Press · Station A',
      printSubstage: is3d ? 'Slicing' : 'Pre-Press',
      printProgressPct: 0,
      layerProgressLabel: isPolish
          ? 'In Blender studio refinement'
          : (is3d
              ? 'Queued for 3D slicing'
              : 'Queued for apparel heat-press setup'),
      proofVersion: isPolish ? 'Source .blend' : 'Proof v1',
      proofNote: isPolish
          ? 'Customer requested: ${goals.join(', ')}. Download the .blend file, polish in Blender, and upload a revised .stl for live 3D review.'
          : (is3d
              ? 'Awaiting 3D mesh manifold & filament verification.'
              : 'Awaiting 300 DPI artwork & shirt placement verification.'),
      unreadCount: 1,
      lastActivityLabel: 'Just now',
      threadTag: isPolish ? '3D Polish (.blend)' : 'New quote',
      deliveryMode: deliveryMode,
      polishGoals: goals,
      customerFileName: sourceFileName,
      customerFileUrl: design?.remoteFileUrl,
      customerFileBytes: sourceBytes,
    );

    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.postJson('/api/orders', {
          'userId': _currentUser?.id ?? 'usr_michael',
          'customerName': order.customerName,
          'title': order.title,
          'serviceType': order.serviceType.apiValue,
          'specSummary': order.specSummary,
          'quantity': order.quantity,
          'pricePhp': order.pricePhp,
          'initialMessage': initialMessage,
          'deliveryMode': order.deliveryMode.apiValue,
          'polishGoals': order.polishGoals,
          'customerFileName': order.customerFileName,
        });
        if (res?['item'] is Map<String, dynamic>) {
          final remoteOrder = PrintOrder.fromApiJson(
            res!['item'] as Map<String, dynamic>,
            currentUserId: _currentUser?.id ?? 'usr_michael',
            resolveFileUrl: _apiClient.resolveFileUrl,
          );
          String? uploadedSourceUrl = remoteOrder.customerFileUrl;
          if (sourceBytes != null &&
              sourceBytes.isNotEmpty &&
              sourceFileName != null) {
            final up = await _apiClient.putBinary(
              '/api/orders/${remoteOrder.id}/files/source',
              bytes: sourceBytes,
              contentType: 'application/octet-stream',
              fileName: sourceFileName,
            );
            uploadedSourceUrl = _apiClient.resolveFileUrl(
              up?['fileUrl'] as String? ?? up?['key'] as String?,
            );
          }
          order = remoteOrder.copyWith(
            customerFileName: sourceFileName,
            customerFileUrl: uploadedSourceUrl,
            customerFileBytes: sourceBytes,
            deliveryMode: deliveryMode,
            polishGoals: goals,
          );
          _isBackendConnected = true;
        }
      } catch (_) {}
    }

    _orders.insert(0, order);
    _messagesByOrder[order.id] = [
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: order.id,
        isFromStudio: false,
        senderName: order.customerName,
        body: initialMessage,
        timestampLabel: 'Just now',
        cardKind: isPolish ? 'blend_source' : null,
        proofCardTitle: isPolish ? sourceFileName : null,
        proofCardSubtitle: isPolish
            ? '${deliveryMode.label} · ${goals.join(' · ')}'
            : null,
        attachmentFileName: sourceFileName,
      ),
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch + 1}',
        orderId: order.id,
        isFromStudio: true,
        senderName: 'MMR Printing',
        body: isPolish
            ? 'Received your Blender file ($sourceFileName)! Our studio artist will save it, polish it in Blender, and upload a live 3D revision here for your review.'
            : 'Got it! Our Apokon studio team received your file and will confirm pricing and proof shortly.',
        timestampLabel: 'Just now',
      ),
    ];
    _quoteDraft = const QuoteDraft();
    notifyListeners();
    return order;
  }

  // -------------------------------------------------------------------------
  // Ready-Made Shop & Bag Checkout
  // -------------------------------------------------------------------------
  void addToBag(String productId) {
    _bagQuantities[productId] = (_bagQuantities[productId] ?? 0) + 1;
    notifyListeners();
  }

  void addToBagQuantity(String productId, int quantity) {
    if (quantity <= 0) return;
    _bagQuantities[productId] = (_bagQuantities[productId] ?? 0) + quantity;
    notifyListeners();
  }

  Future<PrintOrder> orderShopProductNow(
    ShopProduct product, {
    required int quantity,
    required String selectedOption,
  }) async {
    final qty = quantity.clamp(1, 99);
    final total = product.pricePhp * qty;
    final nextNum = 245 + _orders.length;

    final is3dProduct = product.serviceType.is3dFamily;
    var order = PrintOrder(
      id: 'ord_0$nextNum',
      orderCode: 'MMR-0$nextNum',
      customerName: _currentUser?.fullName ?? 'Michael A.',
      customerInitials: _currentUser?.initials ?? 'MA',
      customerBadge: _currentUser?.customerTag ?? 'Repeat buyer',
      title: product.title,
      serviceType: product.serviceType,
      specSummary: '$qty× $selectedOption · ${product.materialSpec}',
      quantity: qty,
      pricePhp: total,
      status: OrderStatus.quoted,
      etaOrNote: 'Ready-made order received · Apokon pickup',
      pickupCode: '#0$nextNum',
      assignedStation: is3dProduct
          ? 'Bambu Lab P1S · Bay 02'
          : 'DTF Heat Press · Station A',
      printSubstage: is3dProduct ? 'Slicing' : 'Pre-Press',
      layerProgressLabel: is3dProduct
          ? 'Queued for 3D slicing'
          : 'Queued for DTF heat press',
      proofNote: is3dProduct
          ? 'Ready-made 3D template verified for slicing.'
          : 'Ready-made apparel template verified for DTF transfer.',
      unreadCount: 0,
      lastActivityLabel: 'Just now',
      threadTag: 'Ready-made',
    );

    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.postJson('/api/shop/checkout', {
          'items': [
            {'productId': product.id, 'quantity': qty},
          ],
          'customerName': order.customerName,
        });
        if (res?['item'] is Map<String, dynamic>) {
          order = PrintOrder.fromApiJson(
            res!['item'] as Map<String, dynamic>,
            currentUserId: _currentUser?.id ?? 'usr_michael',
            resolveFileUrl: _apiClient.resolveFileUrl,
          );
          _isBackendConnected = true;
        }
      } catch (_) {}
    }

    _orders.insert(0, order);
    _messagesByOrder[order.id] = [
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: order.id,
        isFromStudio: true,
        senderName: 'MMR Printing',
        body:
            'Thanks for ordering ${product.title} ($qty× $selectedOption · ₱$total)! We will message you here as soon as it is ready for Apokon Studio pickup.',
        timestampLabel: 'Just now',
      ),
    ];
    notifyListeners();
    return order;
  }

  void decrementFromBag(String productId) {
    final current = _bagQuantities[productId] ?? 0;
    if (current <= 1) {
      _bagQuantities.remove(productId);
    } else {
      _bagQuantities[productId] = current - 1;
    }
    notifyListeners();
  }

  Future<PrintOrder?> checkoutBag() async {
    if (_bagQuantities.isEmpty) return null;
    final itemsPayload = _bagQuantities.entries
        .map((e) => {'productId': e.key, 'quantity': e.value})
        .toList();
    final firstEntry = _bagQuantities.entries.first;
    final firstProduct =
        _shopProducts.where((p) => p.id == firstEntry.key).firstOrNull;
    final itemCount = totalBagItems;
    final total = totalBagPricePhp;
    final nextNum = 245 + _orders.length;
    final title = itemCount == 1
        ? (firstProduct?.title ?? 'Ready-Made Order')
        : '${firstProduct?.title ?? 'Ready-Made'} + ${itemCount - 1} more';

    var order = PrintOrder(
      id: 'ord_0$nextNum',
      orderCode: 'MMR-0$nextNum',
      customerName: _currentUser?.fullName ?? 'Michael A.',
      customerInitials: _currentUser?.initials ?? 'MA',
      customerBadge: _currentUser?.customerTag ?? 'Repeat buyer',
      title: title,
      serviceType:
          firstProduct?.serviceType ?? PrintServiceType.tshirtPrinting,
      specSummary:
          '$itemCount ${itemCount == 1 ? 'item' : 'items'} · Ready-made shop',
      quantity: itemCount,
      pricePhp: total,
      status: OrderStatus.quoted,
      etaOrNote: 'Ready-made order received · Apokon pickup',
      pickupCode: '#0$nextNum',
      unreadCount: 0,
      lastActivityLabel: 'Just now',
      threadTag: 'Ready-made',
    );

    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.postJson('/api/shop/checkout', {
          'items': itemsPayload,
          'customerName': order.customerName,
        });
        if (res?['item'] is Map<String, dynamic>) {
          order = PrintOrder.fromApiJson(
            res!['item'] as Map<String, dynamic>,
            currentUserId: _currentUser?.id ?? 'usr_michael',
          );
          _isBackendConnected = true;
        }
      } catch (_) {}
    }

    _orders.insert(0, order);
    _messagesByOrder[order.id] = [
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: order.id,
        isFromStudio: true,
        senderName: 'MMR Printing',
        body:
            'Thanks for ordering ${order.title} (₱${order.pricePhp})! We will message you when your items are ready for Apokon pickup.',
        timestampLabel: 'Just now',
      ),
    ];
    _bagQuantities.clear();
    notifyListeners();
    return order;
  }

  Future<PrintOrder> reorderExisting(PrintOrder source) async {
    final nextNum = 245 + _orders.length;
    final is3d = source.serviceType.is3dFamily;
    var order = PrintOrder(
      id: 'ord_0$nextNum',
      orderCode: 'MMR-0$nextNum',
      customerName: source.customerName,
      customerInitials: source.customerInitials,
      customerBadge: source.customerBadge,
      title: source.title,
      serviceType: source.serviceType,
      specSummary: source.specSummary,
      quantity: source.quantity,
      pricePhp: source.pricePhp,
      status: OrderStatus.quoted,
      etaOrNote: 'Reorder requested · Confirming batch',
      pickupCode: '#0$nextNum',
      paymentStatus: 'Pending payment',
      assignedStation: is3d
          ? 'Bambu Lab P1S · Bay 02'
          : 'DTF Heat Press · Station A',
      printSubstage: is3d ? 'Slicing' : 'Pre-Press',
      printProgressPct: 0,
      layerProgressLabel: is3d
          ? 'Reorder queued for 3D slicing'
          : 'Reorder queued for heat-press setup',
      proofNote: is3d
          ? 'Reorder of verified 3D model specs (${source.specSummary}).'
          : 'Reorder of verified apparel print specs (${source.specSummary}).',
      customerFileName: source.customerFileName,
      customerFileUrl: source.customerFileUrl,
      customerFileBytes: source.customerFileBytes,
      revisedFileName: is3d ? source.revisedFileName : null,
      revisedFileUrl: is3d ? source.revisedFileUrl : null,
      revisedFileBytes: is3d ? source.revisedFileBytes : null,
      revisedStlMesh: is3d ? source.revisedStlMesh : null,
      lastActivityLabel: 'Just now',
      threadTag: 'Reorder',
    );

    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.postJson('/api/orders', {
          'title': order.title,
          'serviceType': order.serviceType.apiValue,
          'specSummary': order.specSummary,
          'quantity': order.quantity,
          'pricePhp': order.pricePhp,
          'initialMessage': 'Reordering ${source.title} (${source.specSummary}).',
        });
        if (res?['item'] is Map<String, dynamic>) {
          order = PrintOrder.fromApiJson(
            res!['item'] as Map<String, dynamic>,
            currentUserId: _currentUser?.id ?? 'usr_michael',
          );
        }
      } catch (_) {}
    }

    _orders.insert(0, order);
    _messagesByOrder[order.id] = [
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: order.id,
        isFromStudio: false,
        senderName: order.customerName,
        body: 'Reordering ${source.title} (${source.specSummary}).',
        timestampLabel: 'Just now',
      ),
    ];
    notifyListeners();
    return order;
  }

  // -------------------------------------------------------------------------
  // Order Chat & Proof Actions
  // -------------------------------------------------------------------------
  Future<void> sendMessage(
    String orderId,
    String text, {
    required bool asStudio,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return;

    final list = _messagesByOrder.putIfAbsent(orderId, () => []);
    list.add(
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: orderId,
        isFromStudio: asStudio,
        senderName: asStudio
            ? 'MMR Printing'
            : (_currentUser?.fullName ?? 'Michael A.'),
        body: clean,
        timestampLabel: 'Now',
      ),
    );

    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(
        unreadCount: 0,
        lastActivityLabel: 'Now',
      );
    }
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/orders/$orderId/messages', {
          'senderRole': asStudio ? 'studio' : 'customer',
          'body': clean,
        });
        _isBackendConnected = true;
      } catch (_) {}
    }
  }

  Future<void> submitGcashReceipt(
    String orderId, {
    required String receiptName,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(
        paymentStatus: 'Paid · GCash',
      );
    }
    await sendMessage(
      orderId,
      'Uploaded GCash payment receipt ($receiptName) for verification.',
      asStudio: false,
    );
  }

  Future<void> approveCustomerProof(String orderId) async {
    final list = _messagesByOrder[orderId];
    if (list != null) {
      for (var i = 0; i < list.length; i++) {
        if (list[i].proofCardTitle != null) {
          list[i] = list[i].copyWith(proofApproved: true);
        }
      }
      list.add(
        OrderMessage(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          orderId: orderId,
          isFromStudio: true,
          senderName: 'MMR Printing',
          body: 'Proof v2 approved! Your order is now queued for printing.',
          timestampLabel: 'Now',
        ),
      );
    }

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/orders/$orderId/approve-proof', {});
        _isBackendConnected = true;
      } catch (_) {}
    }

    await updateOrderStatus(orderId, OrderStatus.printing);
  }

  // -------------------------------------------------------------------------
  // Blender 3D Design & Polish Studio Workflow:
  // Admin downloads .blend -> edits in Blender -> uploads .stl revision ->
  // Customer inspects in 3D & approves Design Agreement -> Admin delivers 3D model
  // -------------------------------------------------------------------------
  Future<ParsedStlMesh?> uploadOrder3dRevision(
    String orderId, {
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'model/stl',
    String? note,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return null;

    final current = _orders[idx];
    final ext = fileName.contains('.')
        ? fileName.substring(fileName.lastIndexOf('.') + 1).toUpperCase()
        : 'STL';
    final parsedMesh = StlMeshParser.parseModel(bytes, ext);
    final nextRev = current.revisionNumber + 1;
    final revLabel = 'Rev v$nextRev';
    final meshSummary = parsedMesh != null
        ? '${parsedMesh.formattedDimensions} · ${parsedMesh.triangleSummary}'
        : '$ext 3D revision ready';

    String? remoteUrl;
    if (_apiClient.isConfigured) {
      try {
        final upload = await _apiClient.putBinary(
          '/api/orders/$orderId/files/revision',
          bytes: bytes,
          contentType: mimeType,
          fileName: fileName,
        );
        remoteUrl = _apiClient.resolveFileUrl(
          upload?['fileUrl'] as String? ?? upload?['key'] as String?,
        );
        _isBackendConnected = true;
      } catch (_) {}
    }

    _orders[idx] = current.copyWith(
      status: OrderStatus.proofReview,
      etaOrNote: '$revLabel uploaded · Waiting for customer agreement',
      proofVersion: revLabel,
      proofNote: (note != null && note.trim().isNotEmpty)
          ? note.trim()
          : current.proofNote,
      revisedFileName: fileName,
      revisedFileUrl: remoteUrl ?? current.revisedFileUrl,
      revisedFileBytes: bytes,
      revisedStlMesh: parsedMesh ?? current.revisedStlMesh,
      revisionNumber: nextRev,
      agreementSigned: false,
      lastActivityLabel: 'Now',
      threadTag: revLabel,
    );

    final list = _messagesByOrder.putIfAbsent(orderId, () => []);
    list.add(
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: orderId,
        isFromStudio: true,
        senderName: 'MMR Printing',
        body: (note != null && note.trim().isNotEmpty)
            ? note.trim()
            : 'Uploaded $revLabel ($fileName) from Blender! Rotate and inspect the 3D model below, then tap Approve Design Agreement when you are happy with the changes.',
        timestampLabel: 'Now',
        cardKind: '3d_revision',
        proofCardTitle: '${current.title} · $revLabel',
        proofCardSubtitle: meshSummary,
        attachmentFileName: fileName,
        revisionNumber: nextRev,
      ),
    );
    notifyListeners();
    return parsedMesh;
  }

  Future<void> approveDesignAgreement(
    String orderId, {
    String? customerNote,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    final current = _orders[idx];

    final list = _messagesByOrder.putIfAbsent(orderId, () => []);
    for (var i = 0; i < list.length; i++) {
      if (list[i].cardKind == '3d_revision' || list[i].proofCardTitle != null) {
        list[i] = list[i].copyWith(proofApproved: true);
      }
    }

    final agreedLabel = current.revisionNumber > 0
        ? 'Rev v${current.revisionNumber}'
        : current.proofVersion;
    final extra = (customerNote != null && customerNote.trim().isNotEmpty)
        ? ' — "${customerNote.trim()}"'
        : '';

    list.add(
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: orderId,
        isFromStudio: false,
        senderName: current.customerName,
        body:
            'Design Agreement approved for $agreedLabel (${current.title}, ₱${current.pricePhp})$extra. Ready for final 3D model delivery${current.deliveryMode == DesignDeliveryMode.polishAndPrint ? ' & printing' : ''}.',
        timestampLabel: 'Now',
        cardKind: 'agreement',
        proofCardTitle: 'Design Agreement Confirmed · $agreedLabel',
        proofCardSubtitle:
            '${current.deliveryMode.label} · Agreed price ₱${current.pricePhp}',
        proofApproved: true,
        revisionNumber: current.revisionNumber,
      ),
    );

    _orders[idx] = current.copyWith(
      agreementSigned: true,
      etaOrNote: current.deliveryMode == DesignDeliveryMode.digitalOnly
          ? 'Design agreed · Studio preparing final 3D file'
          : 'Design agreed · Ready for final 3D delivery & printing',
      lastActivityLabel: 'Now',
      threadTag: 'Agreed · $agreedLabel',
    );
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/orders/$orderId/agreement', {
          'note': customerNote ?? '',
          'revisionNumber': current.revisionNumber,
        });
        _isBackendConnected = true;
      } catch (_) {}
    }
  }

  Future<void> deliverFinal3dModel(
    String orderId, {
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'model/stl',
    bool alsoStartPrinting = false,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    final current = _orders[idx];

    final ext = fileName.contains('.')
        ? fileName.substring(fileName.lastIndexOf('.') + 1).toUpperCase()
        : 'STL';
    final parsedMesh = StlMeshParser.parseModel(bytes, ext);

    String? remoteUrl;
    if (_apiClient.isConfigured) {
      try {
        final upload = await _apiClient.putBinary(
          '/api/orders/$orderId/files/final',
          bytes: bytes,
          contentType: mimeType,
          fileName: fileName,
        );
        remoteUrl = _apiClient.resolveFileUrl(
          upload?['fileUrl'] as String? ?? upload?['key'] as String?,
        );
        await _apiClient.postJson('/api/orders/$orderId/deliver-model', {
          'fileName': fileName,
          'alsoStartPrinting': alsoStartPrinting,
        });
        _isBackendConnected = true;
      } catch (_) {}
    }

    final nextStatus = alsoStartPrinting
        ? OrderStatus.printing
        : (current.deliveryMode == DesignDeliveryMode.digitalOnly
            ? OrderStatus.completed
            : OrderStatus.printing);

    _orders[idx] = current.copyWith(
      status: nextStatus,
      agreementSigned: true,
      finalModelDelivered: true,
      finalDeliveryFileName: fileName,
      finalDeliveryUrl: remoteUrl ?? current.finalDeliveryUrl,
      finalDeliveryBytes: bytes,
      revisedStlMesh: parsedMesh ?? current.revisedStlMesh,
      etaOrNote: nextStatus == OrderStatus.completed
          ? 'Final 3D model delivered digitally'
          : 'Final 3D model delivered · Queued for printing',
      lastActivityLabel: 'Now',
      threadTag: '3D Model Sent',
    );

    final list = _messagesByOrder.putIfAbsent(orderId, () => []);
    list.add(
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: orderId,
        isFromStudio: true,
        senderName: 'MMR Printing',
        body:
            'Your final print-ready 3D model ($fileName) is ready! Download it directly below or inspect it in 3D.${nextStatus == OrderStatus.printing ? ' We have also moved your order into the Apokon Studio printing queue.' : ''}',
        timestampLabel: 'Now',
        cardKind: 'final_delivery',
        proofCardTitle: 'Final 3D Model Ready · $fileName',
        proofCardSubtitle: parsedMesh != null
            ? '${parsedMesh.formattedDimensions} · ${parsedMesh.triangleSummary}'
            : 'Print-ready 3D delivery from Apokon Studio',
        proofApproved: true,
        attachmentFileName: fileName,
      ),
    );
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Admin Workflow Operations
  // -------------------------------------------------------------------------
  Future<void> updateOrderStatus(
    String orderId,
    OrderStatus newStatus, {
    String? etaOrNote,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;

    final defaultNote = switch (newStatus) {
      OrderStatus.quoted => 'Quote pending studio review',
      OrderStatus.proofReview => 'Proof ready for customer review',
      OrderStatus.printing => 'In production at Apokon Studio',
      OrderStatus.pickupReady => 'Ready at Apokon, Tagum',
      OrderStatus.completed => 'Released & picked up at Apokon Studio',
    };

    _orders[idx] = _orders[idx].copyWith(
      status: newStatus,
      etaOrNote: etaOrNote ?? defaultNote,
    );
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.patchJson('/api/orders/$orderId/status', {
          'status': newStatus.apiValue,
        });
        _isBackendConnected = true;
      } catch (_) {}
    }
  }

  void updateProofReviewState(
    String orderId, {
    List<bool>? preflightChecks,
    String? proofNote,
  }) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    _orders[idx] = _orders[idx].copyWith(
      preflightChecks: preflightChecks,
      proofNote: proofNote,
    );
    notifyListeners();

    if (_apiClient.isConfigured) {
      _apiClient
          .patchJson('/api/orders/$orderId/status', {
            'preflightChecks': ?preflightChecks,
            'proofNote': ?proofNote,
          })
          .ignore();
    }
  }

  void updatePrintingQueueState(
    String orderId, {
    String? assignedStation,
    String? printSubstage,
    List<bool>? qcChecks,
  }) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    final is3d = _orders[idx].serviceType.is3dFamily;
    final nextPct = switch (printSubstage) {
      'Slicing' || 'Pre-Press' => 20,
      'Printing' || 'Pressing' => 72,
      'Cooling / QC' || 'Curing / QC' => 100,
      _ => _orders[idx].printProgressPct,
    };
    final nextLayer = switch (printSubstage) {
      'Slicing' => 'Preparing G-code & supports · 20%',
      'Printing' => 'Layer 142 / 196 · Printing 72% · ~38m left',
      'Cooling / QC' => 'Layer 196 / 196 · Cooling & QC check · 100%',
      'Pre-Press' => 'Artwork alignment & platen warm-up · 20%',
      'Pressing' => 'DTF / Screen transfer heat pressing · 72%',
      'Curing / QC' => 'Heat cured & garment inspection complete · 100%',
      _ => _orders[idx].layerProgressLabel,
    };
    final effectiveLayer =
        printSubstage != null
            ? nextLayer
            : (is3d ? _orders[idx].layerProgressLabel : _orders[idx].layerProgressLabel);
    _orders[idx] = _orders[idx].copyWith(
      assignedStation: assignedStation,
      printSubstage: printSubstage,
      printProgressPct: nextPct,
      layerProgressLabel: effectiveLayer,
      qcChecks: qcChecks,
    );
    notifyListeners();

    if (_apiClient.isConfigured) {
      _apiClient
          .patchJson('/api/orders/$orderId/status', {
            'assignedStation': ?assignedStation,
            'printSubstage': ?printSubstage,
            'printProgressPct': nextPct,
            'layerProgressLabel': effectiveLayer,
            'qcChecks': ?qcChecks,
          })
          .ignore();
    }
  }

  // -------------------------------------------------------------------------
  // Counter Release Verification (Payment Confirm, Pickup Photo Proof & QR)
  // -------------------------------------------------------------------------
  Future<void> updateOrderPaymentStatus(
    String orderId,
    String paymentStatus,
  ) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    _orders[idx] = _orders[idx].copyWith(paymentStatus: paymentStatus);
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.patchJson('/api/orders/$orderId/payment', {
          'paymentStatus': paymentStatus,
        });
      } catch (_) {}
    }
  }

  Future<String?> uploadPickupPhotoProof(
    String orderId, {
    required Uint8List bytes,
    required String fileName,
    String contentType = 'image/jpeg',
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return 'Order not found.';
    final current = _orders[idx];

    String? remoteUrl;
    if (_apiClient.isConfigured) {
      try {
        final upload = await _apiClient.putBinary(
          '/api/orders/$orderId/files/pickup_proof',
          bytes: bytes,
          contentType: contentType,
          fileName: fileName,
        );
        remoteUrl = _apiClient.resolveFileUrl(
          upload?['fileUrl'] as String? ?? upload?['key'] as String?,
        );
      } on ApiException catch (e) {
        return _extractApiError(e, 'Could not upload pickup photo proof.');
      } catch (_) {}
    }

    final via = current.pickupQrVerified ? 'QR + Photo Proof' : 'Photo Proof';
    _orders[idx] = current.copyWith(
      pickupProofBytes: bytes,
      pickupProofUrl: remoteUrl ?? current.pickupProofUrl,
      pickupVerifiedVia: via,
    );
    notifyListeners();
    return null;
  }

  Future<String?> verifyPickupQrAndRelease(
    String orderId, {
    String? scannedPayload,
    bool completeRelease = false,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return 'Order not found.';
    final current = _orders[idx];

    var qrVerified = current.pickupQrVerified;
    if (scannedPayload != null && scannedPayload.trim().isNotEmpty) {
      final raw = scannedPayload.trim().toUpperCase();
      final matchesOrder = raw.contains(current.orderCode.toUpperCase()) ||
          raw.contains(current.pickupCode.toUpperCase()) ||
          raw == current.id.toUpperCase();
      if (!matchesOrder) {
        return 'QR code does not match ${current.orderCode} (${current.pickupCode}).';
      }
      if (!current.isPaid) {
        return 'Order ${current.orderCode} is not paid yet (${current.paymentStatus}). Mark paid before releasing.';
      }
      qrVerified = true;
    }

    if (completeRelease && !current.isPaid) {
      return 'Confirm payment as Paid before releasing this order.';
    }

    final via = (qrVerified && current.hasPickupPhotoProof)
        ? 'QR + Photo Proof'
        : (qrVerified
            ? 'Paid QR Verified'
            : (current.hasPickupPhotoProof ? 'Photo Proof' : 'Counter Verified'));

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/orders/$orderId/verify-pickup', {
          'scannedPayload': ?scannedPayload,
          'completeRelease': completeRelease,
          'verifiedVia': via,
        });
      } on ApiException catch (e) {
        return _extractApiError(e, 'Pickup verification failed.');
      } catch (_) {}
    }

    _orders[idx] = current.copyWith(
      pickupQrVerified: qrVerified,
      pickupVerifiedVia: via,
      status: completeRelease ? OrderStatus.completed : current.status,
      etaOrNote: completeRelease
          ? 'Released ($via) · Apokon Studio'
          : current.etaOrNote,
      releasedAt: completeRelease ? DateTime.now().toIso8601String() : current.releasedAt,
    );

    if (completeRelease) {
      final list = _messagesByOrder.putIfAbsent(orderId, () => []);
      list.add(
        OrderMessage(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          orderId: orderId,
          isFromStudio: true,
          senderName: 'MMR Printing',
          body:
              'Order ${current.orderCode} verified ($via) and released at Apokon Studio. Thank you for printing with MMR Printing!',
          timestampLabel: 'Now',
        ),
      );
    }

    notifyListeners();
    return null;
  }

  // -------------------------------------------------------------------------
  // MMR AI Studio Assistant (Cloudflare Worker / Gemini + Local Studio Brain)
  // -------------------------------------------------------------------------
  Future<String> askStudioAi(
    String prompt, {
    List<Map<String, String>> history = const [],
  }) async {
    final clean = prompt.trim();
    if (clean.isEmpty) return 'Ask me anything about 3D printing, custom tees, Blender polish, or your orders!';

    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.postJson('/api/ai/assistant', {
          'prompt': clean,
          'history': history,
        });
        final reply = res?['reply'] as String?;
        if (reply != null && reply.trim().isNotEmpty) {
          return reply.trim();
        }
      } catch (_) {}
    }

    // Smart local studio intelligence fallback (always responsive offline & in tests)
    final q = clean.toLowerCase();
    final cfg = _studioConfig;
    if (q.contains('price') ||
        q.contains('cost') ||
        q.contains('how much') ||
        q.contains('rate') ||
        q.contains('quote')) {
      return 'Here are ${cfg.studioName} starting rates (${cfg.studioAddress}):\n'
          '• Custom 3D Printing (STL/OBJ/3MF): starts at ₱279/unit (PLA+, PETG, Resin)\n'
          '• Custom T-Shirt Printing (DTF / Screen Print): starts at ₱349/shirt (100% Cotton)\n'
          '• 3D Design & Polish (.blend): ₱350 Digital 3D File Only, or ₱549 Polish + 3D Print\n'
          '• Ready-Made Shop: ${_shopProducts.length} live designs ready to order!';
    }
    if (q.contains('blend') || q.contains('blender') || q.contains('polish') || q.contains('3d')) {
      return 'For 3D Printing & Blender Polish:\n'
          '• Upload .STL, .OBJ, or .3MF under 3D Printing for print-ready models (PLA+ for clean details, PETG for strong/heat-resistant parts).\n'
          '• Have a .blend draft? Pick 3D Design & Polish — Apokon Studio refines your mesh in Blender, sends a live 3D proof in Order Chat for your agreement, and delivers the final 3D model!';
    }
    if (q.contains('shirt') || q.contains('tee') || q.contains('dtf') || q.contains('apparel')) {
      return 'For Custom T-Shirt Printing:\n'
          '• Upload a 300 DPI PNG with transparent background (or vector PDF).\n'
          '• Choose Jet Black, Off-White, Charcoal, or Navy tees with Chest, Full Front, or Back placement.\n'
          '• We always confirm your apparel mockup proof before heat pressing!';
    }
    if (q.contains('order') || q.contains('status') || q.contains('track') || q.contains('sales')) {
      if (isAdminMode) {
        final gross = _orders.fold<int>(0, (s, o) => s + o.pricePhp);
        final paid = _orders.where((o) => o.isPaid).fold<int>(0, (s, o) => s + o.pricePhp);
        return 'Admin Studio Snapshot:\n'
            '• ${_orders.length} total orders · Gross ₱$gross · Verified Paid ₱$paid\n'
            '• Open the Dashboard tab for detailed sales breakdowns, payment splits, and CSV export!';
      }
      if (customerOrders.isEmpty) {
        return 'You have no active orders yet. Browse Ready-Made Shop or tap Print to request a custom quote!';
      }
      final lines = customerOrders
          .take(3)
          .map((o) => '• ${o.orderCode} (${o.title}): ${o.status.label} · ₱${o.pricePhp}')
          .join('\n');
      return 'Your latest orders:\n$lines\n\nOpen Orders to track live progress or show your Pickup Pass QR.';
    }
    if (q.contains('pay') || q.contains('gcash') || q.contains('pickup') || q.contains('hour') || q.contains('where')) {
      return 'Studio Pickup & Payment:\n'
          '• Location: ${cfg.studioAddress}\n'
          '• Hours: ${cfg.studioHours}\n'
          '• Phone: ${cfg.contactPhone}\n'
          '• GCash: ${cfg.gcashAccountName} (${cfg.gcashNumber})\n'
          'Show your Pickup Pass QR at the counter for instant Paid verification & release!';
    }
    if (q.contains('social') || q.contains('facebook') || q.contains('instagram') || q.contains('tiktok')) {
      return 'Follow ${cfg.studioName} (${cfg.socialHandle}) for 3D print timelapses & custom tee drops!\n'
          '• Facebook: ${cfg.facebookUrl}\n'
          '• Instagram: ${cfg.instagramUrl}\n'
          '• TikTok: ${cfg.tiktokUrl}';
    }
    return 'Hi! I\'m MMR AI for ${cfg.studioName} (${cfg.studioAddress}). Ask me about:\n'
        '• 3D Printing & T-Shirt pricing or material tips\n'
        '• Sending .blend files for Blender 3D Polish\n'
        '• Checking your order status, GCash details, or Apokon pickup hours!';
  }

  Future<ShopProduct> publishShopProduct({
    required String title,
    required PrintServiceType serviceType,
    required String category,
    required int pricePhp,
    required String materialSpec,
    required String photoPreset,
  }) async {
    var product = ShopProduct(
      id: 'prod_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      serviceType: serviceType,
      category: category,
      materialSpec: materialSpec.trim().isEmpty
          ? (serviceType == PrintServiceType.threeDPrinting
              ? 'PLA+ · Standard'
              : 'DTF · Black Cotton')
          : materialSpec.trim(),
      pricePhp: pricePhp,
      rating: 5.0,
      reviewCount: 1,
      photoPreset: photoPreset,
      isLive: true,
    );

    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.postJson('/api/admin/shop/products', {
          'title': product.title,
          'serviceType': product.serviceType.apiValue,
          'category': product.category,
          'pricePhp': product.pricePhp,
          'materialSpec': product.materialSpec,
          'photoPreset': product.photoPreset,
        });
        if (res?['item'] is Map<String, dynamic>) {
          product =
              ShopProduct.fromApiJson(res!['item'] as Map<String, dynamic>);
          _isBackendConnected = true;
        }
      } catch (_) {}
    }

    _shopProducts.insert(0, product);
    notifyListeners();
    return product;
  }

  // -------------------------------------------------------------------------
  // Seeded Offline Baseline Matching Stitch Prototype 1:1
  // -------------------------------------------------------------------------
  void _seedInitialData() {
    _designs.addAll(const [
      SavedDesign(
        id: 'des_wave',
        title: 'Wave desk organizer',
        serviceType: PrintServiceType.threeDPrinting,
        fileFormat: 'STL',
        specSummary: 'STL · 120 × 66 × 54 mm',
        materialOrFabric: 'PLA+',
        dimensionsOrDpi: '120 × 66 × 54 mm',
        fileSizeLabel: '4.2 MB',
        savedAgoLabel: 'Saved 2d ago',
        colorOption: 'Ice Blue PLA',
        verifiedLabel: 'Manifold mesh',
        verifiedSubtitle: 'Ready for slicing',
      ),
      SavedDesign(
        id: 'des_campus_tee',
        title: 'Campus tee artwork',
        serviceType: PrintServiceType.tshirtPrinting,
        fileFormat: 'PNG',
        specSummary: 'PNG · 300 DPI · DTF Print',
        materialOrFabric: '100% Cotton',
        dimensionsOrDpi: '300 DPI · Transparent background',
        fileSizeLabel: '2.6 MB',
        savedAgoLabel: 'Saved 1d ago',
        colorOption: 'Jet Black',
        placement: 'Chest',
        verifiedLabel: 'High-res artwork',
        verifiedSubtitle: '300 DPI · Ready for print',
      ),
      SavedDesign(
        id: 'des_keycap',
        title: 'Keycap prototype',
        serviceType: PrintServiceType.threeDPrinting,
        fileFormat: '3MF',
        specSummary: '3MF · 18 × 18 × 12 mm',
        materialOrFabric: 'Resin',
        dimensionsOrDpi: '18 × 18 × 12 mm',
        fileSizeLabel: '1.9 MB',
        savedAgoLabel: 'Saved 4d ago',
        colorOption: 'Ice Blue PLA',
        verifiedLabel: 'Manifold mesh',
        verifiedSubtitle: 'Ready for slicing',
      ),
      SavedDesign(
        id: 'des_sensor',
        title: 'Capstone sensor case',
        serviceType: PrintServiceType.threeDPrinting,
        fileFormat: 'STL',
        specSummary: 'STL · 94 × 72 × 42 mm',
        materialOrFabric: 'PETG',
        dimensionsOrDpi: '94 × 72 × 42 mm',
        fileSizeLabel: '3.4 MB',
        savedAgoLabel: 'Saved 1w ago',
        colorOption: 'Matte Slate PETG',
        verifiedLabel: 'Manifold mesh',
        verifiedSubtitle: 'Ready for slicing',
      ),
      SavedDesign(
        id: 'des_rover_blend',
        title: 'Capstone Rover Chassis',
        serviceType: PrintServiceType.designPolish,
        fileFormat: 'BLEND',
        specSummary: 'BLEND · Polish + 3D Print',
        materialOrFabric: 'Blender Prep + PLA+',
        dimensionsOrDpi: 'Blender scene · Studio prep queued',
        fileSizeLabel: '6.8 MB',
        savedAgoLabel: 'Saved today',
        colorOption: 'Ice Blue PLA',
        rawFileName: 'Capstone_Rover_Draft.blend',
        verifiedLabel: 'Blender source (.blend)',
        verifiedSubtitle: 'Apokon Studio refines & sends live 3D proof',
        deliveryMode: DesignDeliveryMode.polishAndPrint,
        polishGoals: [
          'Make print-ready',
          'Thicken walls / resize',
          'Add details / flourish',
        ],
      ),
    ]);

    _shopProducts.addAll(const [
      ShopProduct(
        id: 'prod_cyber_ronin',
        title: 'Cyber Ronin Tee',
        serviceType: PrintServiceType.tshirtPrinting,
        category: 'Anime',
        materialSpec: 'DTF · Black Cotton',
        pricePhp: 399,
        rating: 4.9,
        reviewCount: 64,
        photoPreset: 'anime_tee',
      ),
      ShopProduct(
        id: 'prod_stark_crest',
        title: 'Stark Crest Tee',
        serviceType: PrintServiceType.tshirtPrinting,
        category: 'Marvel',
        materialSpec: 'DTF · Charcoal Tee',
        pricePhp: 399,
        rating: 4.8,
        reviewCount: 51,
        photoPreset: 'marvel_tee',
      ),
      ShopProduct(
        id: 'prod_iot_case',
        title: 'IoT Sensor Case',
        serviceType: PrintServiceType.threeDPrinting,
        category: 'Capstone',
        materialSpec: 'PETG · Vented Mount',
        pricePhp: 299,
        rating: 5.0,
        reviewCount: 29,
        photoPreset: 'capstone_case',
      ),
      ShopProduct(
        id: 'prod_gear_kit',
        title: 'Planetary Gear Kit',
        serviceType: PrintServiceType.threeDPrinting,
        category: 'DIY',
        materialSpec: 'PLA+ · Matte Slate',
        pricePhp: 189,
        rating: 4.8,
        reviewCount: 44,
        photoPreset: 'diy_gear',
      ),
      ShopProduct(
        id: 'prod_tagum_grid',
        title: 'Tagum Grid Tee',
        serviceType: PrintServiceType.tshirtPrinting,
        category: 'Streetwear',
        materialSpec: 'Puff Print · Off-White',
        pricePhp: 449,
        rating: 4.9,
        reviewCount: 38,
        photoPreset: 'streetwear_tee',
      ),
      ShopProduct(
        id: 'prod_ridge_campus',
        title: 'Ridge Campus Tee',
        serviceType: PrintServiceType.tshirtPrinting,
        category: 'Minimalist',
        materialSpec: 'Screen Print · Black',
        pricePhp: 349,
        rating: 4.7,
        reviewCount: 82,
        photoPreset: 'minimalist_tee',
      ),
      ShopProduct(
        id: 'prod_wave_org',
        title: 'Wave Organizer',
        serviceType: PrintServiceType.threeDPrinting,
        category: 'Desk Setup',
        materialSpec: 'PLA · Slate Blue',
        pricePhp: 249,
        rating: 4.9,
        reviewCount: 57,
        photoPreset: 'desk_organizer',
      ),
      ShopProduct(
        id: 'prod_keycap_set',
        title: 'Artisan Keycap Set',
        serviceType: PrintServiceType.threeDPrinting,
        category: 'Keycaps & Tech',
        materialSpec: 'Resin · 4-Key Pack',
        pricePhp: 279,
        rating: 4.9,
        reviewCount: 33,
        photoPreset: 'keycap_set',
      ),
    ]);

    _orders.addAll(const [
      PrintOrder(
        id: 'ord_0241',
        orderCode: 'MMR-0241',
        customerName: 'Michael A.',
        customerInitials: 'MA',
        customerBadge: 'Repeat buyer',
        title: 'Campus tee',
        serviceType: PrintServiceType.tshirtPrinting,
        specSummary: '1× Black (L)',
        quantity: 1,
        pricePhp: 349,
        status: OrderStatus.proofReview,
        etaOrNote: 'Front print · Black tee',
        pickupCode: '#0241',
        shelfLocation: 'Shelf A1',
        paymentStatus: 'GCash pending',
        assignedStation: 'DTF Heat Press · Station A',
        printSubstage: 'Pre-Press',
        printProgressPct: 0,
        layerProgressLabel: 'Waiting for proof confirmation',
        unreadCount: 1,
        lastActivityLabel: '10:46 AM',
        threadTag: 'Proof v2',
        isCurrentCustomer: true,
      ),
      PrintOrder(
        id: 'ord_0243',
        orderCode: 'MMR-0243',
        customerName: 'Michael A.',
        customerInitials: 'MA',
        customerBadge: 'Repeat buyer',
        title: 'Capstone Rover Chassis',
        serviceType: PrintServiceType.designPolish,
        specSummary: 'Polish + 3D Print · BLEND',
        quantity: 1,
        pricePhp: 549,
        status: OrderStatus.proofReview,
        etaOrNote: 'Rev v1 ready · Inspect 3D model & confirm agreement',
        pickupCode: '#0243',
        shelfLocation: 'Shelf A2',
        paymentStatus: 'GCash pending',
        assignedStation: 'Bambu Lab P1S · Bay 02',
        printSubstage: 'Slicing',
        printProgressPct: 0,
        layerProgressLabel: 'Blender polish v1 ready for review',
        proofVersion: 'Rev v1',
        proofNote:
            'Reinforced wheel-arch mounts to 3.2 mm wall thickness, fixed non-manifold sensor turret seams, and beveled edges for clean support-free printing.',
        preflightChecks: [true, true, true],
        unreadCount: 1,
        lastActivityLabel: '11:15 AM',
        threadTag: '3D Polish · Rev v1',
        isCurrentCustomer: true,
        deliveryMode: DesignDeliveryMode.polishAndPrint,
        polishGoals: [
          'Make print-ready',
          'Thicken walls / resize',
          'Add details / flourish',
        ],
        customerFileName: 'Capstone_Rover_Draft.blend',
        revisedFileName: 'Capstone_Rover_Polished_v1.stl',
        revisionNumber: 1,
      ),
      PrintOrder(
        id: 'ord_0238',
        orderCode: 'MMR-0238',
        customerName: 'Michael A.',
        customerInitials: 'MA',
        customerBadge: 'Repeat buyer',
        title: 'Wave organizer',
        serviceType: PrintServiceType.threeDPrinting,
        specSummary: 'PLA',
        quantity: 1,
        pricePhp: 249,
        status: OrderStatus.printing,
        etaOrNote: 'Est. ready tomorrow, 2 PM',
        pickupCode: '#0238',
        assignedStation: 'Prusa MK4 · Bay 01',
        printSubstage: 'Printing',
        printProgressPct: 64,
        layerProgressLabel: 'Layer 124 / 196 · Printing 64% · ~45m left',
        unreadCount: 0,
        lastActivityLabel: 'Yesterday',
        threadTag: '3D Print',
        isCurrentCustomer: true,
      ),
      PrintOrder(
        id: 'ord_0235',
        orderCode: 'MMR-0235',
        customerName: 'Michael A.',
        customerInitials: 'MA',
        customerBadge: 'Repeat buyer',
        title: 'Cyber Ronin Tee',
        serviceType: PrintServiceType.tshirtPrinting,
        specSummary: 'Black (M)',
        quantity: 1,
        pricePhp: 399,
        status: OrderStatus.pickupReady,
        etaOrNote: 'Ready at Apokon, Tagum',
        pickupCode: '#0235',
        shelfLocation: 'Shelf B1',
        paymentStatus: 'Paid · GCash',
        unreadCount: 0,
        lastActivityLabel: 'Yesterday',
        threadTag: 'Ready-made',
        isCurrentCustomer: true,
      ),
      PrintOrder(
        id: 'ord_0229',
        orderCode: 'MMR-0229',
        customerName: 'Michael A.',
        customerInitials: 'MA',
        customerBadge: 'Repeat buyer',
        title: 'Artisan Keycaps',
        serviceType: PrintServiceType.threeDPrinting,
        specSummary: 'Picked up',
        quantity: 1,
        pricePhp: 279,
        status: OrderStatus.completed,
        etaOrNote: 'Picked up at Apokon Studio',
        pickupCode: '#0229',
        shelfLocation: 'Released',
        paymentStatus: 'Paid · Cash',
        unreadCount: 0,
        lastActivityLabel: '3d ago',
        threadTag: 'Completed',
        isCurrentCustomer: true,
      ),
      PrintOrder(
        id: 'ord_0244',
        orderCode: 'MMR-0244',
        customerName: 'Carla R.',
        customerInitials: 'CR',
        customerBadge: 'Student',
        title: 'IoT Enclosure Case',
        serviceType: PrintServiceType.threeDPrinting,
        specSummary: 'Matte Black PLA · 0.20mm',
        quantity: 2,
        pricePhp: 598,
        status: OrderStatus.printing,
        etaOrNote: 'Est. ready today, 5 PM',
        pickupCode: '#0244',
        assignedStation: 'Bambu Lab P1S · Bay 02',
        printSubstage: 'Printing',
        printProgressPct: 72,
        layerProgressLabel: 'Layer 142 / 196 · Printing 72% · ~38m left',
        unreadCount: 2,
        lastActivityLabel: '9:18 AM',
        threadTag: '3D Capstone',
        isCurrentCustomer: false,
      ),
      PrintOrder(
        id: 'ord_0239',
        orderCode: 'MMR-0239',
        customerName: 'Joshua M.',
        customerInitials: 'JM',
        customerBadge: 'Verified',
        title: 'Cyber Ronin Tee',
        serviceType: PrintServiceType.tshirtPrinting,
        specSummary: 'Size M · Qty 2',
        quantity: 2,
        pricePhp: 798,
        status: OrderStatus.pickupReady,
        etaOrNote: 'Ready at Apokon, Tagum',
        pickupCode: 'MMR-0239',
        shelfLocation: 'Shelf B2',
        paymentStatus: 'Paid · GCash',
        unreadCount: 0,
        lastActivityLabel: 'Yesterday',
        threadTag: 'Ready-made',
        isCurrentCustomer: false,
      ),
    ]);

    _messagesByOrder['ord_0241'] = [
      const OrderMessage(
        id: 'msg_1',
        orderId: 'ord_0241',
        isFromStudio: true,
        senderName: 'MMR Printing',
        body:
            'Hi Michael! We adjusted the front print for your black tee. Here’s the updated proof.',
        timestampLabel: '10:42 AM',
        proofCardTitle: 'Campus tee · Proof v2',
        proofCardSubtitle: 'Front print · Black tee',
      ),
      const OrderMessage(
        id: 'msg_2',
        orderId: 'ord_0241',
        isFromStudio: false,
        senderName: 'Michael A.',
        body: 'Looks good! Can I pick up in Apokon on Saturday?',
        timestampLabel: '10:46 AM',
      ),
      const OrderMessage(
        id: 'msg_3',
        orderId: 'ord_0241',
        isFromStudio: true,
        senderName: 'MMR Printing',
        body:
            'Yes. We’ll confirm the pickup time once your order is scheduled.',
        timestampLabel: '10:48 AM',
      ),
    ];

    _messagesByOrder['ord_0243'] = [
      const OrderMessage(
        id: 'msg_blend_1',
        orderId: 'ord_0243',
        isFromStudio: false,
        senderName: 'Michael A.',
        body:
            'Hi MMR Printing! Sent my Capstone_Rover_Draft.blend — could you thicken the chassis walls, clean the camera turret mesh, and add beveled details?',
        timestampLabel: '10:15 AM',
        cardKind: 'blend_source',
        proofCardTitle: 'Capstone_Rover_Draft.blend',
        proofCardSubtitle:
            'Polish + 3D Print · Make print-ready · Thicken walls / resize · Add details / flourish',
        attachmentFileName: 'Capstone_Rover_Draft.blend',
      ),
      const OrderMessage(
        id: 'msg_blend_2',
        orderId: 'ord_0243',
        isFromStudio: true,
        senderName: 'MMR Printing',
        body:
            'Edited your .blend in Blender! We reinforced the wheel mounts to 3.2 mm, fixed all non-manifold edges, and added beveled turret accents. Inspect the live 3D revision below and confirm the Design Agreement when ready.',
        timestampLabel: '11:15 AM',
        cardKind: '3d_revision',
        proofCardTitle: 'Capstone Rover Chassis · Rev v1',
        proofCardSubtitle: '128 × 92 × 46 mm · Polished Blender export (.stl)',
        attachmentFileName: 'Capstone_Rover_Polished_v1.stl',
        revisionNumber: 1,
      ),
    ];

    // Hydrate demo binary bytes & parsed STL mesh for the seeded Blender order
    final demoBlendBytes =
        StlMeshParser.buildDemoBlendBytes('Capstone Rover Chassis');
    final demoStlBytes = StlMeshParser.buildSampleRoverStlBytes();
    final demoMesh = StlMeshParser.parse(demoStlBytes);
    final roverIdx = _orders.indexWhere((o) => o.id == 'ord_0243');
    if (roverIdx != -1) {
      _orders[roverIdx] = _orders[roverIdx].copyWith(
        customerFileBytes: demoBlendBytes,
        revisedFileBytes: demoStlBytes,
        revisedStlMesh: demoMesh,
      );
    }

    _messagesByOrder['ord_0244'] = [
      const OrderMessage(
        id: 'msg_4',
        orderId: 'ord_0244',
        isFromStudio: false,
        senderName: 'Carla R.',
        body: 'Is PETG matte black available for the 2nd case?',
        timestampLabel: '9:18 AM',
      ),
    ];

    _messagesByOrder['ord_0239'] = [
      const OrderMessage(
        id: 'msg_5',
        orderId: 'ord_0239',
        isFromStudio: false,
        senderName: 'Joshua M.',
        body: 'Thank you! I will drop by around 3 PM.',
        timestampLabel: 'Yesterday',
      ),
    ];
  }
}

class MmrScope extends InheritedNotifier<MmrStore> {
  const MmrScope({
    super.key,
    required MmrStore store,
    required super.child,
  }) : super(notifier: store);

  static MmrStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MmrScope>();
    assert(scope != null, 'No MmrScope found in widget tree.');
    return scope!.notifier!;
  }
}
