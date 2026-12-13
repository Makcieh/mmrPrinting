import 'package:flutter/widgets.dart';

import '../../domain/models/models.dart';
import '../services/cloudflare_api_client.dart';

/// Central reactive application store backed by optimistic local state and
/// optional live synchronization with the Cloudflare Workers API.
class MmrStore extends ChangeNotifier {
  MmrStore({CloudflareApiClient? apiClient})
      : _apiClient = apiClient ?? CloudflareApiClient() {
    _seedInitialData();
  }

  final CloudflareApiClient _apiClient;

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  bool get isAdminMode => _currentUser?.role == UserRole.admin;

  QuoteDraft _quoteDraft = const QuoteDraft();
  QuoteDraft get quoteDraft => _quoteDraft;

  final List<SavedDesign> _designs = [];
  List<SavedDesign> get designs => List.unmodifiable(_designs);

  final List<ShopProduct> _shopProducts = [];
  List<ShopProduct> get shopProducts => List.unmodifiable(_shopProducts);

  final Map<String, int> _bagQuantities = {};
  Map<String, int> get bagQuantities => Map.unmodifiable(_bagQuantities);

  final List<PrintOrder> _orders = [];
  List<PrintOrder> get allOrders => List.unmodifiable(_orders);

  List<PrintOrder> get customerOrders =>
      _orders.where((o) => o.isCurrentCustomer).toList(growable: false);

  final Map<String, List<OrderMessage>> _messagesByOrder = {};

  int get totalBagItems =>
      _bagQuantities.values.fold(0, (sum, qty) => sum + qty);

  int get totalBagPricePhp {
    var total = 0;
    for (final entry in _bagQuantities.entries) {
      final product = _shopProducts.where((p) => p.id == entry.key).firstOrNull;
      if (product != null) {
        total += product.pricePhp * entry.value;
      }
    }
    return total;
  }

  int get totalCustomerUnreadMessages => customerOrders.fold(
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

  List<OrderMessage> getMessagesForOrder(String orderId) {
    return List.unmodifiable(_messagesByOrder[orderId] ?? const []);
  }

  // -------------------------------------------------------------------------
  // Auth & Role Switching
  // -------------------------------------------------------------------------
  Future<void> signIn({
    required String email,
    required String password,
    bool asAdmin = false,
  }) async {
    final normalized = email.trim().toLowerCase();
    final isAdminEmail = asAdmin || normalized.contains('admin');
    _currentUser = isAdminEmail
        ? const AppUser(
            id: 'usr_admin',
            fullName: 'MMR Studio Admin',
            email: 'admin@mmrprinting.ph',
            role: UserRole.admin,
            customerTag: 'Studio',
          )
        : AppUser(
            id: 'usr_michael',
            fullName: 'Michael Alcantara',
            email: normalized.isEmpty ? 'michael@example.com' : normalized,
            role: UserRole.customer,
            customerTag: 'Repeat buyer',
          );
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/auth/sign-in', {
          'email': _currentUser!.email,
          'password': password,
        });
      } catch (_) {
        // Keep optimistic local session when offline
      }
    }
  }

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _currentUser = AppUser(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim().isEmpty ? 'Michael Alcantara' : fullName.trim(),
      email: email.trim().toLowerCase(),
      role: UserRole.customer,
      customerTag: 'New customer',
    );
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/auth/sign-up', {
          'fullName': _currentUser!.fullName,
          'email': _currentUser!.email,
          'password': password,
        });
      } catch (_) {}
    }
  }

  void continueAsGuest() {
    _currentUser = const AppUser(
      id: 'usr_michael',
      fullName: 'Michael Alcantara',
      email: 'guest@mmrprinting.ph',
      role: UserRole.guest,
      customerTag: 'Guest',
    );
    notifyListeners();
  }

  void toggleStudioAdminMode(bool enableAdmin) {
    if (enableAdmin) {
      _currentUser = const AppUser(
        id: 'usr_admin',
        fullName: 'MMR Studio Admin',
        email: 'admin@mmrprinting.ph',
        role: UserRole.admin,
        customerTag: 'Studio',
      );
    } else {
      _currentUser = const AppUser(
        id: 'usr_michael',
        fullName: 'Michael Alcantara',
        email: 'michael@example.com',
        role: UserRole.customer,
        customerTag: 'Repeat buyer',
      );
    }
    notifyListeners();
  }

  void signOut() {
    _currentUser = null;
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // New Print Wizard & Designs
  // -------------------------------------------------------------------------
  void selectQuoteService(PrintServiceType serviceType) {
    final matchingDesign = _designs
        .where((d) => d.serviceType == serviceType)
        .firstOrNull;
    _quoteDraft = _quoteDraft.copyWith(
      serviceType: serviceType,
      selectedDesignId: matchingDesign?.id ?? _quoteDraft.selectedDesignId,
      filamentOrColor: serviceType == PrintServiceType.threeDPrinting
          ? 'Ice Blue PLA'
          : 'Jet Black',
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
    );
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
  }) async {
    final is3d = serviceType == PrintServiceType.threeDPrinting;
    final design = SavedDesign(
      id: 'des_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim(),
      serviceType: serviceType,
      fileFormat: is3d ? 'STL' : 'PNG',
      specSummary: is3d
          ? 'STL · 96 × 72 × 84 mm'
          : 'PNG · 300 DPI · ${placement ?? 'Chest'} Print',
      materialOrFabric: is3d ? 'PLA+' : '100% Cotton',
      dimensionsOrDpi:
          is3d ? '96 × 72 × 84 mm' : '300 DPI · Transparent background',
      fileSizeLabel: is3d ? '3.8 MB' : '2.4 MB',
      savedAgoLabel: 'Just now',
      colorOption: colorOption,
      placement: placement,
      notes: notes.trim(),
      verifiedLabel: is3d ? 'Manifold mesh' : 'High-res artwork',
      verifiedSubtitle: is3d ? 'Ready for slicing' : '300 DPI · Ready for print',
    );
    _designs.insert(0, design);
    _quoteDraft = _quoteDraft.copyWith(
      serviceType: serviceType,
      selectedDesignId: design.id,
      filamentOrColor: colorOption,
      placement: placement ?? 'Chest',
      notes: notes.trim(),
    );
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/designs', {
          'title': design.title,
          'serviceType': design.serviceType.apiValue,
          'fileFormat': design.fileFormat,
          'specSummary': design.specSummary,
          'colorOption': design.colorOption,
          'placement': design.placement,
          'notes': design.notes,
        });
      } catch (_) {}
    }

    return design;
  }

  Future<PrintOrder> submitQuoteRequest() async {
    final design = getDesignById(_quoteDraft.selectedDesignId);
    final title = design?.title ?? 'Custom Print';
    final qty = _quoteDraft.quantity;
    final nextNum = 245 + _orders.length;
    final orderId = 'ord_0$nextNum';
    final orderCode = 'MMR-0$nextNum';
    final is3d = _quoteDraft.serviceType == PrintServiceType.threeDPrinting;
    final unitPrice = is3d ? 279 : 349;

    final order = PrintOrder(
      id: orderId,
      orderCode: orderCode,
      customerName: _currentUser?.fullName ?? 'Michael A.',
      customerInitials: _currentUser?.initials ?? 'MA',
      customerBadge: _currentUser?.customerTag ?? 'Repeat buyer',
      title: title,
      serviceType: _quoteDraft.serviceType,
      specSummary: is3d
          ? '$qty× ${_quoteDraft.filamentOrColor}'
          : '$qty× ${_quoteDraft.filamentOrColor} (${_quoteDraft.placement})',
      quantity: qty,
      pricePhp: unitPrice * qty,
      status: OrderStatus.quoted,
      etaOrNote: 'Quote request sent · Awaiting studio confirmation',
      pickupCode: '#0$nextNum',
      assignedStation: is3d
          ? 'Bambu Lab P1S · Bay 02'
          : 'DTF Heat Press · Station A',
      printSubstage: 'Slicing',
      printProgressPct: 0,
      layerProgressLabel: 'Queued for studio review',
      unreadCount: 1,
      lastActivityLabel: 'Just now',
      threadTag: 'New quote',
    );

    _orders.insert(0, order);
    _messagesByOrder[orderId] = [
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: orderId,
        isFromStudio: false,
        senderName: order.customerName,
        body:
            'Hi MMR Printing! Requesting a quote for $title ($qty ${qty == 1 ? 'unit' : 'units'}) — ${_quoteDraft.filamentOrColor}.',
        timestampLabel: 'Just now',
      ),
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch + 1}',
        orderId: orderId,
        isFromStudio: true,
        senderName: 'MMR Printing',
        body:
            'Got it! Our Apokon studio team received your file and will confirm pricing and proof shortly.',
        timestampLabel: 'Just now',
      ),
    ];
    _quoteDraft = const QuoteDraft();
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/orders', {
          'title': order.title,
          'serviceType': order.serviceType.apiValue,
          'specSummary': order.specSummary,
          'quantity': order.quantity,
          'pricePhp': order.pricePhp,
        });
      } catch (_) {}
    }

    return order;
  }

  // -------------------------------------------------------------------------
  // Ready-Made Shop & Bag
  // -------------------------------------------------------------------------
  void addToBag(String productId) {
    _bagQuantities[productId] = (_bagQuantities[productId] ?? 0) + 1;
    notifyListeners();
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
    final firstEntry = _bagQuantities.entries.first;
    final firstProduct =
        _shopProducts.where((p) => p.id == firstEntry.key).firstOrNull;
    final itemCount = totalBagItems;
    final total = totalBagPricePhp;
    final nextNum = 245 + _orders.length;
    final orderId = 'ord_0$nextNum';
    final orderCode = 'MMR-0$nextNum';
    final title = itemCount == 1
        ? (firstProduct?.title ?? 'Ready-Made Order')
        : '${firstProduct?.title ?? 'Ready-Made'} + ${itemCount - 1} more';

    final order = PrintOrder(
      id: orderId,
      orderCode: orderCode,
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

    _orders.insert(0, order);
    _messagesByOrder[orderId] = [
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: orderId,
        isFromStudio: true,
        senderName: 'MMR Printing',
        body:
            'Thanks for ordering $title (₱$total)! We will message you when your items are ready for Apokon pickup.',
        timestampLabel: 'Just now',
      ),
    ];
    _bagQuantities.clear();
    notifyListeners();
    return order;
  }

  Future<PrintOrder> reorderExisting(PrintOrder source) async {
    final nextNum = 245 + _orders.length;
    final orderId = 'ord_0$nextNum';
    final order = PrintOrder(
      id: orderId,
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
      lastActivityLabel: 'Just now',
      threadTag: 'Reorder',
    );
    _orders.insert(0, order);
    _messagesByOrder[orderId] = [
      OrderMessage(
        id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
        orderId: orderId,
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
      } catch (_) {}
    }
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

    await updateOrderStatus(orderId, OrderStatus.printing);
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
  }

  void updatePrintingQueueState(
    String orderId, {
    String? assignedStation,
    String? printSubstage,
    List<bool>? qcChecks,
  }) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    final nextPct = switch (printSubstage) {
      'Slicing' => 18,
      'Printing' => 72,
      'Cooling / QC' => 100,
      _ => _orders[idx].printProgressPct,
    };
    final nextLayer = switch (printSubstage) {
      'Slicing' => 'Preparing G-code & supports · 18%',
      'Printing' => 'Layer 142 / 196 · Printing 72% · ~38m left',
      'Cooling / QC' => 'Layer 196 / 196 · Cooling & QC check · 100%',
      _ => _orders[idx].layerProgressLabel,
    };
    _orders[idx] = _orders[idx].copyWith(
      assignedStation: assignedStation,
      printSubstage: printSubstage,
      printProgressPct: nextPct,
      layerProgressLabel: nextLayer,
      qcChecks: qcChecks,
    );
    notifyListeners();
  }

  Future<ShopProduct> publishShopProduct({
    required String title,
    required PrintServiceType serviceType,
    required String category,
    required int pricePhp,
    required String materialSpec,
    required String photoPreset,
  }) async {
    final product = ShopProduct(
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
    _shopProducts.insert(0, product);
    notifyListeners();

    if (_apiClient.isConfigured) {
      try {
        await _apiClient.postJson('/api/admin/shop/products', {
          'title': product.title,
          'serviceType': product.serviceType.apiValue,
          'category': product.category,
          'pricePhp': product.pricePhp,
          'materialSpec': product.materialSpec,
          'photoPreset': product.photoPreset,
        });
      } catch (_) {}
    }

    return product;
  }

  // -------------------------------------------------------------------------
  // Seeded Demo Data Matching Stitch Prototype 1:1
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
        printSubstage: 'Slicing',
        printProgressPct: 0,
        layerProgressLabel: 'Waiting for proof confirmation',
        unreadCount: 1,
        lastActivityLabel: '10:46 AM',
        threadTag: 'Proof v2',
        isCurrentCustomer: true,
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
