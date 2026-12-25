import 'branch.dart';

enum PurchaseOrderStatus { pendingApproval, approved, received, rejected }

extension PurchaseOrderStatusX on PurchaseOrderStatus {
  String get labelAr => switch (this) {
        PurchaseOrderStatus.pendingApproval => 'بانتظار موافقة المدير',
        PurchaseOrderStatus.approved => 'معتمد — بانتظار التوريد',
        PurchaseOrderStatus.received => 'تم الاستلام وأضيف للمخزون',
        PurchaseOrderStatus.rejected => 'مرفوض',
      };

  static PurchaseOrderStatus fromCode(String? code) =>
      PurchaseOrderStatus.values.firstWhere(
        (s) => s.name == code,
        orElse: () => PurchaseOrderStatus.pendingApproval,
      );
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    this.branch = Branch.hawari,
    required this.poNumber,
    required this.materialId,
    required this.materialName,
    required this.unit,
    required this.quantity,
    required this.unitCostLyd,
    required this.supplierName,
    required this.requestedByName,
    required this.status,
    required this.notes,
    this.approvedByName,
    this.rejectionReason,
    required this.createdAt,
    this.receivedAt,
  });

  final String id;
  final Branch branch;
  final String poNumber;
  final String materialId;
  final String materialName;
  final String unit;
  final double quantity;
  final double unitCostLyd;
  final String supplierName;
  final String requestedByName;
  final PurchaseOrderStatus status;
  final String notes;
  final String? approvedByName;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime? receivedAt;

  double get totalCostLyd => quantity * unitCostLyd;

  PurchaseOrder copyWith({
    PurchaseOrderStatus? status,
    String? approvedByName,
    String? rejectionReason,
    DateTime? receivedAt,
  }) {
    return PurchaseOrder(
      id: id,
      branch: branch,
      poNumber: poNumber,
      materialId: materialId,
      materialName: materialName,
      unit: unit,
      quantity: quantity,
      unitCostLyd: unitCostLyd,
      supplierName: supplierName,
      requestedByName: requestedByName,
      status: status ?? this.status,
      notes: notes,
      approvedByName: approvedByName ?? this.approvedByName,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      createdAt: createdAt,
      receivedAt: receivedAt ?? this.receivedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'branch': branch.name,
        'poNumber': poNumber,
        'materialId': materialId,
        'materialName': materialName,
        'unit': unit,
        'quantity': quantity,
        'unitCostLyd': unitCostLyd,
        'supplierName': supplierName,
        'requestedByName': requestedByName,
        'status': status.name,
        'notes': notes,
        'approvedByName': approvedByName,
        'rejectionReason': rejectionReason,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'receivedAt': receivedAt?.millisecondsSinceEpoch,
      };

  factory PurchaseOrder.fromMap(Map<String, dynamic> map) => PurchaseOrder(
        id: map['id'] as String? ?? '',
        branch: BranchX.fromCode(map['branch'] as String?),
        poNumber: map['poNumber'] as String? ?? 'PO-000',
        materialId: map['materialId'] as String? ?? '',
        materialName: map['materialName'] as String? ?? '',
        unit: map['unit'] as String? ?? 'كغ',
        quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
        unitCostLyd: (map['unitCostLyd'] as num?)?.toDouble() ?? 0,
        supplierName: map['supplierName'] as String? ?? '',
        requestedByName: map['requestedByName'] as String? ?? '',
        status: PurchaseOrderStatusX.fromCode(map['status'] as String?),
        notes: map['notes'] as String? ?? '',
        approvedByName: map['approvedByName'] as String?,
        rejectionReason: map['rejectionReason'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['createdAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        ),
        receivedAt: map['receivedAt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['receivedAt'] as int)
            : null,
      );
}
