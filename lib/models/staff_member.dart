import 'branch.dart';

enum StaffRole { manager, waiter, kitchen, procurement }

extension StaffRoleX on StaffRole {
  String get labelAr => switch (this) {
        StaffRole.manager => 'مدير / مشرف',
        StaffRole.waiter => 'طاقم الصالة / ويتر',
        StaffRole.kitchen => 'المطبخ / شيف المشويات',
        StaffRole.procurement => 'مسؤول المشتريات',
      };

  String get code => name;

  static StaffRole fromCode(String? code) {
    return StaffRole.values.firstWhere(
      (r) => r.name == code,
      orElse: () => StaffRole.waiter,
    );
  }
}

enum ShiftType { morning, evening, full }

extension ShiftTypeX on ShiftType {
  String get labelAr => switch (this) {
        ShiftType.morning => 'صباحية',
        ShiftType.evening => 'مسائية',
        ShiftType.full => 'وردية كاملة',
      };

  static ShiftType fromCode(String? code) {
    return ShiftType.values.firstWhere(
      (s) => s.name == code,
      orElse: () => ShiftType.evening,
    );
  }
}

class StaffMember {
  const StaffMember({
    required this.id,
    this.branch = Branch.hawari,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.pin,
    required this.shiftType,
    required this.onShift,
    this.shiftStartedAt,
    required this.baseSalaryLyd,
    required this.overtimeHourlyRateLyd,
    required this.overtimeHours,
    required this.deductionsLyd,
    required this.advancesLyd,
    this.payrollPaidThisMonth = false,
  });

  final String id;
  final Branch branch;
  final String name;
  final String email;
  final String phone;
  final StaffRole role;
  final String pin;
  final ShiftType shiftType;
  final bool onShift;
  final DateTime? shiftStartedAt;
  final double baseSalaryLyd;
  final double overtimeHourlyRateLyd;
  final double overtimeHours;
  final double deductionsLyd;
  final double advancesLyd;
  final bool payrollPaidThisMonth;

  double get overtimePayLyd => overtimeHours * overtimeHourlyRateLyd;

  double get netSalaryLyd {
    final raw = baseSalaryLyd + overtimePayLyd - deductionsLyd - advancesLyd;
    return raw < 0 ? 0 : raw;
  }

  StaffMember copyWith({
    String? id,
    Branch? branch,
    String? name,
    String? email,
    String? phone,
    StaffRole? role,
    String? pin,
    ShiftType? shiftType,
    bool? onShift,
    DateTime? shiftStartedAt,
    bool clearShiftStartedAt = false,
    double? baseSalaryLyd,
    double? overtimeHourlyRateLyd,
    double? overtimeHours,
    double? deductionsLyd,
    double? advancesLyd,
    bool? payrollPaidThisMonth,
  }) {
    return StaffMember(
      id: id ?? this.id,
      branch: branch ?? this.branch,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      pin: pin ?? this.pin,
      shiftType: shiftType ?? this.shiftType,
      onShift: onShift ?? this.onShift,
      shiftStartedAt:
          clearShiftStartedAt ? null : (shiftStartedAt ?? this.shiftStartedAt),
      baseSalaryLyd: baseSalaryLyd ?? this.baseSalaryLyd,
      overtimeHourlyRateLyd:
          overtimeHourlyRateLyd ?? this.overtimeHourlyRateLyd,
      overtimeHours: overtimeHours ?? this.overtimeHours,
      deductionsLyd: deductionsLyd ?? this.deductionsLyd,
      advancesLyd: advancesLyd ?? this.advancesLyd,
      payrollPaidThisMonth: payrollPaidThisMonth ?? this.payrollPaidThisMonth,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'branch': branch.name,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role.code,
        'pin': pin,
        'shiftType': shiftType.name,
        'onShift': onShift,
        'shiftStartedAt': shiftStartedAt?.millisecondsSinceEpoch,
        'baseSalaryLyd': baseSalaryLyd,
        'overtimeHourlyRateLyd': overtimeHourlyRateLyd,
        'overtimeHours': overtimeHours,
        'deductionsLyd': deductionsLyd,
        'advancesLyd': advancesLyd,
        'payrollPaidThisMonth': payrollPaidThisMonth,
      };

  factory StaffMember.fromMap(Map<String, dynamic> map) => StaffMember(
        id: map['id'] as String? ?? '',
        branch: BranchX.fromCode(map['branch'] as String?),
        name: map['name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        role: StaffRoleX.fromCode(map['role'] as String?),
        pin: map['pin'] as String? ?? '0000',
        shiftType: ShiftTypeX.fromCode(map['shiftType'] as String?),
        onShift: map['onShift'] as bool? ?? false,
        shiftStartedAt: map['shiftStartedAt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['shiftStartedAt'] as int)
            : null,
        baseSalaryLyd: (map['baseSalaryLyd'] as num?)?.toDouble() ?? 0,
        overtimeHourlyRateLyd:
            (map['overtimeHourlyRateLyd'] as num?)?.toDouble() ?? 15,
        overtimeHours: (map['overtimeHours'] as num?)?.toDouble() ?? 0,
        deductionsLyd: (map['deductionsLyd'] as num?)?.toDouble() ?? 0,
        advancesLyd: (map['advancesLyd'] as num?)?.toDouble() ?? 0,
        payrollPaidThisMonth: map['payrollPaidThisMonth'] as bool? ?? false,
      );
}
