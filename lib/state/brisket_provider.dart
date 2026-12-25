import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/seed_data.dart';
import '../models/attendance_record.dart';
import '../models/branch.dart';
import '../models/grill_order.dart';
import '../models/purchase_order.dart';
import '../models/raw_material.dart';
import '../models/restaurant_table.dart';
import '../models/staff_member.dart';
import '../services/brisket_repository.dart';

/// حالة الاتصال بالسحابة التي يجب أن يعرفها الموظف.
enum CloudNotice {
  none,

  /// التعديل محفوظ على الجهاز وينتظر عودة الإنترنت.
  pending,

  /// الخادم رفض آخر تعديل، وعُرضت البيانات الفعلية من جديد.
  rejected,

  /// توقفت متابعة التحديثات من الأجهزة الأخرى.
  disconnected,
}

class BrisketProvider extends ChangeNotifier {
  BrisketProvider({required this.repository});

  final BrisketRepository repository;

  bool isInitializing = true;
  bool isBusy = false;
  String? errorMessage;

  CloudNotice cloudNotice = CloudNotice.none;

  List<StaffMember> allStaff = [];
  List<RestaurantTable> allTables = [];
  List<GrillDish> allMenuDishes = [];
  List<GrillOrder> allOrders = [];
  List<RawMaterial> allMaterials = [];
  List<PurchaseOrder> allPurchaseOrders = [];
  List<AttendanceRecord> allAttendance = [];
  int _orderCounter = 403;
  int _poCounter = 42;

  String? _currentStaffId;

  bool get isCloudMode => repository.isCloudMode;

  StaffMember? get currentStaff {
    if (_currentStaffId == null) return null;
    for (final s in allStaff) {
      if (s.id == _currentStaffId) return s;
    }
    return null;
  }

  bool get isManager => currentStaff?.role == StaffRole.manager;

  // ===========================================================================
  // الفروع: القوائم all* تضم كل الفروع، وما دونها يخص الفرع النشط فقط
  // ===========================================================================

  Branch _managerBranch = Branch.hawari;

  /// المدير يتنقّل بين الفروع، وبقية الموظفين مقيّدون بفرعهم.
  Branch get activeBranch {
    final me = currentStaff;
    if (me == null || me.role == StaffRole.manager) return _managerBranch;
    return me.branch;
  }

  void setActiveBranch(Branch branch) {
    if (!isManager || branch == _managerBranch) return;
    _managerBranch = branch;
    notifyListeners();
  }

  void _signInAs(StaffMember member) {
    _currentStaffId = member.id;
    _managerBranch = member.branch;
  }

  List<StaffMember> get staff =>
      allStaff.where((s) => s.branch == activeBranch).toList();
  List<RestaurantTable> get tables =>
      allTables.where((t) => t.branch == activeBranch).toList();
  List<GrillDish> get menuDishes =>
      allMenuDishes.where((d) => d.branch == activeBranch).toList();
  List<GrillOrder> get orders =>
      allOrders.where((o) => o.branch == activeBranch).toList();
  List<RawMaterial> get materials =>
      allMaterials.where((m) => m.branch == activeBranch).toList();
  List<PurchaseOrder> get purchaseOrders =>
      allPurchaseOrders.where((po) => po.branch == activeBranch).toList();
  List<AttendanceRecord> get attendance =>
      allAttendance.where((a) => a.branch == activeBranch).toList();

  /// عدد طلبات الشراء المنتظرة في فرع محدد (لتنبيه المدير لما يجري في الفرع الآخر).
  int pendingApprovalCountFor(Branch branch) => allPurchaseOrders
      .where(
        (po) =>
            po.branch == branch &&
            po.status == PurchaseOrderStatus.pendingApproval,
      )
      .length;

  // إحصائيات فورية
  List<RawMaterial> get lowStockMaterials =>
      materials.where((m) => m.needsReorder).toList();

  List<PurchaseOrder> get pendingApprovalPOs => purchaseOrders
      .where((po) => po.status == PurchaseOrderStatus.pendingApproval)
      .toList();

  List<GrillOrder> get activeKitchenOrders =>
      orders.where((o) => o.status.isActive).toList();

  double get todaySalesLyd {
    final dayStart = businessDayStart(DateTime.now());
    return orders
        .where(
          (o) =>
              o.status != GrillOrderStatus.cancelled &&
              !o.createdAt.isBefore(dayStart),
        )
        .fold(0, (sum, o) => sum + o.totalLyd);
  }

  double get receivedPurchasesCostLyd => purchaseOrders
      .where((po) => po.status == PurchaseOrderStatus.received)
      .fold(0, (sum, po) => sum + po.totalCostLyd);

  double get totalMonthlyPayrollLyd =>
      staff.fold(0, (sum, s) => sum + s.netSalaryLyd);

  /// يبدأ يوم العمل الساعة 5 صباحاً، فتُحسب طلبات ما بعد منتصف الليل على
  /// اليوم السابق.
  static const _dayStartHour = 5;

  static DateTime businessDayStart(DateTime now) => DateTime(
    now.year,
    now.month,
    now.hour < _dayStartHour ? now.day - 1 : now.day,
    _dayStartHour,
  );

  int get occupiedTablesCount =>
      tables.where((t) => t.status == TableStatus.occupied).length;

  int get onShiftStaffCount => staff.where((s) => s.onShift).length;

  Future<void> initialize() async {
    if (isCloudMode) {
      // قواعد الحماية تمنع أي قراءة قبل الدخول، فالتحميل يتم بعده
      isInitializing = false;
      notifyListeners();
      return;
    }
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
    allStaff = List.of(snap.staff);
    allTables = List.of(snap.tables);
    allMenuDishes = List.of(snap.menuDishes);
    allOrders = List.of(snap.orders);
    allMaterials = List.of(snap.materials);
    allPurchaseOrders = List.of(snap.purchaseOrders);
    allAttendance = List.of(snap.attendance);
    _orderCounter = snap.orderCounter;
    _poCounter = snap.poCounter;
    if (!isCloudMode) _addMissingBranches();
  }

  /// بيانات محفوظة قبل دعم الفروع: كلها تخص الهواري، فنجهّز للفرع الجديد طاولات
  /// فارغة ونسخة من المنيو ومن قائمة المواد برصيد صفر حتى تُدخل القيم الفعلية.
  void _addMissingBranches() {
    for (final branch in Branch.values.skip(1)) {
      if (!allMenuDishes.any((d) => d.branch == branch)) {
        allMenuDishes = [
          ...allMenuDishes,
          ...allMenuDishes
              .where((d) => d.branch == Branch.hawari)
              .map((d) => d.forBranch(branch)),
        ];
      }
      if (allTables.any((t) => t.branch == branch)) continue;
      allTables = [...allTables, ...SeedData.emptyTablesFor(branch)];
      allMaterials = [
        ...allMaterials,
        ...allMaterials
            .where((m) => m.branch == Branch.hawari)
            .map((m) => m.forBranch(branch, currentQty: 0)),
      ];
    }
  }

  /// لا تنتظر الواجهة أكثر من هذا عند انقطاع الإنترنت؛ الحفظ نفسه يستمر.
  static const _networkWait = Duration(seconds: 8);

  Future<void> _persist() async {
    final saving = _save();
    if (!isCloudMode) return saving;
    try {
      await saving.timeout(_networkWait);
      if (cloudNotice == CloudNotice.pending) _setNotice(CloudNotice.none);
    } on TimeoutException {
      _setNotice(CloudNotice.pending);
      unawaited(
        saving.then((_) {
          if (cloudNotice == CloudNotice.pending) {
            _setNotice(CloudNotice.none);
          }
        }, onError: _onSaveRejected),
      );
    } catch (e) {
      await _onSaveRejected(e);
    }
  }

  /// Firestore يعيد المحاولة وحده عند انقطاع الإنترنت، فالخطأ هنا رفض نهائي:
  /// نعيد تحميل البيانات الفعلية بدل إبقاء تعديل لم يُحفظ على الشاشة.
  Future<void> _onSaveRejected(Object error) async {
    debugPrint('رُفض الحفظ: $error');
    if (_syncedAs == null) return; // خرج الموظف قبل وصول الرد
    await reconnect();
    if (cloudNotice == CloudNotice.none) _setNotice(CloudNotice.rejected);
  }

  void _setNotice(CloudNotice value) {
    if (cloudNotice == value) return;
    cloudNotice = value;
    notifyListeners();
  }

  void dismissCloudNotice() => _setNotice(CloudNotice.none);

  // ===========================================================================
  // المزامنة الفورية بين الأجهزة
  // ===========================================================================

  StaffMember? _syncedAs;

  Future<void> _startSync(StaffMember member) async {
    _syncedAs = member;
    await repository.startSync(
      viewer: member,
      onUpdate: _onCloudUpdate,
      onError: (e) {
        debugPrint('توقفت المزامنة: $e');
        _setNotice(CloudNotice.disconnected);
      },
    );
  }

  Future<void> reconnect() async {
    final me = _syncedAs;
    if (me == null) return;
    try {
      await _startSync(me).timeout(_networkWait);
      _setNotice(CloudNotice.none);
    } catch (e) {
      debugPrint('تعذر الاتصال: $e');
      _setNotice(CloudNotice.disconnected);
    }
  }

  void _onCloudUpdate(CloudUpdate update) {
    allStaff = update.staff ?? allStaff;
    allTables = update.tables ?? allTables;
    allMenuDishes = update.menuDishes ?? allMenuDishes;
    allOrders = update.orders ?? allOrders;
    allMaterials = update.materials ?? allMaterials;
    allPurchaseOrders = update.purchaseOrders ?? allPurchaseOrders;
    allAttendance = update.attendance ?? allAttendance;
    if (update.staff != null) _followMyAccount();
    notifyListeners();
  }

  /// إن حذف المدير حسابي أو نقلني أو غيّر دوري وأنا داخل التطبيق.
  void _followMyAccount() {
    final before = _syncedAs;
    if (_currentStaffId == null || before == null) return;
    final me = currentStaff;
    if (me == null) {
      unawaited(logout());
      return;
    }
    final moved = me.role != StaffRole.manager && me.branch != before.branch;
    if (me.role != before.role || moved) {
      _syncedAs = me;
      unawaited(reconnect());
    }
  }

  /// أول دخول لمدير على قاعدة فارغة: طاولات فارغة ومنيو ومواد برصيد صفر
  /// لكل فرع، بلا موظفين أو طلبات تجريبية.
  Future<void> _loadCloudDataFor(StaffMember member) async {
    await _startSync(member);
    if (member.role != StaffRole.manager) return;
    if (allTables.isEmpty && allMenuDishes.isEmpty && allMaterials.isEmpty) {
      allTables = SeedData.emptyTablesFor(Branch.hawari);
      allMenuDishes = List.of(SeedData.grillMenu);
      allMaterials = SeedData.initialMaterials()
          .where((m) => m.branch == Branch.hawari)
          .map((m) => m.copyWith(currentQty: 0))
          .toList();
    }
    _addMissingBranches();
    await _persist();
  }

  final Set<NumberSeries> _reserving = {};

  /// ينفّذ [create] برقم لا يتكرر. يمنع الضغط المزدوج أثناء انتظار الخادم.
  Future<String?> _withNumber(
    NumberSeries series,
    Future<void> Function(int number) create,
  ) async {
    if (!isCloudMode) {
      await create(
        series == NumberSeries.order ? _orderCounter++ : _poCounter++,
      );
      return null;
    }
    if (!_reserving.add(series)) return 'جاري إرسال الطلب السابق...';
    try {
      final int number;
      try {
        number = await repository.reserveNumber(series).timeout(_networkWait);
      } catch (e) {
        debugPrint('تعذر حجز الرقم: $e');
        return 'تعذر إرسال الطلب. تحقق من الإنترنت وحاول مرة أخرى.';
      }
      await create(number);
      return null;
    } finally {
      _reserving.remove(series);
    }
  }

  Future<void> _save() async {
    await repository.saveSnapshot(
      BrisketSnapshot(
        staff: allStaff,
        tables: allTables,
        menuDishes: allMenuDishes,
        orders: allOrders,
        materials: allMaterials,
        purchaseOrders: allPurchaseOrders,
        attendance: allAttendance,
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
    for (final s in allStaff) {
      if (s.pin == trimmed) {
        _signInAs(s);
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
        knownStaff: allStaff,
      );
      if (matched == null) {
        return 'بيانات الدخول غير صحيحة أو الحساب غير مسجّل في فريق Brisket.';
      }
      if (isCloudMode) await _loadCloudDataFor(matched);
      _signInAs(matched);
      return null;
    } catch (e) {
      return 'فشل تسجيل الدخول: $e';
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> loginQuick(String staffId) async {
    _signInAs(allStaff.firstWhere((s) => s.id == staffId));
    notifyListeners();
  }

  Future<void> logout() async {
    _syncedAs = null;
    _currentStaffId = null;
    await repository.signOut();
    if (isCloudMode) {
      _applySnapshot(
        const BrisketSnapshot(
          staff: [],
          tables: [],
          menuDishes: [],
          orders: [],
          materials: [],
          purchaseOrders: [],
          attendance: [],
          orderCounter: 1,
          poCounter: 1,
        ),
      );
      cloudNotice = CloudNotice.none;
    }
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
    allTables = allTables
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
    allTables = allTables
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
    allTables = allTables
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
    allTables = allTables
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
    final target = allTables.firstWhere((t) => t.id == tableId);
    if (target.activeOrderId != null) {
      allOrders = allOrders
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
    allTables = allTables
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
    return _withNumber(NumberSeries.order, (number) async {
      final tb = allTables.firstWhere((t) => t.id == tableId);
      final now = DateTime.now();
      final newOrder = GrillOrder(
        id: 'ord-${now.millisecondsSinceEpoch}',
        branch: tb.branch,
        orderNumber: '#$number',
        tableId: tb.id,
        tableCode: tb.code,
        waiterName: currentStaff?.name ?? 'موظف الصالة',
        items: items,
        status: GrillOrderStatus.pending,
        kitchenNotes: kitchenNotes.trim(),
        createdAt: now,
        updatedAt: now,
      );

      allOrders = [newOrder, ...allOrders];
      allTables = allTables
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
    });
  }

  Future<void> updateOrderStatus(String orderId, GrillOrderStatus next) async {
    final target = allOrders.firstWhere((o) => o.id == orderId);
    allOrders = allOrders
        .map(
          (o) => o.id == orderId
              ? o.copyWith(status: next, updatedAt: DateTime.now())
              : o,
        )
        .toList();

    if (next == GrillOrderStatus.cancelled) {
      allTables = allTables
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
    allMaterials = allMaterials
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
      allMaterials = allMaterials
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
        branch: activeBranch,
        name: name.trim(),
        category: category.trim(),
        unit: unit.trim(),
        currentQty: currentQty < 0 ? 0 : currentQty,
        minThreshold: minThreshold < 0 ? 0 : minThreshold,
        unitCostLyd: unitCostLyd,
        defaultSupplier: defaultSupplier.trim(),
        updatedAt: now,
      );
      allMaterials = [created, ...allMaterials];
    }
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> deleteRawMaterial(String materialId) async {
    allMaterials = allMaterials.where((m) => m.id != materialId).toList();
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

    return _withNumber(NumberSeries.purchaseOrder, (number) async {
      final mat = allMaterials.firstWhere((m) => m.id == materialId);
      final now = DateTime.now();
      final actor = currentStaff;
      final autoApproved = actor?.role == StaffRole.manager;

      final po = PurchaseOrder(
        id: 'po-${now.millisecondsSinceEpoch}',
        branch: mat.branch,
        poNumber: 'PO-${now.year}-${number.toString().padLeft(3, '0')}',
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

      allPurchaseOrders = [po, ...allPurchaseOrders];
      notifyListeners();
      await _persist();
    });
  }

  Future<String?> approvePurchaseOrder(String poId) async {
    if (!isManager) {
      return 'اعتماد طلبات الشراء متاح لصلاحية المدير فقط.';
    }
    allPurchaseOrders = allPurchaseOrders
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
    allPurchaseOrders = allPurchaseOrders
        .map(
          (po) => po.id == poId
              ? po.copyWith(
                  status: PurchaseOrderStatus.rejected,
                  approvedByName: currentStaff?.name ?? 'المدير',
                  rejectionReason: reason.trim().isEmpty
                      ? 'تم الرفض من قبل الإدارة'
                      : reason.trim(),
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
    final po = allPurchaseOrders.firstWhere((p) => p.id == poId);
    if (po.status != PurchaseOrderStatus.approved) {
      return 'لا يمكن استلام الطلب قبل موافقة المدير عليه.';
    }
    final matIndex = allMaterials.indexWhere((m) => m.id == po.materialId);
    if (matIndex == -1) {
      return 'المادة الخام المرتبطة بهذا الطلب غير موجودة في المخزون.';
    }

    final now = DateTime.now();
    final updatedPo = po.copyWith(
      status: PurchaseOrderStatus.received,
      receivedAt: now,
    );
    final oldMat = allMaterials[matIndex];
    final updatedMat = oldMat.copyWith(
      currentQty: oldMat.currentQty + po.quantity,
      unitCostLyd: po.unitCostLyd,
      updatedAt: now,
    );

    try {
      await repository.receivePurchaseOrderAtomically(
        updatedPo: updatedPo,
        updatedMaterial: updatedMat,
      );
    } catch (e) {
      return 'تعذر تأكيد الاستلام: $e';
    }
    if (isCloudMode) return null; // التغيير يصل عبر المزامنة
    allPurchaseOrders = allPurchaseOrders
        .map((p) => p.id == poId ? updatedPo : p)
        .toList();
    allMaterials = allMaterials
        .map((m) => m.id == oldMat.id ? updatedMat : m)
        .toList();
    notifyListeners();
    await _persist();
    return null;
  }

  // ===========================================================================
  // الحضور والانصراف والورديات وحساب الرواتب التلقائي
  // ===========================================================================

  Future<void> toggleClockShift(String staffId) async {
    final target = allStaff.firstWhere((s) => s.id == staffId);
    final now = DateTime.now();
    final starting = !target.onShift;

    allStaff = allStaff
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
      allAttendance = [
        AttendanceRecord(
          id: 'att-${now.millisecondsSinceEpoch}',
          branch: target.branch,
          staffId: target.id,
          staffName: target.name,
          roleLabel: target.role.labelAr,
          clockIn: now,
          shiftLabel: target.shiftType.labelAr,
        ),
        ...allAttendance,
      ];
    } else {
      bool closedOne = false;
      allAttendance = allAttendance.map((rec) {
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
    Branch? branch,
  }) async {
    if (!isManager) return 'تعديل الرواتب متاح للمدير فقط.';
    if (baseSalaryLyd < 0 ||
        overtimeHours < 0 ||
        deductionsLyd < 0 ||
        advancesLyd < 0) {
      return 'القيم المالية لا يمكن أن تكون سالبة.';
    }
    allStaff = allStaff
        .map(
          (s) => s.id == staffId
              ? s.copyWith(
                  branch: branch,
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
    Branch? branch,
  }) async {
    if (!isManager) return 'إضافة الموظفين متاحة للمدير فقط.';
    if (name.trim().isEmpty) return 'يرجى إدخال اسم الموظف.';
    if (!RegExp(r'^\d{4}$').hasMatch(pin.trim())) {
      return 'رمز PIN يجب أن يتكوّن من 4 أرقام.';
    }
    if (allStaff.any((s) => s.pin == pin.trim())) {
      return 'رمز PIN مستخدم بالفعل لموظف آخر.';
    }
    if (baseSalaryLyd <= 0) {
      return 'يرجى إدخال راتب أساسي صحيح بالدينار الليبي.';
    }

    if (isCloudMode) {
      if (email.trim().isEmpty) return 'البريد الإلكتروني مطلوب لدخول الموظف.';
      if (password.trim().length < 6) {
        return 'كلمة المرور يجب ألا تقل عن 6 أحرف.';
      }
    }

    var created = StaffMember(
      id: 'st-${DateTime.now().millisecondsSinceEpoch}',
      branch: branch ?? activeBranch,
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

    if (isCloudMode) {
      try {
        created = await repository.registerStaffAuthAccount(
          member: created,
          password: password.trim(),
        );
      } catch (e) {
        return 'تعذر إنشاء حساب الموظف: $e';
      }
    }

    allStaff = [...allStaff, created];
    notifyListeners();
    await _persist();
    return null;
  }

  Future<String?> deleteStaffMember(String staffId) async {
    if (!isManager) return 'حذف الموظفين متاح للمدير فقط.';
    if (staffId == _currentStaffId) {
      return 'لا يمكن حذف الحساب المسجّل الدخول به حالياً.';
    }
    allStaff = allStaff.where((s) => s.id != staffId).toList();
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
      allMenuDishes = allMenuDishes
          .map(
            (d) => d.id == existingId
                ? d.copyWith(
                    name: name.trim(),
                    category: category.trim().isEmpty
                        ? 'مشويات فحم'
                        : category.trim(),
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
        branch: activeBranch,
        name: name.trim(),
        category: category.trim().isEmpty ? 'مشويات فحم' : category.trim(),
        priceLyd: priceLyd,
        prepMinutes: prepMinutes > 0 ? prepMinutes : 10,
        available: available,
      );
      allMenuDishes = [created, ...allMenuDishes];
    }
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> toggleDishAvailability(String dishId) async {
    allMenuDishes = allMenuDishes
        .map((d) => d.id == dishId ? d.copyWith(available: !d.available) : d)
        .toList();
    notifyListeners();
    await _persist();
  }

  Future<String?> deleteMenuDish(String dishId) async {
    if (!isManager) return 'حذف الأصناف متاح للمدير فقط.';
    allMenuDishes = allMenuDishes.where((d) => d.id != dishId).toList();
    notifyListeners();
    await _persist();
    return null;
  }

  Future<void> resetDemoData() async {
    if (isCloudMode) return;
    isBusy = true;
    notifyListeners();
    try {
      await repository.resetToSeedData();
      final snap = await repository.loadAll();
      _applySnapshot(snap);
      if (_currentStaffId != null &&
          !allStaff.any((s) => s.id == _currentStaffId)) {
        _signInAs(allStaff.first);
      }
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }
}
