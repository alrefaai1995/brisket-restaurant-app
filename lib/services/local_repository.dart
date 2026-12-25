import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed_data.dart';
import '../models/attendance_record.dart';
import '../models/grill_order.dart';
import '../models/purchase_order.dart';
import '../models/raw_material.dart';
import '../models/restaurant_table.dart';
import '../models/staff_member.dart';
import 'brisket_repository.dart';

/// مستودع محلي عبر SharedPreferences يعمل تلقائياً قبل ربط مفاتيح Firebase
/// ليسمح بتشغيل التطبيق واختبار جميع الميزات فوراً دون أي أخطاء.
class LocalBrisketRepository implements BrisketRepository {
  static const _storageKey = 'brisket_mobile_state_v1';

  @override
  bool get isCloudMode => false;

  BrisketSnapshot _seedSnapshot() => BrisketSnapshot(
        staff: SeedData.initialStaff(),
        tables: SeedData.initialTables(),
        menuDishes: SeedData.initialMenu(),
        orders: SeedData.initialOrders(),
        materials: SeedData.initialMaterials(),
        purchaseOrders: SeedData.initialPurchaseOrders(),
        attendance: SeedData.initialAttendance(),
        orderCounter: 403,
        poCounter: 42,
      );

  @override
  Future<BrisketSnapshot> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      final seed = _seedSnapshot();
      await saveSnapshot(seed);
      return seed;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawDishes = map['menuDishes'] as List<dynamic>?;
      return BrisketSnapshot(
        staff: (map['staff'] as List<dynamic>)
            .map((e) => StaffMember.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        tables: (map['tables'] as List<dynamic>)
            .map((e) =>
                RestaurantTable.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        menuDishes: rawDishes != null && rawDishes.isNotEmpty
            ? rawDishes
                .map((e) =>
                    GrillDish.fromMap(Map<String, dynamic>.from(e as Map)))
                .toList()
            : SeedData.initialMenu(),
        orders: (map['orders'] as List<dynamic>)
            .map((e) => GrillOrder.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        materials: (map['materials'] as List<dynamic>)
            .map((e) => RawMaterial.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        purchaseOrders: (map['purchaseOrders'] as List<dynamic>)
            .map((e) =>
                PurchaseOrder.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        attendance: (map['attendance'] as List<dynamic>)
            .map((e) =>
                AttendanceRecord.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList(),
        orderCounter: (map['orderCounter'] as num?)?.toInt() ?? 403,
        poCounter: (map['poCounter'] as num?)?.toInt() ?? 42,
      );
    } catch (_) {
      final seed = _seedSnapshot();
      await saveSnapshot(seed);
      return seed;
    }
  }

  @override
  Future<void> saveSnapshot(BrisketSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'staff': snapshot.staff.map((e) => e.toMap()).toList(),
      'tables': snapshot.tables.map((e) => e.toMap()).toList(),
      'menuDishes': snapshot.menuDishes.map((e) => e.toMap()).toList(),
      'orders': snapshot.orders.map((e) => e.toMap()).toList(),
      'materials': snapshot.materials.map((e) => e.toMap()).toList(),
      'purchaseOrders': snapshot.purchaseOrders.map((e) => e.toMap()).toList(),
      'attendance': snapshot.attendance.map((e) => e.toMap()).toList(),
      'orderCounter': snapshot.orderCounter,
      'poCounter': snapshot.poCounter,
    };
    await prefs.setString(_storageKey, jsonEncode(payload));
  }

  @override
  Future<void> startSync({
    required StaffMember viewer,
    required void Function(CloudUpdate update) onUpdate,
    required void Function(Object error) onError,
  }) async {}

  /// العدّادات المحلية يديرها BrisketProvider لأن الجهاز واحد.
  @override
  Future<int> reserveNumber(NumberSeries series) => throw UnsupportedError(
        'أرقام الوضع المحلي تُدار في BrisketProvider',
      );

  @override
  Future<void> resetToSeedData() async {
    final seed = _seedSnapshot();
    await saveSnapshot(seed);
  }

  @override
  Future<StaffMember?> signInWithEmailPassword({
    required String email,
    required String password,
    required List<StaffMember> knownStaff,
  }) async {
    if (password.trim().length < 4) return null;
    final normalized = email.trim().toLowerCase();
    for (final s in knownStaff) {
      if (s.email.toLowerCase() == normalized) return s;
    }
    return null;
  }

  @override
  Future<StaffMember> registerStaffAuthAccount({
    required StaffMember member,
    required String password,
  }) async {
    return member; // يُحفظ في SharedPreferences عبر saveSnapshot
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<void> receivePurchaseOrderAtomically({
    required PurchaseOrder updatedPo,
    required RawMaterial updatedMaterial,
  }) async {
    // في الوضع المحلي يتم الحفظ مباشرة عبر saveSnapshot في BrisketProvider
  }
}
