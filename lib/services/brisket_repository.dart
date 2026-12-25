import '../models/attendance_record.dart';
import '../models/grill_order.dart';
import '../models/purchase_order.dart';
import '../models/raw_material.dart';
import '../models/restaurant_table.dart';
import '../models/staff_member.dart';

class BrisketSnapshot {
  const BrisketSnapshot({
    required this.staff,
    required this.tables,
    required this.menuDishes,
    required this.orders,
    required this.materials,
    required this.purchaseOrders,
    required this.attendance,
    required this.orderCounter,
    required this.poCounter,
  });

  final List<StaffMember> staff;
  final List<RestaurantTable> tables;
  final List<GrillDish> menuDishes;
  final List<GrillOrder> orders;
  final List<RawMaterial> materials;
  final List<PurchaseOrder> purchaseOrders;
  final List<AttendanceRecord> attendance;
  final int orderCounter;
  final int poCounter;
}

/// تحديث وارد من السحابة؛ الحقول الفارغة لم تتغيّر.
class CloudUpdate {
  const CloudUpdate({
    this.staff,
    this.tables,
    this.menuDishes,
    this.orders,
    this.materials,
    this.purchaseOrders,
    this.attendance,
  });

  final List<StaffMember>? staff;
  final List<RestaurantTable>? tables;
  final List<GrillDish>? menuDishes;
  final List<GrillOrder>? orders;
  final List<RawMaterial>? materials;
  final List<PurchaseOrder>? purchaseOrders;
  final List<AttendanceRecord>? attendance;
}

enum NumberSeries { order, purchaseOrder }

/// عقد موحّد للوصول للبيانات — يُنفّذ عبر Firebase Firestore أو محلياً للتجربة الفورية.
abstract class BrisketRepository {
  bool get isCloudMode;

  /// الوضع المحلي فقط؛ السحابة تستخدم [startSync].
  Future<BrisketSnapshot> loadAll();

  /// يتابع ما يحق لـ[viewer] قراءته ويبلّغ [onUpdate] بكل تغيير من أي جهاز.
  /// يكتمل بعد وصول البيانات الأولى كاملة. [onError] لانقطاع المتابعة بعدها.
  Future<void> startSync({
    required StaffMember viewer,
    required void Function(CloudUpdate update) onUpdate,
    required void Function(Object error) onError,
  });

  /// رقم تسلسلي لا يتكرر بين الأجهزة.
  Future<int> reserveNumber(NumberSeries series);

  Future<void> saveSnapshot(BrisketSnapshot snapshot);
  Future<void> resetToSeedData();

  Future<StaffMember?> signInWithEmailPassword({
    required String email,
    required String password,
    required List<StaffMember> knownStaff,
  });

  /// يعيد الموظف بمعرّفه النهائي (uid في Firebase).
  Future<StaffMember> registerStaffAuthAccount({
    required StaffMember member,
    required String password,
  });

  Future<void> signOut();

  /// استلام طلب شراء معتمد وإضافة الكمية للمخزون بشكل ذري (Transaction في Firestore).
  Future<void> receivePurchaseOrderAtomically({
    required PurchaseOrder updatedPo,
    required RawMaterial updatedMaterial,
  });
}
