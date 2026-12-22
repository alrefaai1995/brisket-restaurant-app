import 'package:flutter/foundation.dart';

import '../models/attendance_record.dart';
import '../models/grill_order.dart';
import '../models/purchase_order.dart';
import '../models/raw_material.dart';
import '../models/restaurant_table.dart';
import '../models/staff_member.dart';
import '../services/brisket_repository.dart';

class BrisketProvider extends ChangeNotifier {
  BrisketProvider({required this.repository});

  final BrisketRepository repository;

  bool isInitializing = true;
  bool isBusy = false;
  String? errorMessage;

  List<StaffMember> staff = [];
  List<RestaurantTable> tables = [];
  List<GrillDish> menuDishes = [];
  List<GrillOrder> orders = [];
  List<RawMaterial> materials = [];
  List<PurchaseOrder> purchaseOrders = [];
  List<AttendanceRecord> attendance = [];
  int _orderCounter = 403;
  int _poCounter = 42;

  String? _currentStaffId;

  bool get isCloudMode => repository.isCloudMode;

  StaffMember? get currentStaff {
    if (_currentStaffId == null) return null;
    for (final s in staff) {
      if (s.id == _currentStaffId) return s;
    }
    return null;
  }

  bool get isManager => currentStaff?.role == StaffRole.manager;

  // إحصائيات فورية
  List<RawMaterial> get lowStockMaterials =>
      materials.where((m) => m.needsReorder).toList();

  List<PurchaseOrder> get pendingApprovalPOs => purchaseOrders
      .where((po) => po.status == PurchaseOrderStatus.pendingApproval)
      .toList();

  List<GrillOrder> get activeKitchenOrders =>
      orders.where((o) => o.status.isActive).toList();

  double get todaySalesLyd => orders
      .where((o) => o.status != GrillOrderStatus.cancelled)
      .fold(0, (sum, o) => sum + o.totalLyd);

  double get receivedPurchasesCostLyd => purchaseOrders
      .where((po) => po.status == PurchaseOrderStatus.received)
      .fold(0, (sum, po) => sum + po.totalCostLyd);

  double get totalMonthlyPayrollLyd =>
      staff.fold(0, (sum, s) => sum + s.netSalaryLyd);

  int get occupiedTablesCount =>
      tables.where((t) => t.status == TableStatus.occupied).length;

  int get onShiftStaffCount => staff.where((s) => s.onShift).length;

  Future<void> initialize() async {
    isInitializing = true;
    errorMessage = null;
    notifyListeners();
    try {
      final snap = await repository.loadAll();
      _applySnapshot(snap);
    } catch (e) {
      errorMessage = 'تعذر تحميل البيانات: $e';
    } finally {
      isInitializing = false;
      notifyListeners();
    }
  }

  void _applySnapshot(BrisketSnapshot snap) {
    staff = List.of(snap.staff);
    tables = List.of(snap.tables);
    menuDishes = List.of(snap.menuDishes);
    orders = List.of(snap.orders);
    materials = List.of(snap.materials);
    purchaseOrders = List.of(snap.purchaseOrders);
    attendance = List.of(snap.attendance);
    _orderCounter = snap.orderCounter;
    _poCounter = snap.poCounter;
  }

  Future<void> _persist() async {
    await repository.saveSnapshot(
      BrisketSnapshot(
        staff: staff,
        tables: tables,
        menuDishes: menuDishes,
        orders: orders,
        materials: materials,
        purchaseOrders: purchaseOrders,
        attendance: attendance,
        orderCounter: _orderCounter,
        poCounter: _poCounter,
      ),
    );
  }

  // ===========================================================================
  // المصادقة وتسجيل الدخول (PIN سريع أو Firebase Email/Password)
  // ===========================================================================

  Future<String?> loginWithPin(String pin) async {
    final trimmed = pin.trim();
    for (final s in staff) {
      if (s.pin == trimmed) {
        _currentStaffId = s.id;
        notifyListeners();
        return null;
      }
    }
    return 'رمز PIN غير صحيح. جرّب أحد رموز الموظفين الموضحة أسفل الشاشة.';
  }

  Future<String?> loginWithEmailPassword(String email, String password) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      return 'يرجى إدخال البريد الإلكتروني وكلمة المرور.';
    }
    isBusy = true;
    notifyListeners();
    try {
      final matched = await repository.signInWithEmailPassword(
        email: email,
        password: password,
        knownStaff: staff,
      );
      if (matched == null) {
        return 'بيانات الدخول غير صحيحة أو الحساب غير مسجّل في فريق Brisket.';
      }
      _currentStaffId = matched.id;
      return null;
    } catch (e) {
      return 'فشل تسجيل الدخول: $e';
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> loginQuick(String staffId) async {
    _currentStaffId = staffId;
    notifyListeners();
  }

  Future<void> logout() async {
    await repository.signOut();
    _currentStaffId = null;
    notifyListeners();
  }

  // ===========================================================================
  // الصالة والطاولات والحجوزات + طلبات المشويات والمطبخ (KDS)
  // ===========================================================================

  Future<String?> reserveTable({
    required String tableId,
    required String guestName,
    required String phone,
    required String time,
    required int guests,
  }) async {
    if (guestName.trim().isEmpty || time.trim().isEmpty) {
      return 'يرجى إدخال اسم صاحب الحجز ووقت الحضور.';
    }
    tables = tables
        .map(
          (t) => t.id == tableId
              ? t.copyWith(
                  status: TableStatus.reserved,
                  reservationName: guestName.trim(),
                  reservationPhone: phone.trim(),
                  reservationTime: time.trim(),
                  guestCount: guests,
                )
              : t,
        )
        .toList();
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> cancelReservation(String tableId) async {
    tables = tables
        .map(
          (t) => t.id == tableId
              ? t.copyWith(
                  status: TableStatus.available,
                  guestCount: 0,
                  clearReservation: true,
                )
              : t,
        )
        .toList();
    notifyListeners();
    await _persist();
  }

  Future<void> seatReservedTable(String tableId) async {
    tables = tables
        .map(
          (t) => t.id == tableId
              ? t.copyWith(
                  status: TableStatus.occupied,
                  occupiedSince: DateTime.now(),
                )
              : t,
        )
        .toList();
    notifyListeners();
    await _persist();
  }

  Future<void> markTableClean(String tableId) async {
    tables = tables
        .map(
          (t) => t.id == tableId
              ? t.copyWith(
                  status: TableStatus.available,
                  guestCount: 0,
                  clearActiveOrder: true,
                  clearReservation: true,
                  clearOccupiedSince: true,
                )
              : t,
        )
        .toList();
    notifyListeners();
    await _persist();
  }

  Future<void> closeTableAndClean(String tableId) async {
    final target = tables.firstWhere((t) => t.id == tableId);
    if (target.activeOrderId != null) {
      orders = orders
          .map(
            (o) => o.id == target.activeOrderId
                ? o.copyWith(
                    status: GrillOrderStatus.served,
                    updatedAt: DateTime.now(),
                  )
                : o,
          )
          .toList();
    }
    tables = tables
        .map(
          (t) => t.id == tableId
              ? t.copyWith(
                  status: TableStatus.cleaning,
                  guestCount: 0,
                  clearActiveOrder: true,
                  clearOccupiedSince: true,
                )
              : t,
        )
        .toList();
    notifyListeners();
    await _persist();
  }

  Future<String?> createGrillOrder({
    required String tableId,
    required List<OrderLineItem> items,
    required String kitchenNotes,
    required int guestCount,
  }) async {
    if (items.isEmpty) {
      return 'يرجى اختيار صنف واحد على الأقل قبل إرسال الطلب للمطبخ.';
    }
    final tb = tables.firstWhere((t) => t.id == tableId);
    final now = DateTime.now();
    final newOrder = GrillOrder(
      id: 'ord-${now.millisecondsSinceEpoch}',
      orderNumber: '#${_orderCounter++}',
      tableId: tb.id,
      tableCode: tb.code,
      waiterName: currentStaff?.name ?? 'موظف الصالة',
      items: items,
      status: GrillOrderStatus.pending,
      kitchenNotes: kitchenNotes.trim(),
      createdAt: now,
      updatedAt: now,
    );

    orders = [newOrder, ...orders];
    tables = tables
        .map(
          (t) => t.id == tb.id
              ? t.copyWith(
                  status: TableStatus.occupied,
                  activeOrderId: newOrder.id,
                  guestCount: guestCount > 0 ? guestCount : t.seats,
                  occupiedSince: t.occupiedSince ?? now,
                  clearReservation: true,
                )
              : t,
        )
        .toList();
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> updateOrderStatus(String orderId, GrillOrderStatus next) async {
    final target = orders.firstWhere((o) => o.id == orderId);
    orders = orders
        .map(
          (o) => o.id == orderId
              ? o.copyWith(status: next, updatedAt: DateTime.now())
              : o,
        )
        .toList();

    if (next == GrillOrderStatus.cancelled) {
      tables = tables
          .map(
            (t) => t.activeOrderId == target.id
                ? t.copyWith(
                    status: TableStatus.available,
                    guestCount: 0,
                    clearActiveOrder: true,
                    clearOccupiedSince: true,
                  )
                : t,
          )
          .toList();
    }
    notifyListeners();
    await _persist();
  }

  // ===========================================================================
  // المخزون والمواد الخام وتنبيهات النقص
  // ===========================================================================

  Future<void> adjustMaterialStock(String materialId, double delta) async {
    materials = materials
        .map(
          (m) => m.id == materialId
              ? m.copyWith(
                  currentQty: (m.currentQty + delta).clamp(0, 99999).toDouble(),
                  updatedAt: DateTime.now(),
                )
              : m,
        )
        .toList();
    notifyListeners();
    await _persist();
  }

  Future<String?> saveRawMaterial({
    String? existingId,
    required String name,
    required String category,
    required String unit,
    required double currentQty,
    required double minThreshold,
    required double unitCostLyd,
    required String defaultSupplier,
  }) async {
    if (name.trim().isEmpty) return 'يرجى إدخال اسم المادة الخام.';
    if (unitCostLyd <= 0) return 'يرجى إدخال تكلفة وحدة صحيحة بالدينار الليبي.';

    final now = DateTime.now();
    if (existingId != null) {
      materials = materials
          .map(
            (m) => m.id == existingId
                ? m.copyWith(
                    name: name.trim(),
                    category: category.trim(),
                    unit: unit.trim(),
                    currentQty: currentQty < 0 ? 0 : currentQty,
                    minThreshold: minThreshold < 0 ? 0 : minThreshold,
                    unitCostLyd: unitCostLyd,
                    defaultSupplier: defaultSupplier.trim(),
                    updatedAt: now,
                  )
                : m,
          )
          .toList();
    } else {
      final created = RawMaterial(
        id: 'rm-${now.millisecondsSinceEpoch}',
        name: name.trim(),
        category: category.trim(),
        unit: unit.trim(),
        currentQty: currentQty < 0 ? 0 : currentQty,
        minThreshold: minThreshold < 0 ? 0 : minThreshold,
        unitCostLyd: unitCostLyd,
        defaultSupplier: defaultSupplier.trim(),
        updatedAt: now,
      );
      materials = [created, ...materials];
    }
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> deleteRawMaterial(String materialId) async {
    materials = materials.where((m) => m.id != materialId).toList();
    notifyListeners();
    await _persist();
  }

  // ===========================================================================
  // متابعة المشتريات (إنشاء -> موافقة المدير -> استلام وإضافة تلقائية للمخزون)
  // ===========================================================================

  Future<String?> createPurchaseOrder({
    required String materialId,
    required double quantity,
    required double unitCostLyd,
    required String supplierName,
    required String notes,
  }) async {
    if (quantity <= 0) return 'يجب أن تكون الكمية المطلوبة أكبر من صفر.';
    if (unitCostLyd <= 0) return 'يرجى إدخال سعر وحدة صحيح بالدينار الليبي.';
    if (supplierName.trim().isEmpty) return 'يرجى إدخال اسم المورّد.';

    final mat = materials.firstWhere((m) => m.id == materialId);
    final now = DateTime.now();
    final actor = currentStaff;
    final autoApproved = actor?.role == StaffRole.manager;

    final po = PurchaseOrder(
      id: 'po-${now.millisecondsSinceEpoch}',
      poNumber: 'PO-${now.year}-${(_poCounter++).toString().padLeft(3, '0')}',
      materialId: mat.id,
      materialName: mat.name,
      unit: mat.unit,
      quantity: quantity,
      unitCostLyd: unitCostLyd,
      supplierName: supplierName.trim(),
      requestedByName: actor?.name ?? 'مسؤول المشتريات',
      status: autoApproved
          ? PurchaseOrderStatus.approved
          : PurchaseOrderStatus.pendingApproval,
      approvedByName: autoApproved ? actor?.name : null,
      notes: notes.trim(),
      createdAt: now,
    );

    purchaseOrders = [po, ...purchaseOrders];
    notifyListeners();
    await _persist();
    return null;
  }

  Future<String?> approvePurchaseOrder(String poId) async {
    if (!isManager) {
      return 'اعتماد طلبات الشراء متاح لصلاحية المدير فقط.';
    }
    purchaseOrders = purchaseOrders
        .map(
          (po) => po.id == poId
              ? po.copyWith(
                  status: PurchaseOrderStatus.approved,
                  approvedByName: currentStaff?.name ?? 'المدير',
                )
              : po,
        )
        .toList();
    notifyListeners();
    await _persist();
    return null;
  }

  Future<String?> rejectPurchaseOrder(String poId, String reason) async {
    if (!isManager) {
      return 'رفض طلبات الشراء متاح لصلاحية المدير فقط.';
    }
    purchaseOrders = purchaseOrders
        .map(
          (po) => po.id == poId
              ? po.copyWith(
                  status: PurchaseOrderStatus.rejected,
                  approvedByName: currentStaff?.name ?? 'المدير',
                  rejectionReason:
                      reason.trim().isEmpty ? 'تم الرفض من قبل الإدارة' : reason.trim(),
                )
              : po,
        )
        .toList();
    notifyListeners();
    await _persist();
    return null;
  }

  /// استلام طلب شراء معتمد وإضافة الكمية تلقائياً إلى رصيد المادة الخام في المخزون.
  Future<String?> receivePurchaseOrderIntoStock(String poId) async {
    final po = purchaseOrders.firstWhere((p) => p.id == poId);
    if (po.status != PurchaseOrderStatus.approved) {
      return 'لا يمكن استلام الطلب قبل موافقة المدير عليه.';
    }
    final matIndex = materials.indexWhere((m) => m.id == po.materialId);
    if (matIndex == -1) {
      return 'المادة الخام المرتبطة بهذا الطلب غير موجودة في المخزون.';
    }

    final now = DateTime.now();
    final updatedPo = po.copyWith(
      status: PurchaseOrderStatus.received,
      receivedAt: now,
    );
    final oldMat = materials[matIndex];
    final updatedMat = oldMat.copyWith(
      currentQty: oldMat.currentQty + po.quantity,
      unitCostLyd: po.unitCostLyd,
      updatedAt: now,
    );

    purchaseOrders =
        purchaseOrders.map((p) => p.id == poId ? updatedPo : p).toList();
    materials =
        materials.map((m) => m.id == oldMat.id ? updatedMat : m).toList();
    notifyListeners();

    await repository.receivePurchaseOrderAtomically(
      updatedPo: updatedPo,
      updatedMaterial: updatedMat,
    );
    await _persist();
    return null;
  }

  // ===========================================================================
  // الحضور والانصراف والورديات وحساب الرواتب التلقائي
  // ===========================================================================

  Future<void> toggleClockShift(String staffId) async {
    final target = staff.firstWhere((s) => s.id == staffId);
    final now = DateTime.now();
    final starting = !target.onShift;

    staff = staff
        .map(
          (s) => s.id == staffId
              ? s.copyWith(
                  onShift: starting,
                  shiftStartedAt: starting ? now : null,
                  clearShiftStartedAt: !starting,
                )
              : s,
        )
        .toList();

    if (starting) {
      attendance = [
        AttendanceRecord(
          id: 'att-${now.millisecondsSinceEpoch}',
          staffId: target.id,
          staffName: target.name,
          roleLabel: target.role.labelAr,
          clockIn: now,
          shiftLabel: target.shiftType.labelAr,
        ),
        ...attendance,
      ];
    } else {
      bool closedOne = false;
      attendance = attendance.map((rec) {
        if (!closedOne && rec.staffId == staffId && rec.isOpen) {
          closedOne = true;
          return rec.copyWith(clockOut: now);
        }
        return rec;
      }).toList();
    }

    notifyListeners();
    await _persist();
  }

  Future<String?> updateStaffPayroll({
    required String staffId,
    required double baseSalaryLyd,
    required double overtimeHourlyRateLyd,
    required double overtimeHours,
    required double deductionsLyd,
    required double advancesLyd,
    required ShiftType shiftType,
    bool? payrollPaidThisMonth,
  }) async {
    if (!isManager) return 'تعديل الرواتب متاح للمدير فقط.';
    if (baseSalaryLyd < 0 || overtimeHours < 0 || deductionsLyd < 0 || advancesLyd < 0) {
      return 'القيم المالية لا يمكن أن تكون سالبة.';
    }
    staff = staff
        .map(
          (s) => s.id == staffId
              ? s.copyWith(
                  baseSalaryLyd: baseSalaryLyd,
                  overtimeHourlyRateLyd: overtimeHourlyRateLyd,
                  overtimeHours: overtimeHours,
                  deductionsLyd: deductionsLyd,
                  advancesLyd: advancesLyd,
                  shiftType: shiftType,
                  payrollPaidThisMonth:
                      payrollPaidThisMonth ?? s.payrollPaidThisMonth,
                )
              : s,
        )
        .toList();
    notifyListeners();
    await _persist();
    return null;
  }

  Future<String?> addStaffMember({
    required String name,
    required String email,
    required String phone,
    required StaffRole role,
    required String pin,
    required ShiftType shiftType,
    required double baseSalaryLyd,
    required String password,
  }) async {
    if (!isManager) return 'إضافة الموظفين متاحة للمدير فقط.';
    if (name.trim().isEmpty) return 'يرجى إدخال اسم الموظف.';
    if (!RegExp(r'^\d{4}$').hasMatch(pin.trim())) {
      return 'رمز PIN يجب أن يتكوّن من 4 أرقام.';
    }
    if (staff.any((s) => s.pin == pin.trim())) {
      return 'رمز PIN مستخدم بالفعل لموظف آخر.';
    }
    if (baseSalaryLyd <= 0) return 'يرجى إدخال راتب أساسي صحيح بالدينار الليبي.';

    final created = StaffMember(
      id: 'st-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim().isEmpty
          ? 'staff${DateTime.now().millisecondsSinceEpoch}@brisket.ly'
          : email.trim(),
      phone: phone.trim(),
      role: role,
      pin: pin.trim(),
      shiftType: shiftType,
      onShift: false,
      baseSalaryLyd: baseSalaryLyd,
      overtimeHourlyRateLyd: 15,
      overtimeHours: 0,
      deductionsLyd: 0,
      advancesLyd: 0,
    );

    if (repository.isCloudMode && password.trim().length >= 6) {
      await repository.registerStaffAuthAccount(
        member: created,
        password: password.trim(),
      );
    }

    staff = [...staff, created];
    notifyListeners();
    await _persist();
    return null;
  }

  Future<String?> deleteStaffMember(String staffId) async {
    if (!isManager) return 'حذف الموظفين متاح للمدير فقط.';
    if (staffId == _currentStaffId) {
      return 'لا يمكن حذف الحساب المسجّل الدخول به حالياً.';
    }
    staff = staff.where((s) => s.id != staffId).toList();
    notifyListeners();
    await _persist();
    return null;
  }

  // ===========================================================================
  // إدارة قائمة المشويات (إضافة / تعديل / حذف / إيقاف التوفر الفوري)
  // ===========================================================================

  Future<String?> saveMenuDish({
    String? existingId,
    required String name,
    required String category,
    required double priceLyd,
    required int prepMinutes,
    bool available = true,
  }) async {
    if (!isManager) return 'إضافة وتعديل أصناف القائمة متاح للمدير فقط.';
    if (name.trim().isEmpty) return 'يرجى إدخال اسم الطبق.';
    if (priceLyd <= 0) return 'يرجى إدخال سعر صحيح بالدينار الليبي.';

    if (existingId != null) {
      menuDishes = menuDishes
          .map(
            (d) => d.id == existingId
                ? d.copyWith(
                    name: name.trim(),
                    category: category.trim().isEmpty ? 'مشويات فحم' : category.trim(),
                    priceLyd: priceLyd,
                    prepMinutes: prepMinutes > 0 ? prepMinutes : 10,
                    available: available,
                  )
                : d,
          )
          .toList();
    } else {
      final created = GrillDish(
        id: 'd-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        category: category.trim().isEmpty ? 'مشويات فحم' : category.trim(),
        priceLyd: priceLyd,
        prepMinutes: prepMinutes > 0 ? prepMinutes : 10,
        available: available,
      );
      menuDishes = [created, ...menuDishes];
    }
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> toggleDishAvailability(String dishId) async {
    menuDishes = menuDishes
        .map(
          (d) => d.id == dishId ? d.copyWith(available: !d.available) : d,
        )
        .toList();
    notifyListeners();
    await _persist();
  }

  Future<String?> deleteMenuDish(String dishId) async {
    if (!isManager) return 'حذف الأصناف متاح للمدير فقط.';
    menuDishes = menuDishes.where((d) => d.id != dishId).toList();
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> resetDemoData() async {
    isBusy = true;
    notifyListeners();
    try {
      await repository.resetToSeedData();
      final snap = await repository.loadAll();
      _applySnapshot(snap);
      if (_currentStaffId != null &&
          !staff.any((s) => s.id == _currentStaffId)) {
        _currentStaffId = staff.first.id;
      }
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }
}
