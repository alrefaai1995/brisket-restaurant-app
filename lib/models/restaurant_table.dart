import 'branch.dart';

enum TableStatus { available, occupied, reserved, cleaning }

extension TableStatusX on TableStatus {
  String get labelAr => switch (this) {
        TableStatus.available => 'متاحة',
        TableStatus.occupied => 'مشغولة',
        TableStatus.reserved => 'محجوزة',
        TableStatus.cleaning => 'تحتاج تنظيف',
      };

  static TableStatus fromCode(String? code) => TableStatus.values.firstWhere(
        (s) => s.name == code,
        orElse: () => TableStatus.available,
      );
}

enum TableZone { indoor, terrace, vip }

extension TableZoneX on TableZone {
  String get labelAr => switch (this) {
        TableZone.indoor => 'الصالة الداخلية',
        TableZone.terrace => 'التراس الخارجي',
        TableZone.vip => 'جلسات العائلات VIP',
      };

  static TableZone fromCode(String? code) => TableZone.values.firstWhere(
        (z) => z.name == code,
        orElse: () => TableZone.indoor,
      );
}

class RestaurantTable {
  const RestaurantTable({
    required this.id,
    this.branch = Branch.hawari,
    required this.code,
    required this.seats,
    required this.zone,
    required this.status,
    this.guestCount = 0,
    this.activeOrderId,
    this.reservationName,
    this.reservationPhone,
    this.reservationTime,
    this.occupiedSince,
  });

  final String id;
  final Branch branch;
  final String code;
  final int seats;
  final TableZone zone;
  final TableStatus status;
  final int guestCount;
  final String? activeOrderId;
  final String? reservationName;
  final String? reservationPhone;
  final String? reservationTime;
  final DateTime? occupiedSince;

  RestaurantTable copyWith({
    String? id,
    String? code,
    int? seats,
    TableZone? zone,
    TableStatus? status,
    int? guestCount,
    String? activeOrderId,
    bool clearActiveOrder = false,
    String? reservationName,
    String? reservationPhone,
    String? reservationTime,
    bool clearReservation = false,
    DateTime? occupiedSince,
    bool clearOccupiedSince = false,
  }) {
    return RestaurantTable(
      id: id ?? this.id,
      branch: branch,
      code: code ?? this.code,
      seats: seats ?? this.seats,
      zone: zone ?? this.zone,
      status: status ?? this.status,
      guestCount: guestCount ?? this.guestCount,
      activeOrderId:
          clearActiveOrder ? null : (activeOrderId ?? this.activeOrderId),
      reservationName:
          clearReservation ? null : (reservationName ?? this.reservationName),
      reservationPhone:
          clearReservation ? null : (reservationPhone ?? this.reservationPhone),
      reservationTime:
          clearReservation ? null : (reservationTime ?? this.reservationTime),
      occupiedSince:
          clearOccupiedSince ? null : (occupiedSince ?? this.occupiedSince),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'branch': branch.name,
        'code': code,
        'seats': seats,
        'zone': zone.name,
        'status': status.name,
        'guestCount': guestCount,
        'activeOrderId': activeOrderId,
        'reservationName': reservationName,
        'reservationPhone': reservationPhone,
        'reservationTime': reservationTime,
        'occupiedSince': occupiedSince?.millisecondsSinceEpoch,
      };

  factory RestaurantTable.fromMap(Map<String, dynamic> map) => RestaurantTable(
        id: map['id'] as String? ?? '',
        branch: BranchX.fromCode(map['branch'] as String?),
        code: map['code'] as String? ?? '',
        seats: (map['seats'] as num?)?.toInt() ?? 4,
        zone: TableZoneX.fromCode(map['zone'] as String?),
        status: TableStatusX.fromCode(map['status'] as String?),
        guestCount: (map['guestCount'] as num?)?.toInt() ?? 0,
        activeOrderId: map['activeOrderId'] as String?,
        reservationName: map['reservationName'] as String?,
        reservationPhone: map['reservationPhone'] as String?,
        reservationTime: map['reservationTime'] as String?,
        occupiedSince: map['occupiedSince'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['occupiedSince'] as int)
            : null,
      );
}
