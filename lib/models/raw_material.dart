import 'branch.dart';

class RawMaterial {
  const RawMaterial({
    required this.id,
    this.branch = Branch.hawari,
    required this.name,
    required this.category,
    required this.unit,
    required this.currentQty,
    required this.minThreshold,
    required this.unitCostLyd,
    required this.defaultSupplier,
    required this.updatedAt,
  });

  final String id;
  final Branch branch;
  final String name;
  final String category;
  final String unit;
  final double currentQty;
  final double minThreshold;
  final double unitCostLyd;
  final String defaultSupplier;
  final DateTime updatedAt;

  bool get isOutOfStock => currentQty <= 0;
  bool get isLowStock => currentQty > 0 && currentQty <= minThreshold;
  bool get needsReorder => currentQty <= minThreshold;

  /// الكمية المقترحة تلقائياً عند إنشاء طلب شراء سريع
  double get suggestedReorderQty {
    final target = minThreshold * 2.5;
    final diff = target - currentQty;
    return diff > 1 ? diff.ceilToDouble() : (minThreshold > 0 ? minThreshold : 5);
  }

  RawMaterial copyWith({
    String? name,
    String? category,
    String? unit,
    double? currentQty,
    double? minThreshold,
    double? unitCostLyd,
    String? defaultSupplier,
    DateTime? updatedAt,
  }) {
    return RawMaterial(
      id: id,
      branch: branch,
      name: name ?? this.name,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      currentQty: currentQty ?? this.currentQty,
      minThreshold: minThreshold ?? this.minThreshold,
      unitCostLyd: unitCostLyd ?? this.unitCostLyd,
      defaultSupplier: defaultSupplier ?? this.defaultSupplier,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// نسخة من المادة نفسها لفرع آخر برصيد مستقل.
  RawMaterial forBranch(Branch target, {required double currentQty}) =>
      RawMaterial(
        id: '$id-${target.name}',
        branch: target,
        name: name,
        category: category,
        unit: unit,
        currentQty: currentQty,
        minThreshold: minThreshold,
        unitCostLyd: unitCostLyd,
        defaultSupplier: defaultSupplier,
        updatedAt: updatedAt,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'branch': branch.name,
        'name': name,
        'category': category,
        'unit': unit,
        'currentQty': currentQty,
        'minThreshold': minThreshold,
        'unitCostLyd': unitCostLyd,
        'defaultSupplier': defaultSupplier,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
      };

  factory RawMaterial.fromMap(Map<String, dynamic> map) => RawMaterial(
        id: map['id'] as String? ?? '',
        branch: BranchX.fromCode(map['branch'] as String?),
        name: map['name'] as String? ?? '',
        category: map['category'] as String? ?? 'لحوم',
        unit: map['unit'] as String? ?? 'كغ',
        currentQty: (map['currentQty'] as num?)?.toDouble() ?? 0,
        minThreshold: (map['minThreshold'] as num?)?.toDouble() ?? 5,
        unitCostLyd: (map['unitCostLyd'] as num?)?.toDouble() ?? 0,
        defaultSupplier: map['defaultSupplier'] as String? ?? '',
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['updatedAt'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        ),
      );
}
