import '../models/attendance_record.dart';
import '../models/branch.dart';
import '../models/grill_order.dart';
import '../models/purchase_order.dart';
import '../models/raw_material.dart';
import '../models/restaurant_table.dart';
import '../models/staff_member.dart';

class SeedData {
  static const List<GrillDish> grillMenu = [
    GrillDish(id: 'd-1', name: 'بريسكت مدخن 12 ساعة (250غ)', category: 'مشويات مدخنة', priceLyd: 62, prepMinutes: 12),
    GrillDish(id: 'd-2', name: 'ريش ضاني مشوية على الفحم', category: 'مشويات فحم', priceLyd: 75, prepMinutes: 15),
    GrillDish(id: 'd-3', name: 'مشكل مشويات بريسكت للعائلات', category: 'مشويات فحم', priceLyd: 185, prepMinutes: 20),
    GrillDish(id: 'd-4', name: 'أضلاع بقر قصيرة مدخنة (شورت ريبس)', category: 'مشويات مدخنة', priceLyd: 78, prepMinutes: 14),
    GrillDish(id: 'd-5', name: 'كباب لحم بلدي مشوي', category: 'مشويات فحم', priceLyd: 48, prepMinutes: 12),
    GrillDish(id: 'd-6', name: 'شيش طاووق متبّل على الفحم', category: 'مشويات فحم', priceLyd: 38, prepMinutes: 11),
    GrillDish(id: 'd-7', name: 'برجر بريسكت بالجبن المدخن', category: 'ساندويتشات', priceLyd: 34, prepMinutes: 9),
    GrillDish(id: 'd-8', name: 'بطاطس بابريكا مدخنة وسلطات', category: 'مقبلات', priceLyd: 16, prepMinutes: 5),
    GrillDish(id: 'd-9', name: 'موهيتو ليمون نعناع طازج', category: 'مشروبات', priceLyd: 12, prepMinutes: 3),
  ];

  static List<GrillDish> initialMenu() => [
        ...grillMenu,
        ...grillMenu.map((d) => d.forBranch(Branch.rahba)),
      ];

  static List<StaffMember> initialStaff() {
    final now = DateTime.now();
    return [
      StaffMember(
        id: 'st-manager',
        name: 'خالد المنصور',
        email: 'manager@brisket.ly',
        phone: '091-555-0101',
        role: StaffRole.manager,
        pin: '1111',
        shiftType: ShiftType.full,
        onShift: true,
        shiftStartedAt: now.subtract(const Duration(hours: 3, minutes: 20)),
        baseSalaryLyd: 3200,
        overtimeHourlyRateLyd: 25,
        overtimeHours: 6,
        deductionsLyd: 0,
        advancesLyd: 200,
      ),
      StaffMember(
        id: 'st-waiter',
        name: 'سالم الورفلي',
        email: 'waiter@brisket.ly',
        phone: '092-555-0144',
        role: StaffRole.waiter,
        pin: '2222',
        shiftType: ShiftType.evening,
        onShift: true,
        shiftStartedAt: now.subtract(const Duration(hours: 2, minutes: 45)),
        baseSalaryLyd: 1650,
        overtimeHourlyRateLyd: 15,
        overtimeHours: 8,
        deductionsLyd: 50,
        advancesLyd: 150,
      ),
      StaffMember(
        id: 'st-kitchen',
        name: 'عمر الباشا',
        email: 'chef@brisket.ly',
        phone: '091-555-0188',
        role: StaffRole.kitchen,
        pin: '3333',
        shiftType: ShiftType.evening,
        onShift: true,
        shiftStartedAt: now.subtract(const Duration(hours: 4, minutes: 10)),
        baseSalaryLyd: 2500,
        overtimeHourlyRateLyd: 20,
        overtimeHours: 10,
        deductionsLyd: 0,
        advancesLyd: 300,
      ),
      StaffMember(
        id: 'st-procurement',
        name: 'طارق العبدلي',
        email: 'purchasing@brisket.ly',
        phone: '094-555-0193',
        role: StaffRole.procurement,
        pin: '4444',
        shiftType: ShiftType.morning,
        onShift: true,
        shiftStartedAt: now.subtract(const Duration(hours: 5, minutes: 5)),
        baseSalaryLyd: 2100,
        overtimeHourlyRateLyd: 18,
        overtimeHours: 4,
        deductionsLyd: 0,
        advancesLyd: 0,
      ),
      StaffMember(
        id: 'st-waiter-2',
        name: 'أنس الزنتاني',
        email: 'anas@brisket.ly',
        phone: '092-555-0167',
        role: StaffRole.waiter,
        pin: '5555',
        shiftType: ShiftType.morning,
        onShift: false,
        baseSalaryLyd: 1550,
        overtimeHourlyRateLyd: 15,
        overtimeHours: 3,
        deductionsLyd: 75,
        advancesLyd: 0,
      ),
      const StaffMember(
        id: 'st-waiter-rahba',
        branch: Branch.rahba,
        name: 'موظف صالة تجريبي — الرحبة',
        email: 'waiter.rahba@brisket.ly',
        phone: '',
        role: StaffRole.waiter,
        pin: '6666',
        shiftType: ShiftType.evening,
        onShift: false,
        baseSalaryLyd: 1600,
        overtimeHourlyRateLyd: 15,
        overtimeHours: 0,
        deductionsLyd: 0,
        advancesLyd: 0,
      ),
      const StaffMember(
        id: 'st-kitchen-rahba',
        branch: Branch.rahba,
        name: 'شيف تجريبي — الرحبة',
        email: 'chef.rahba@brisket.ly',
        phone: '',
        role: StaffRole.kitchen,
        pin: '7777',
        shiftType: ShiftType.evening,
        onShift: false,
        baseSalaryLyd: 2400,
        overtimeHourlyRateLyd: 20,
        overtimeHours: 0,
        deductionsLyd: 0,
        advancesLyd: 0,
      ),
    ];
  }

  static List<RestaurantTable> initialTables() {
    final now = DateTime.now();
    return [
      const RestaurantTable(id: 't-1', code: 'T1', seats: 4, zone: TableZone.indoor, status: TableStatus.available),
      RestaurantTable(
        id: 't-2',
        code: 'T2',
        seats: 4,
        zone: TableZone.indoor,
        status: TableStatus.occupied,
        guestCount: 4,
        activeOrderId: 'ord-1001',
        occupiedSince: now.subtract(const Duration(minutes: 24)),
      ),
      const RestaurantTable(id: 't-3', code: 'T3', seats: 6, zone: TableZone.indoor, status: TableStatus.cleaning),
      RestaurantTable(
        id: 't-4',
        code: 'T4',
        seats: 6,
        zone: TableZone.terrace,
        status: TableStatus.occupied,
        guestCount: 5,
        activeOrderId: 'ord-1002',
        occupiedSince: now.subtract(const Duration(minutes: 11)),
      ),
      const RestaurantTable(
        id: 't-5',
        code: 'T5',
        seats: 4,
        zone: TableZone.terrace,
        status: TableStatus.reserved,
        guestCount: 4,
        reservationName: 'م. عبدالرحمن الفيتوري',
        reservationPhone: '091-440-8812',
        reservationTime: '20:30',
      ),
      const RestaurantTable(id: 't-6', code: 'T6', seats: 2, zone: TableZone.terrace, status: TableStatus.available),
      const RestaurantTable(
        id: 't-7',
        code: 'VIP-1',
        seats: 8,
        zone: TableZone.vip,
        status: TableStatus.reserved,
        guestCount: 8,
        reservationName: 'عائلة الغرياني',
        reservationPhone: '092-770-3321',
        reservationTime: '21:00',
      ),
      const RestaurantTable(id: 't-8', code: 'VIP-2', seats: 6, zone: TableZone.vip, status: TableStatus.available),
      ...emptyTablesFor(Branch.rahba),
    ];
  }

  /// طاولات فارغة لفرع جديد بنفس توزيع الصالة الافتراضي.
  static List<RestaurantTable> emptyTablesFor(Branch branch) {
    const layout = [
      ('T1', 4, TableZone.indoor),
      ('T2', 4, TableZone.indoor),
      ('T3', 6, TableZone.indoor),
      ('T4', 6, TableZone.terrace),
      ('T5', 4, TableZone.terrace),
      ('T6', 2, TableZone.terrace),
      ('VIP-1', 8, TableZone.vip),
      ('VIP-2', 6, TableZone.vip),
    ];
    return [
      for (final (index, (code, seats, zone)) in layout.indexed)
        RestaurantTable(
          id: 't-${index + 1}-${branch.name}',
          branch: branch,
          code: code,
          seats: seats,
          zone: zone,
          status: TableStatus.available,
        ),
    ];
  }

  static List<GrillOrder> initialOrders() {
    final now = DateTime.now();
    return [
      GrillOrder(
        id: 'ord-1001',
        orderNumber: '#401',
        tableId: 't-2',
        tableCode: 'T2',
        waiterName: 'سالم الورفلي',
        items: const [
          OrderLineItem(dishId: 'd-1', dishName: 'بريسكت مدخن 12 ساعة (250غ)', unitPriceLyd: 62, quantity: 2),
          OrderLineItem(dishId: 'd-2', dishName: 'ريش ضاني مشوية على الفحم', unitPriceLyd: 75, quantity: 1),
          OrderLineItem(dishId: 'd-8', dishName: 'بطاطس بابريكا مدخنة وسلطات', unitPriceLyd: 16, quantity: 2),
        ],
        status: GrillOrderStatus.grilling,
        kitchenNotes: 'تسوية الريش متوسطة، صوص باربكيو مدخن جانبي',
        createdAt: now.subtract(const Duration(minutes: 16)),
        updatedAt: now.subtract(const Duration(minutes: 10)),
      ),
      GrillOrder(
        id: 'ord-1002',
        orderNumber: '#402',
        tableId: 't-4',
        tableCode: 'T4',
        waiterName: 'سالم الورفلي',
        items: const [
          OrderLineItem(dishId: 'd-3', dishName: 'مشكل مشويات بريسكت للعائلات', unitPriceLyd: 185, quantity: 1),
          OrderLineItem(dishId: 'd-9', dishName: 'موهيتو ليمون نعناع طازج', unitPriceLyd: 12, quantity: 4),
        ],
        status: GrillOrderStatus.pending,
        kitchenNotes: 'بدون بصل مشوي على الطبق المشكل',
        createdAt: now.subtract(const Duration(minutes: 5)),
        updatedAt: now.subtract(const Duration(minutes: 5)),
      ),
      GrillOrder(
        id: 'ord-1000',
        orderNumber: '#400',
        tableId: 't-1',
        tableCode: 'T1',
        waiterName: 'سالم الورفلي',
        items: const [
          OrderLineItem(dishId: 'd-5', dishName: 'كباب لحم بلدي مشوي', unitPriceLyd: 48, quantity: 2),
          OrderLineItem(dishId: 'd-7', dishName: 'برجر بريسكت بالجبن المدخن', unitPriceLyd: 34, quantity: 1),
        ],
        status: GrillOrderStatus.served,
        kitchenNotes: '',
        createdAt: now.subtract(const Duration(minutes: 62)),
        updatedAt: now.subtract(const Duration(minutes: 34)),
      ),
    ];
  }

  static List<RawMaterial> initialMaterials() {
    final now = DateTime.now();
    final hawari = [
      RawMaterial(
        id: 'rm-1',
        name: 'لحم صدر بقر (بريسكت طازج)',
        category: 'لحوم',
        unit: 'كغ',
        currentQty: 8.5,
        minThreshold: 12,
        unitCostLyd: 54,
        defaultSupplier: 'ملحمة البركة للحوم البلدية',
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
      RawMaterial(
        id: 'rm-2',
        name: 'ريش ضاني بلدي طازج',
        category: 'لحوم',
        unit: 'كغ',
        currentQty: 18,
        minThreshold: 10,
        unitCostLyd: 68,
        defaultSupplier: 'ملحمة البركة للحوم البلدية',
        updatedAt: now.subtract(const Duration(hours: 4)),
      ),
      RawMaterial(
        id: 'rm-3',
        name: 'فحم بلدي وحطب بلوط للتدخين',
        category: 'وقود وشواء',
        unit: 'كيس',
        currentQty: 4,
        minThreshold: 8,
        unitCostLyd: 35,
        defaultSupplier: 'مؤسسة الواحة للفحم والحطب',
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      RawMaterial(
        id: 'rm-4',
        name: 'صدور دجاج طازجة (شيش طاووق)',
        category: 'دواجن',
        unit: 'كغ',
        currentQty: 22,
        minThreshold: 10,
        unitCostLyd: 26,
        defaultSupplier: 'شركة النخبة للدواجن',
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      RawMaterial(
        id: 'rm-5',
        name: 'خبز بريوش طازج للبرجر والبريسكت',
        category: 'مخبوزات',
        unit: 'قطعة',
        currentQty: 0,
        minThreshold: 40,
        unitCostLyd: 1.5,
        defaultSupplier: 'مخبز السنابل الذهبية',
        updatedAt: now.subtract(const Duration(minutes: 45)),
      ),
      RawMaterial(
        id: 'rm-6',
        name: 'جبن شيدر مدخن شرائح',
        category: 'أجبان',
        unit: 'عبوة',
        currentQty: 9,
        minThreshold: 6,
        unitCostLyd: 24,
        defaultSupplier: 'شركة المتوسط للأغذية',
        updatedAt: now.subtract(const Duration(hours: 8)),
      ),
      RawMaterial(
        id: 'rm-7',
        name: 'خلطة بهارات وتتبيلة بريسكت',
        category: 'بهارات وصلصات',
        unit: 'كغ',
        currentQty: 2.5,
        minThreshold: 3,
        unitCostLyd: 42,
        defaultSupplier: 'عطارة الشرق للتوابل',
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    return [
      ...hawari,
      ...hawari.map(
        (m) => m.forBranch(Branch.rahba, currentQty: m.minThreshold * 2),
      ),
    ];
  }

  static List<PurchaseOrder> initialPurchaseOrders() {
    final now = DateTime.now();
    return [
      PurchaseOrder(
        id: 'po-1',
        poNumber: 'PO-2026-041',
        materialId: 'rm-1',
        materialName: 'لحم صدر بقر (بريسكت طازج)',
        unit: 'كغ',
        quantity: 25,
        unitCostLyd: 54,
        supplierName: 'ملحمة البركة للحوم البلدية',
        requestedByName: 'طارق العبدلي',
        status: PurchaseOrderStatus.pendingApproval,
        notes: 'تغطية طلبات نهاية الأسبوع — المخزون أقل من الحد الأدنى',
        createdAt: now.subtract(const Duration(hours: 1, minutes: 20)),
      ),
      PurchaseOrder(
        id: 'po-2',
        poNumber: 'PO-2026-040',
        materialId: 'rm-3',
        materialName: 'فحم بلدي وحطب بلوط للتدخين',
        unit: 'كيس',
        quantity: 15,
        unitCostLyd: 35,
        supplierName: 'مؤسسة الواحة للفحم والحطب',
        requestedByName: 'طارق العبدلي',
        approvedByName: 'خالد المنصور',
        status: PurchaseOrderStatus.approved,
        notes: 'توريد صباح الغد قبل الساعة 11:00',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      PurchaseOrder(
        id: 'po-3',
        poNumber: 'PO-2026-039',
        materialId: 'rm-2',
        materialName: 'ريش ضاني بلدي طازج',
        unit: 'كغ',
        quantity: 15,
        unitCostLyd: 68,
        supplierName: 'ملحمة البركة للحوم البلدية',
        requestedByName: 'طارق العبدلي',
        approvedByName: 'خالد المنصور',
        status: PurchaseOrderStatus.received,
        notes: 'تم الفحص والاستلام بدرجة تبريد ممتازة',
        createdAt: now.subtract(const Duration(days: 1)),
        receivedAt: now.subtract(const Duration(hours: 18)),
      ),
    ];
  }

  static List<AttendanceRecord> initialAttendance() {
    final now = DateTime.now();
    return [
      AttendanceRecord(
        id: 'att-1',
        staffId: 'st-manager',
        staffName: 'خالد المنصور',
        roleLabel: StaffRole.manager.labelAr,
        clockIn: now.subtract(const Duration(hours: 3, minutes: 20)),
        shiftLabel: ShiftType.full.labelAr,
      ),
      AttendanceRecord(
        id: 'att-2',
        staffId: 'st-waiter',
        staffName: 'سالم الورفلي',
        roleLabel: StaffRole.waiter.labelAr,
        clockIn: now.subtract(const Duration(hours: 2, minutes: 45)),
        shiftLabel: ShiftType.evening.labelAr,
      ),
      AttendanceRecord(
        id: 'att-3',
        staffId: 'st-kitchen',
        staffName: 'عمر الباشا',
        roleLabel: StaffRole.kitchen.labelAr,
        clockIn: now.subtract(const Duration(hours: 4, minutes: 10)),
        shiftLabel: ShiftType.evening.labelAr,
      ),
      AttendanceRecord(
        id: 'att-4',
        staffId: 'st-procurement',
        staffName: 'طارق العبدلي',
        roleLabel: StaffRole.procurement.labelAr,
        clockIn: now.subtract(const Duration(hours: 5, minutes: 5)),
        shiftLabel: ShiftType.morning.labelAr,
      ),
      AttendanceRecord(
        id: 'att-5',
        staffId: 'st-waiter-2',
        staffName: 'أنس الزنتاني',
        roleLabel: StaffRole.waiter.labelAr,
        clockIn: now.subtract(const Duration(hours: 11)),
        clockOut: now.subtract(const Duration(hours: 3)),
        shiftLabel: ShiftType.morning.labelAr,
      ),
    ];
  }
}
