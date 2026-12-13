import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/stl_mesh_parser.dart';

enum PrintServiceType {
  threeDPrinting('3d_printing', '3D Printing'),
  tshirtPrinting('tshirt_printing', 'T-shirt Printing'),
  designPolish('design_polish', '3D Design & Polish');

  const PrintServiceType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  /// True for both standard 3D Printing and Blender 3D Design & Polish orders.
  bool get is3dFamily => this == threeDPrinting || this == designPolish;

  static PrintServiceType fromApi(String? value) {
    return switch (value) {
      '3d_printing' => threeDPrinting,
      'design_polish' => designPolish,
      _ => tshirtPrinting,
    };
  }
}

/// Fulfillment mode for **3D Design & Polish** orders.
enum DesignDeliveryMode {
  polishAndPrint('polish_and_print', 'Polish + 3D Print'),
  digitalOnly('digital_only', 'Digital 3D File Only');

  const DesignDeliveryMode(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DesignDeliveryMode fromApi(String? value) {
    return value == 'digital_only' ? digitalOnly : polishAndPrint;
  }
}

enum OrderStatus {
  quoted('quoted', 'Quoted', 0),
  proofReview('proof_review', 'Proof ready', 1),
  printing('printing', 'Printing', 2),
  pickupReady('pickup_ready', 'Pickup ready', 3),
  completed('completed', 'Picked up', 4);

  const OrderStatus(this.apiValue, this.label, this.stageIndex);
  final String apiValue;
  final String label;
  final int stageIndex;

  static OrderStatus fromApi(String? value) {
    return OrderStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => OrderStatus.quoted,
    );
  }
}

enum UserRole { customer, admin, guest }

@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.customerTag = 'Customer',
  });

  factory AppUser.fromApiJson(Map<String, dynamic> json) {
    final roleStr = (json['role'] as String?) ?? 'customer';
    return AppUser(
      id: (json['id'] as String?) ?? 'usr_michael',
      fullName: (json['full_name'] as String?) ?? 'Michael Alcantara',
      email: (json['email'] as String?) ?? 'michael@example.com',
      role: roleStr == 'admin'
          ? UserRole.admin
          : (roleStr == 'guest' ? UserRole.guest : UserRole.customer),
      customerTag: (json['customer_tag'] as String?) ?? 'Customer',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'role': switch (role) {
          UserRole.admin => 'admin',
          UserRole.guest => 'guest',
          UserRole.customer => 'customer',
        },
        'customer_tag': customerTag,
      };

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String customerTag;

  String get firstName => fullName.split(' ').first;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'G';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}

@immutable
class SavedDesign {
  const SavedDesign({
    required this.id,
    required this.title,
    required this.serviceType,
    required this.fileFormat,
    required this.specSummary,
    required this.materialOrFabric,
    required this.dimensionsOrDpi,
    required this.fileSizeLabel,
    required this.savedAgoLabel,
    required this.colorOption,
    this.placement,
    this.notes = '',
    this.verifiedLabel = 'Manifold mesh',
    this.verifiedSubtitle = 'Ready for slicing',
    this.estPrintTime = '~3h 40m',
    this.layerHeight = '0.20 mm',
    this.infill = '20% Gyroid',
    this.printSize = '10 × 10 cm',
    this.printMethod = 'DTF Transfer',
    this.previewBytes,
    this.rawFileName,
    this.rawFileBytes,
    this.remoteFileUrl,
    this.stlMesh,
    this.deliveryMode = DesignDeliveryMode.polishAndPrint,
    this.polishGoals = const [],
  });

  factory SavedDesign.fromApiJson(
    Map<String, dynamic> json, {
    String? resolvedFileUrl,
  }) {
    final service = PrintServiceType.fromApi(json['service_type'] as String?);
    final is3d = service.is3dFamily;
    final goals = _parseStringList(json['polish_goals_json']);
    return SavedDesign(
      id: (json['id'] as String?) ?? 'des_remote',
      title: (json['title'] as String?) ?? 'Untitled design',
      serviceType: service,
      fileFormat: (json['file_format'] as String?) ??
          (service == PrintServiceType.designPolish
              ? 'BLEND'
              : (is3d ? 'STL' : 'PNG')),
      specSummary: (json['spec_summary'] as String?) ?? '',
      materialOrFabric: (json['material_or_fabric'] as String?) ??
          (is3d ? 'PLA+' : '100% Cotton'),
      dimensionsOrDpi: (json['dimensions_or_dpi'] as String?) ?? '',
      fileSizeLabel: (json['file_size_label'] as String?) ?? '3.8 MB',
      savedAgoLabel: 'Synced from D1',
      colorOption: (json['color_option'] as String?) ??
          (is3d ? 'Ice Blue PLA' : 'Jet Black'),
      placement: json['placement'] as String?,
      notes: (json['notes'] as String?) ?? '',
      verifiedLabel: (json['verified_label'] as String?) ??
          (service == PrintServiceType.designPolish
              ? 'Blender source'
              : (is3d ? 'Manifold mesh' : 'High-res artwork')),
      verifiedSubtitle: (json['verified_subtitle'] as String?) ??
          (service == PrintServiceType.designPolish
              ? 'Studio prep & refinement queued'
              : (is3d ? 'Ready for slicing' : '300 DPI · Ready for print')),
      remoteFileUrl: resolvedFileUrl,
      deliveryMode: DesignDeliveryMode.fromApi(json['delivery_mode'] as String?),
      polishGoals: goals,
    );
  }

  final String id;
  final String title;
  final PrintServiceType serviceType;
  final String fileFormat;
  final String specSummary;
  final String materialOrFabric;
  final String dimensionsOrDpi;
  final String fileSizeLabel;
  final String savedAgoLabel;
  final String colorOption;
  final String? placement;
  final String notes;
  final String verifiedLabel;
  final String verifiedSubtitle;
  final String estPrintTime;
  final String layerHeight;
  final String infill;
  final String printSize;
  final String printMethod;
  final Uint8List? previewBytes;
  final String? rawFileName;
  final Uint8List? rawFileBytes;
  final String? remoteFileUrl;
  final ParsedStlMesh? stlMesh;
  final DesignDeliveryMode deliveryMode;
  final List<String> polishGoals;

  bool get is3d => serviceType.is3dFamily;
  bool get isBlenderSource => fileFormat.toUpperCase() == 'BLEND';

  SavedDesign copyWith({
    String? title,
    String? colorOption,
    String? placement,
    String? notes,
    Uint8List? previewBytes,
    String? rawFileName,
    Uint8List? rawFileBytes,
    String? remoteFileUrl,
    ParsedStlMesh? stlMesh,
    DesignDeliveryMode? deliveryMode,
    List<String>? polishGoals,
  }) {
    return SavedDesign(
      id: id,
      title: title ?? this.title,
      serviceType: serviceType,
      fileFormat: fileFormat,
      specSummary: specSummary,
      materialOrFabric: materialOrFabric,
      dimensionsOrDpi: dimensionsOrDpi,
      fileSizeLabel: fileSizeLabel,
      savedAgoLabel: savedAgoLabel,
      colorOption: colorOption ?? this.colorOption,
      placement: placement ?? this.placement,
      notes: notes ?? this.notes,
      verifiedLabel: verifiedLabel,
      verifiedSubtitle: verifiedSubtitle,
      estPrintTime: estPrintTime,
      layerHeight: layerHeight,
      infill: infill,
      printSize: printSize,
      printMethod: printMethod,
      previewBytes: previewBytes ?? this.previewBytes,
      rawFileName: rawFileName ?? this.rawFileName,
      rawFileBytes: rawFileBytes ?? this.rawFileBytes,
      remoteFileUrl: remoteFileUrl ?? this.remoteFileUrl,
      stlMesh: stlMesh ?? this.stlMesh,
      deliveryMode: deliveryMode ?? this.deliveryMode,
      polishGoals: polishGoals ?? this.polishGoals,
    );
  }
}

@immutable
class ShopProduct {
  const ShopProduct({
    required this.id,
    required this.title,
    required this.serviceType,
    required this.category,
    required this.materialSpec,
    required this.pricePhp,
    this.rating = 4.9,
    this.reviewCount = 32,
    this.photoPreset = 'anime_tee',
    this.isLive = true,
  });

  factory ShopProduct.fromApiJson(Map<String, dynamic> json) {
    return ShopProduct(
      id: (json['id'] as String?) ?? 'prod_remote',
      title: (json['title'] as String?) ?? 'Shop Design',
      serviceType: PrintServiceType.fromApi(json['service_type'] as String?),
      category: (json['category'] as String?) ?? 'Anime',
      materialSpec: (json['material_spec'] as String?) ?? 'Standard',
      pricePhp: (json['price_php'] as num?)?.toInt() ?? 349,
      rating: (json['rating'] as num?)?.toDouble() ?? 4.9,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 1,
      photoPreset: (json['photo_preset'] as String?) ?? 'anime_tee',
      isLive: (json['is_live'] as num?)?.toInt() != 0,
    );
  }

  final String id;
  final String title;
  final PrintServiceType serviceType;
  final String category;
  final String materialSpec;
  final int pricePhp;
  final double rating;
  final int reviewCount;
  final String photoPreset;
  final bool isLive;
}

@immutable
class OrderMessage {
  const OrderMessage({
    required this.id,
    required this.orderId,
    required this.isFromStudio,
    required this.senderName,
    required this.body,
    required this.timestampLabel,
    this.proofCardTitle,
    this.proofCardSubtitle,
    this.proofApproved = false,
    this.cardKind,
    this.attachmentFileName,
    this.revisionNumber,
  });

  factory OrderMessage.fromApiJson(Map<String, dynamic> json) {
    return OrderMessage(
      id: (json['id'] as String?) ?? 'msg_remote',
      orderId: (json['order_id'] as String?) ?? 'ord_0241',
      isFromStudio: (json['sender_role'] as String?) == 'studio',
      senderName: (json['sender_name'] as String?) ?? 'MMR Printing',
      body: (json['body'] as String?) ?? '',
      timestampLabel: 'Synced',
      proofCardTitle: json['proof_card_title'] as String?,
      proofCardSubtitle: json['proof_card_subtitle'] as String?,
      proofApproved: (json['proof_approved'] as num?)?.toInt() == 1,
      cardKind: json['card_kind'] as String?,
      attachmentFileName: json['attachment_file_name'] as String?,
      revisionNumber: (json['revision_number'] as num?)?.toInt(),
    );
  }

  final String id;
  final String orderId;
  final bool isFromStudio;
  final String senderName;
  final String body;
  final String timestampLabel;
  final String? proofCardTitle;
  final String? proofCardSubtitle;
  final bool proofApproved;

  /// Optional rich card type in chat:
  /// `'proof'` | `'blend_source'` | `'3d_revision'` | `'agreement'` | `'final_delivery'`
  final String? cardKind;
  final String? attachmentFileName;
  final int? revisionNumber;

  OrderMessage copyWith({bool? proofApproved}) {
    return OrderMessage(
      id: id,
      orderId: orderId,
      isFromStudio: isFromStudio,
      senderName: senderName,
      body: body,
      timestampLabel: timestampLabel,
      proofCardTitle: proofCardTitle,
      proofCardSubtitle: proofCardSubtitle,
      proofApproved: proofApproved ?? this.proofApproved,
      cardKind: cardKind,
      attachmentFileName: attachmentFileName,
      revisionNumber: revisionNumber,
    );
  }
}

@immutable
class PrintOrder {
  const PrintOrder({
    required this.id,
    required this.orderCode,
    required this.customerName,
    required this.customerInitials,
    required this.customerBadge,
    required this.title,
    required this.serviceType,
    required this.specSummary,
    required this.quantity,
    required this.pricePhp,
    required this.status,
    required this.etaOrNote,
    required this.pickupCode,
    this.shelfLocation = 'Shelf B2',
    this.paymentStatus = 'Paid · GCash',
    this.assignedStation = 'Bambu Lab P1S · Bay 02',
    this.printSubstage = 'Printing',
    this.printProgressPct = 72,
    this.layerProgressLabel = 'Layer 142 / 196 · Printing 72% · ~38m left',
    this.proofVersion = 'Proof v2',
    this.proofNote =
        'Mockup centered on front chest (10 × 10 cm). Please confirm so we can queue your tee for printing.',
    this.preflightChecks = const [true, true, false],
    this.qcChecks = const [true, false, false],
    this.unreadCount = 0,
    this.lastActivityLabel = '10:46 AM',
    this.threadTag = 'Proof v2',
    this.isCurrentCustomer = true,
    this.deliveryMode = DesignDeliveryMode.polishAndPrint,
    this.polishGoals = const [],
    this.customerFileName,
    this.customerFileUrl,
    this.customerFileBytes,
    this.revisedFileName,
    this.revisedFileUrl,
    this.revisedFileBytes,
    this.revisedStlMesh,
    this.revisionNumber = 0,
    this.agreementSigned = false,
    this.finalModelDelivered = false,
    this.finalDeliveryFileName,
    this.finalDeliveryUrl,
    this.finalDeliveryBytes,
    this.pickupProofUrl,
    this.pickupProofBytes,
    this.pickupQrVerified = false,
    this.pickupVerifiedVia,
    this.releasedAt,
    this.createdAtLabel = 'Today',
  });

  factory PrintOrder.fromApiJson(
    Map<String, dynamic> json, {
    String currentUserId = 'usr_michael',
    String? Function(String? key)? resolveFileUrl,
  }) {
    final customerName = (json['customer_name'] as String?) ?? 'Michael A.';
    final parts = customerName.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (customerName.isEmpty ? 'MA' : customerName[0].toUpperCase());

    List<bool> parseBoolList(dynamic raw, List<bool> fallback) {
      if (raw is String && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded.map((e) => e == true).toList();
          }
        } catch (_) {}
      }
      return fallback;
    }

    final userId = (json['user_id'] as String?) ?? 'usr_michael';
    return PrintOrder(
      id: (json['id'] as String?) ?? 'ord_remote',
      orderCode: (json['order_code'] as String?) ?? 'MMR-0000',
      customerName: customerName,
      customerInitials: initials,
      customerBadge: (json['customer_badge'] as String?) ?? 'Customer',
      title: (json['title'] as String?) ?? 'Custom Print',
      serviceType: PrintServiceType.fromApi(json['service_type'] as String?),
      specSummary: (json['spec_summary'] as String?) ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      pricePhp: (json['price_php'] as num?)?.toInt() ?? 349,
      status: OrderStatus.fromApi(json['status'] as String?),
      etaOrNote: (json['eta_or_note'] as String?) ?? '',
      pickupCode: (json['pickup_code'] as String?) ?? '',
      shelfLocation: (json['shelf_location'] as String?) ?? 'Shelf A1',
      paymentStatus: (json['payment_status'] as String?) ?? 'Pending',
      assignedStation:
          (json['assigned_station'] as String?) ?? 'Bambu Lab P1S · Bay 02',
      printSubstage: (json['print_substage'] as String?) ?? 'Slicing',
      printProgressPct: (json['print_progress_pct'] as num?)?.toInt() ?? 0,
      layerProgressLabel:
          (json['layer_progress_label'] as String?) ?? 'Queued for printing',
      proofVersion: (json['proof_version'] as String?) ?? 'Proof v2',
      proofNote: (json['proof_note'] as String?) ?? '',
      preflightChecks: parseBoolList(
        json['preflight_checks_json'],
        const [true, true, false],
      ),
      qcChecks: parseBoolList(
        json['qc_checks_json'],
        const [false, false, false],
      ),
      lastActivityLabel: 'Live D1',
      threadTag: (json['status_label'] as String?) ?? 'Order',
      isCurrentCustomer: userId == currentUserId,
      deliveryMode: DesignDeliveryMode.fromApi(json['delivery_mode'] as String?),
      polishGoals: _parseStringList(json['polish_goals_json']),
      customerFileName: json['customer_file_name'] as String?,
      customerFileUrl: resolveFileUrl?.call(json['customer_file_key'] as String?),
      revisedFileName: json['revised_file_name'] as String?,
      revisedFileUrl: resolveFileUrl?.call(json['revised_file_key'] as String?),
      revisionNumber: (json['revision_number'] as num?)?.toInt() ?? 0,
      agreementSigned: (json['agreement_signed'] as num?)?.toInt() == 1,
      finalModelDelivered: (json['final_model_delivered'] as num?)?.toInt() == 1,
      finalDeliveryFileName: json['final_delivery_file_name'] as String?,
      finalDeliveryUrl:
          resolveFileUrl?.call(json['final_delivery_file_key'] as String?),
      pickupProofUrl:
          resolveFileUrl?.call(json['pickup_proof_key'] as String?),
      pickupQrVerified: (json['pickup_qr_verified'] as num?)?.toInt() == 1,
      pickupVerifiedVia: json['pickup_verified_via'] as String?,
      releasedAt: json['released_at'] as String?,
      createdAtLabel: (json['created_at'] as String?) ?? 'Today',
    );
  }

  final String id;
  final String orderCode;
  final String customerName;
  final String customerInitials;
  final String customerBadge;
  final String title;
  final PrintServiceType serviceType;
  final String specSummary;
  final int quantity;
  final int pricePhp;
  final OrderStatus status;
  final String etaOrNote;
  final String pickupCode;
  final String shelfLocation;
  final String paymentStatus;
  final String assignedStation;
  final String printSubstage;
  final int printProgressPct;
  final String layerProgressLabel;
  final String proofVersion;
  final String proofNote;
  final List<bool> preflightChecks;
  final List<bool> qcChecks;
  final int unreadCount;
  final String lastActivityLabel;
  final String threadTag;
  final bool isCurrentCustomer;

  // Blender 3D Design & Polish workflow state
  final DesignDeliveryMode deliveryMode;
  final List<String> polishGoals;
  final String? customerFileName;
  final String? customerFileUrl;
  final Uint8List? customerFileBytes;
  final String? revisedFileName;
  final String? revisedFileUrl;
  final Uint8List? revisedFileBytes;
  final ParsedStlMesh? revisedStlMesh;
  final int revisionNumber;
  final bool agreementSigned;
  final bool finalModelDelivered;
  final String? finalDeliveryFileName;
  final String? finalDeliveryUrl;
  final Uint8List? finalDeliveryBytes;

  // Counter release verification (pickup photo proof + paid QR verification)
  final String? pickupProofUrl;
  final Uint8List? pickupProofBytes;
  final bool pickupQrVerified;
  final String? pickupVerifiedVia;
  final String? releasedAt;
  final String createdAtLabel;

  bool get isDesignPolish => serviceType == PrintServiceType.designPolish;

  /// Strictly true ONLY for 3D Blender Design & Polish orders (or 3D orders
  /// carrying a `.blend` project) — never true for T-shirt / Apparel prints.
  bool get hasBlenderWorkflow =>
      isDesignPolish ||
      (serviceType == PrintServiceType.threeDPrinting &&
          ((customerFileName?.toLowerCase().endsWith('.blend') ?? false) ||
              revisedFileName != null ||
              finalModelDelivered));

  bool get isPaid => paymentStatus.toLowerCase().contains('paid');
  bool get hasPickupPhotoProof =>
      pickupProofBytes != null ||
      (pickupProofUrl != null && pickupProofUrl!.isNotEmpty);
  bool get hasReleaseVerification => pickupQrVerified || hasPickupPhotoProof;

  /// Verifiable QR payload printed on the customer's Apokon Pickup Pass.
  String get qrVerificationPayload =>
      'MMR-VERIFY|$orderCode|$pickupCode|${isPaid ? 'PAID' : 'UNPAID'}';

  PrintOrder copyWith({
    OrderStatus? status,
    String? etaOrNote,
    String? paymentStatus,
    String? assignedStation,
    String? printSubstage,
    int? printProgressPct,
    String? layerProgressLabel,
    String? proofVersion,
    String? proofNote,
    List<bool>? preflightChecks,
    List<bool>? qcChecks,
    int? unreadCount,
    String? lastActivityLabel,
    String? threadTag,
    DesignDeliveryMode? deliveryMode,
    List<String>? polishGoals,
    String? customerFileName,
    String? customerFileUrl,
    Uint8List? customerFileBytes,
    String? revisedFileName,
    String? revisedFileUrl,
    Uint8List? revisedFileBytes,
    ParsedStlMesh? revisedStlMesh,
    int? revisionNumber,
    bool? agreementSigned,
    bool? finalModelDelivered,
    String? finalDeliveryFileName,
    String? finalDeliveryUrl,
    Uint8List? finalDeliveryBytes,
    String? pickupProofUrl,
    Uint8List? pickupProofBytes,
    bool? pickupQrVerified,
    String? pickupVerifiedVia,
    String? releasedAt,
    String? createdAtLabel,
  }) {
    return PrintOrder(
      id: id,
      orderCode: orderCode,
      customerName: customerName,
      customerInitials: customerInitials,
      customerBadge: customerBadge,
      title: title,
      serviceType: serviceType,
      specSummary: specSummary,
      quantity: quantity,
      pricePhp: pricePhp,
      status: status ?? this.status,
      etaOrNote: etaOrNote ?? this.etaOrNote,
      pickupCode: pickupCode,
      shelfLocation: shelfLocation,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      assignedStation: assignedStation ?? this.assignedStation,
      printSubstage: printSubstage ?? this.printSubstage,
      printProgressPct: printProgressPct ?? this.printProgressPct,
      layerProgressLabel: layerProgressLabel ?? this.layerProgressLabel,
      proofVersion: proofVersion ?? this.proofVersion,
      proofNote: proofNote ?? this.proofNote,
      preflightChecks: preflightChecks ?? this.preflightChecks,
      qcChecks: qcChecks ?? this.qcChecks,
      unreadCount: unreadCount ?? this.unreadCount,
      lastActivityLabel: lastActivityLabel ?? this.lastActivityLabel,
      threadTag: threadTag ?? this.threadTag,
      isCurrentCustomer: isCurrentCustomer,
      deliveryMode: deliveryMode ?? this.deliveryMode,
      polishGoals: polishGoals ?? this.polishGoals,
      customerFileName: customerFileName ?? this.customerFileName,
      customerFileUrl: customerFileUrl ?? this.customerFileUrl,
      customerFileBytes: customerFileBytes ?? this.customerFileBytes,
      revisedFileName: revisedFileName ?? this.revisedFileName,
      revisedFileUrl: revisedFileUrl ?? this.revisedFileUrl,
      revisedFileBytes: revisedFileBytes ?? this.revisedFileBytes,
      revisedStlMesh: revisedStlMesh ?? this.revisedStlMesh,
      revisionNumber: revisionNumber ?? this.revisionNumber,
      agreementSigned: agreementSigned ?? this.agreementSigned,
      finalModelDelivered: finalModelDelivered ?? this.finalModelDelivered,
      finalDeliveryFileName:
          finalDeliveryFileName ?? this.finalDeliveryFileName,
      finalDeliveryUrl: finalDeliveryUrl ?? this.finalDeliveryUrl,
      finalDeliveryBytes: finalDeliveryBytes ?? this.finalDeliveryBytes,
      pickupProofUrl: pickupProofUrl ?? this.pickupProofUrl,
      pickupProofBytes: pickupProofBytes ?? this.pickupProofBytes,
      pickupQrVerified: pickupQrVerified ?? this.pickupQrVerified,
      pickupVerifiedVia: pickupVerifiedVia ?? this.pickupVerifiedVia,
      releasedAt: releasedAt ?? this.releasedAt,
      createdAtLabel: createdAtLabel ?? this.createdAtLabel,
    );
  }
}

@immutable
class QuoteDraft {
  const QuoteDraft({
    this.serviceType = PrintServiceType.threeDPrinting,
    this.selectedDesignId = 'des_keycap',
    this.filamentOrColor = 'Ice Blue PLA',
    this.placement = 'Chest',
    this.quantity = 1,
    this.notes = '',
    this.deliveryMode = DesignDeliveryMode.polishAndPrint,
    this.polishGoals = const ['Make print-ready', 'Add details / flourish'],
  });

  final PrintServiceType serviceType;
  final String? selectedDesignId;
  final String filamentOrColor;
  final String placement;
  final int quantity;
  final String notes;
  final DesignDeliveryMode deliveryMode;
  final List<String> polishGoals;

  QuoteDraft copyWith({
    PrintServiceType? serviceType,
    String? selectedDesignId,
    String? filamentOrColor,
    String? placement,
    int? quantity,
    String? notes,
    DesignDeliveryMode? deliveryMode,
    List<String>? polishGoals,
  }) {
    return QuoteDraft(
      serviceType: serviceType ?? this.serviceType,
      selectedDesignId: selectedDesignId ?? this.selectedDesignId,
      filamentOrColor: filamentOrColor ?? this.filamentOrColor,
      placement: placement ?? this.placement,
      quantity: quantity ?? this.quantity,
      notes: notes ?? this.notes,
      deliveryMode: deliveryMode ?? this.deliveryMode,
      polishGoals: polishGoals ?? this.polishGoals,
    );
  }
}

@immutable
class StudioConfig {
  const StudioConfig({
    this.studioName = 'MMR Printing',
    this.studioAddress = 'Apokon, Tagum City',
    this.studioHours = 'Open 9:00 AM – 6:00 PM',
    this.contactPhone = '0917 842 1904',
    this.gcashAccountName = 'MMR PRINTING TAGUM',
    this.gcashNumber = '0917 842 1904',
    this.gcashQrUrl,
    this.gcashQrBytes,
    this.facebookUrl = 'https://facebook.com/mmrprintingtagum',
    this.instagramUrl = 'https://instagram.com/mmrprinting.tagum',
    this.tiktokUrl = 'https://tiktok.com/@mmrprintingtagum',
    this.messengerUrl = 'https://m.me/mmrprintingtagum',
    this.socialHandle = '@mmrprinting.tagum',
  });

  factory StudioConfig.fromApiJson(
    Map<String, dynamic> json, {
    String? Function(String? key)? resolveFileUrl,
  }) {
    return StudioConfig(
      studioName: (json['studioName'] as String?) ?? 'MMR Printing',
      studioAddress: (json['studioAddress'] as String?) ?? 'Apokon, Tagum City',
      studioHours:
          (json['studioHours'] as String?) ?? 'Open 9:00 AM – 6:00 PM',
      contactPhone: (json['contactPhone'] as String?) ?? '0917 842 1904',
      gcashAccountName:
          (json['gcashAccountName'] as String?) ?? 'MMR PRINTING TAGUM',
      gcashNumber: (json['gcashNumber'] as String?) ?? '0917 842 1904',
      gcashQrUrl: resolveFileUrl?.call(json['gcashQrUrl'] as String?),
      facebookUrl: (json['facebookUrl'] as String?) ??
          'https://facebook.com/mmrprintingtagum',
      instagramUrl: (json['instagramUrl'] as String?) ??
          'https://instagram.com/mmrprinting.tagum',
      tiktokUrl: (json['tiktokUrl'] as String?) ??
          'https://tiktok.com/@mmrprintingtagum',
      messengerUrl: (json['messengerUrl'] as String?) ??
          'https://m.me/mmrprintingtagum',
      socialHandle:
          (json['socialHandle'] as String?) ?? '@mmrprinting.tagum',
    );
  }

  final String studioName;
  final String studioAddress;
  final String studioHours;
  final String contactPhone;
  final String gcashAccountName;
  final String gcashNumber;
  final String? gcashQrUrl;
  final Uint8List? gcashQrBytes;
  final String facebookUrl;
  final String instagramUrl;
  final String tiktokUrl;
  final String messengerUrl;
  final String socialHandle;

  StudioConfig copyWith({
    String? studioName,
    String? studioAddress,
    String? studioHours,
    String? contactPhone,
    String? gcashAccountName,
    String? gcashNumber,
    String? gcashQrUrl,
    Uint8List? gcashQrBytes,
    String? facebookUrl,
    String? instagramUrl,
    String? tiktokUrl,
    String? messengerUrl,
    String? socialHandle,
  }) {
    return StudioConfig(
      studioName: studioName ?? this.studioName,
      studioAddress: studioAddress ?? this.studioAddress,
      studioHours: studioHours ?? this.studioHours,
      contactPhone: contactPhone ?? this.contactPhone,
      gcashAccountName: gcashAccountName ?? this.gcashAccountName,
      gcashNumber: gcashNumber ?? this.gcashNumber,
      gcashQrUrl: gcashQrUrl ?? this.gcashQrUrl,
      gcashQrBytes: gcashQrBytes ?? this.gcashQrBytes,
      facebookUrl: facebookUrl ?? this.facebookUrl,
      instagramUrl: instagramUrl ?? this.instagramUrl,
      tiktokUrl: tiktokUrl ?? this.tiktokUrl,
      messengerUrl: messengerUrl ?? this.messengerUrl,
      socialHandle: socialHandle ?? this.socialHandle,
    );
  }
}

List<String> _parseStringList(dynamic raw) {
  if (raw is List) {
    return raw.map((e) => e.toString()).toList(growable: false);
  }
  if (raw is String && raw.isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList(growable: false);
      }
    } catch (_) {}
  }
  return const [];
}
