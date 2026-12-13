import 'package:flutter/foundation.dart';

enum PrintServiceType {
  threeDPrinting('3d_printing', '3D Printing'),
  tshirtPrinting('tshirt_printing', 'T-shirt Printing');

  const PrintServiceType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static PrintServiceType fromApi(String? value) {
    return value == '3d_printing' ? threeDPrinting : tshirtPrinting;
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
  });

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

  bool get is3d => serviceType == PrintServiceType.threeDPrinting;

  SavedDesign copyWith({
    String? title,
    String? colorOption,
    String? placement,
    String? notes,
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
  });

  final String id;
  final String orderId;
  final bool isFromStudio;
  final String senderName;
  final String body;
  final String timestampLabel;
  final String? proofCardTitle;
  final String? proofCardSubtitle;
  final bool proofApproved;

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
  });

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

  PrintOrder copyWith({
    OrderStatus? status,
    String? etaOrNote,
    String? assignedStation,
    String? printSubstage,
    int? printProgressPct,
    String? layerProgressLabel,
    String? proofNote,
    List<bool>? preflightChecks,
    List<bool>? qcChecks,
    int? unreadCount,
    String? lastActivityLabel,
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
      paymentStatus: paymentStatus,
      assignedStation: assignedStation ?? this.assignedStation,
      printSubstage: printSubstage ?? this.printSubstage,
      printProgressPct: printProgressPct ?? this.printProgressPct,
      layerProgressLabel: layerProgressLabel ?? this.layerProgressLabel,
      proofVersion: proofVersion,
      proofNote: proofNote ?? this.proofNote,
      preflightChecks: preflightChecks ?? this.preflightChecks,
      qcChecks: qcChecks ?? this.qcChecks,
      unreadCount: unreadCount ?? this.unreadCount,
      lastActivityLabel: lastActivityLabel ?? this.lastActivityLabel,
      threadTag: threadTag,
      isCurrentCustomer: isCurrentCustomer,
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
  });

  final PrintServiceType serviceType;
  final String? selectedDesignId;
  final String filamentOrColor;
  final String placement;
  final int quantity;
  final String notes;

  QuoteDraft copyWith({
    PrintServiceType? serviceType,
    String? selectedDesignId,
    String? filamentOrColor,
    String? placement,
    int? quantity,
    String? notes,
  }) {
    return QuoteDraft(
      serviceType: serviceType ?? this.serviceType,
      selectedDesignId: selectedDesignId ?? this.selectedDesignId,
      filamentOrColor: filamentOrColor ?? this.filamentOrColor,
      placement: placement ?? this.placement,
      quantity: quantity ?? this.quantity,
      notes: notes ?? this.notes,
    );
  }
}
