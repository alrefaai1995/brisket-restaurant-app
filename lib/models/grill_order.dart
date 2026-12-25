import 'branch.dart';

enum GrillOrderStatus { pending, grilling, ready, served, cancelled }

extension GrillOrderStatusX on GrillOrderStatus {
  String get labelAr => switch (this) {
        GrillOrderStatus.pending => 'بانتظار الشيف',
        GrillOrderStatus.grilling => 'على الفحم / التحضير',
        GrillOrderStatus.ready => 'جاهز للتقديم',
        GrillOrderStatus.served => 'تم التقديم',
        GrillOrderStatus.cancelled => 'ملغي',
      };

  bool get isActive =>
      this == GrillOrderStatus.pending ||
      this == GrillOrderStatus.grilling ||
      this == GrillOrderStatus.ready;

  static GrillOrderStatus fromCode(String? code) =>
      GrillOrderStatus.values.firstWhere(
        (s) => s.name == code,
        orElse: () => GrillOrderStatus.pending,
      );
}

class GrillDish {
  const GrillDish({
    required this.id,
    this.branch = Branch.hawari,
    required this.name,
    required this.category,
    required this.priceLyd,
    required this.prepMinutes,
    this.available = true,
  });

  final String id;
  final Branch branch;
  final String name;
  final String category;
  final double priceLyd;
  final int prepMinutes;
  final bool available;

  GrillDish copyWith({
    String? name,
    String? category,
    double? priceLyd,
    int? prepMinutes,
    bool? available,
  }) =>
      GrillDish(
        id: id,
        branch: branch,
        name: name ?? this.name,
        category: category ?? this.category,
        priceLyd: priceLyd ?? this.priceLyd,
        prepMinutes: prepMinutes ?? this.prepMinutes,
        available: available ?? this.available,
      );

  /// نسخة من الطبق نفسه لفرع آخر بسعر وتوفّر مستقلين.
  GrillDish forBranch(Branch target) => GrillDish(
        id: '$id-${target.name}',
        branch: target,
        name: name,
        category: category,
        priceLyd: priceLyd,
        prepMinutes: prepMinutes,
        available: available,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'branch': branch.name,
        'name': name,
        'category': category,
        'priceLyd': priceLyd,
        'prepMinutes': prepMinutes,
        'available': available,
      };

  factory GrillDish.fromMap(Map<String, dynamic> map) => GrillDish(
        id: map['id'] as String? ?? '',
        branch: BranchX.fromCode(map['branch'] as String?),
        name: map['name'] as String? ?? '',
        category: map['category'] as String? ?? 'مشويات فحم',
        priceLyd: (map['priceLyd'] as num?)?.toDouble() ?? 0,
        prepMinutes: (map['prepMinutes'] as num?)?.toInt() ?? 10,
        available: map['available'] as bool? ?? true,
      );
}

class OrderLineItem {
  const OrderLineItem({
    required this.dishId,
    required this.dishName,
    required this.unitPriceLyd,
    required this.quantity,
  });

  final String dishId;
  final String dishName;
  final double unitPriceLyd;
  final int quantity;

  double get lineTotal => unitPriceLyd * quantity;

  Map<String, dynamic> toMap() => {
        'dishId': dishId,
        'dishName': dishName,
        'unitPriceLyd': unitPriceLyd,
        'quantity': quantity,
      };

  factory OrderLineItem.fromMap(Map<String, dynamic> map) => OrderLineItem(
        dishId: map['dishId'] as String? ?? '',
        dishName: map['dishName'] as String? ?? '',
        unitPriceLyd: (map['unitPriceLyd'] as num?)?.toDouble() ?? 0,
        quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      );
}

class GrillOrder {
  const GrillOrder({
    required this.id,
    this.branch = Branch.hawari,
    required this.orderNumber,
    required this.tableId,
    required this.tableCode,
    required this.waiterName,
    required this.items,
    required this.status,
    required this.kitchenNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final Branch branch;
  final String orderNumber;
  final String tableId;
  final String tableCode;
  final String waiterName;
  final List<OrderLineItem> items;
  final GrillOrderStatus status;
  final String kitchenNotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get totalLyd => items.fold(0, (sum, item) => sum + item.lineTotal);

  GrillOrder copyWith({
    GrillOrderStatus? status,
    String? kitchenNotes,
    DateTime? updatedAt,
  }) {
    return GrillOrder(
      id: id,
      branch: branch,
      orderNumber: orderNumber,
      tableId: tableId,
      tableCode: tableCode,
      waiterName: waiterName,
      items: items,
      status: status ?? this.status,
      kitchenNotes: kitchenNotes ?? this.kitchenNotes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'branch': branch.name,
        'orderNumber': orderNumber,
        'tableId': tableId,
        'tableCode': tableCode,
        'waiterName': waiterName,
        'items': items.map((e) => e.toMap()).toList(),
        'status': status.name,
        'kitchenNotes': kitchenNotes,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
      };

  factory GrillOrder.fromMap(Map<String, dynamic> map) => GrillOrder(
        id: map['id'] as String? ?? '',
        branch: BranchX.fromCode(map['branch'] as String?),
        orderNumber: map['orderNumber'] as String? ?? '#0000',
        tableId: map['tableId'] as String? ?? '',
        tableCode: map['tableCode'] as String? ?? '',
        waiterName: map['waiterName'] as String? ?? '',
        items: (map['items'] as List<dynamic>? ?? const [])
            .map((e) => OrderLineItem.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        status: GrillOrderStatusX.fromCode(map['status'] as String?),
        kitchenNotes: map['kitchenNotes'] as String? ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (map['createdAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['updatedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        ),
      );
}
