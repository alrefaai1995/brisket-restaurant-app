import 'dart:convert';

import 'package:brisket_app/main.dart';
import 'package:brisket_app/models/branch.dart';
import 'package:brisket_app/models/grill_order.dart';
import 'package:brisket_app/models/purchase_order.dart';
import 'package:brisket_app/models/staff_member.dart';
import 'package:brisket_app/services/local_repository.dart';
import 'package:brisket_app/services/pdf_report_service.dart';
import 'package:brisket_app/state/brisket_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('حساب صافي الراتب التلقائي بالدينار الليبي (أساسي + إضافي - خصم - سلفة)', () {
    const member = StaffMember(
      id: 'st-test',
      name: 'موظف تجريبي',
      email: 't@brisket.ly',
      phone: '091-000-0000',
      role: StaffRole.kitchen,
      pin: '9999',
      shiftType: ShiftType.evening,
      onShift: true,
      baseSalaryLyd: 2000,
      overtimeHourlyRateLyd: 20,
      overtimeHours: 5, // +100
      deductionsLyd: 50,
      advancesLyd: 150,
    );

    expect(member.overtimePayLyd, 100);
    expect(member.netSalaryLyd, 1900);
  });

  test('دورة المشتريات الكاملة: إنشاء -> موافقة المدير -> استلام وإضافة تلقائية للمخزون',
      () async {
    final provider = BrisketProvider(repository: LocalBrisketRepository());
    await provider.initialize();

    final loginErr = await provider.loginWithPin('4444');
    expect(loginErr, isNull);
    expect(provider.currentStaff?.role, StaffRole.procurement);

    final initialBrisketMat =
        provider.materials.firstWhere((m) => m.id == 'rm-1');
    final qtyBefore = initialBrisketMat.currentQty;

    final createErr = await provider.createPurchaseOrder(
      materialId: 'rm-1',
      quantity: 10,
      unitCostLyd: 55,
      supplierName: 'ملحمة البركة',
      notes: 'توريد اختبار',
    );
    expect(createErr, isNull);

    final createdPo = provider.purchaseOrders.first;
    expect(createdPo.status, PurchaseOrderStatus.pendingApproval);

    final nonManagerApprove = await provider.approvePurchaseOrder(createdPo.id);
    expect(nonManagerApprove, isNotNull);

    await provider.loginWithPin('1111');
    expect(provider.isManager, isTrue);
    final approveErr = await provider.approvePurchaseOrder(createdPo.id);
    expect(approveErr, isNull);

    final receiveErr =
        await provider.receivePurchaseOrderIntoStock(createdPo.id);
    expect(receiveErr, isNull);

    final updatedPo =
        provider.purchaseOrders.firstWhere((p) => p.id == createdPo.id);
    final updatedMat = provider.materials.firstWhere((m) => m.id == 'rm-1');
    expect(updatedPo.status, PurchaseOrderStatus.received);
    expect(updatedMat.currentQty, qtyBefore + 10);
  });

  test('إدارة قائمة المشويات CRUD وتوليد الفواتير وتقارير PDF العربية',
      () async {
    final provider = BrisketProvider(repository: LocalBrisketRepository());
    await provider.initialize();
    await provider.loginWithPin('1111');

    final countBefore = provider.menuDishes.length;
    final addErr = await provider.saveMenuDish(
      name: 'ستيك ريب آي على الفحم',
      category: 'مشويات فحم',
      priceLyd: 88,
      prepMinutes: 14,
    );
    expect(addErr, isNull);
    expect(provider.menuDishes.length, countBefore + 1);

    final added = provider.menuDishes.first;
    await provider.toggleDishAvailability(added.id);
    expect(provider.menuDishes.first.available, isFalse);

    final receiptBytes = await PdfReportService.buildThermalReceiptPdf(
      provider.orders.first,
      is80mm: true,
    );
    final payrollBytes =
        await PdfReportService.buildPayrollReportPdf(
      provider.staff,
      branchLabel: provider.activeBranch.labelAr,
    );
    final purchasingBytes = await PdfReportService.buildPurchasingReportPdf(
      purchaseOrders: provider.purchaseOrders,
      lowStockMaterials: provider.lowStockMaterials,
      branchLabel: provider.activeBranch.labelAr,
    );

    // التحقق من صحة ترويسة ملفات PDF (%PDF)
    expect(String.fromCharCodes(receiptBytes.take(4)), '%PDF');
    expect(String.fromCharCodes(payrollBytes.take(4)), '%PDF');
    expect(String.fromCharCodes(purchasingBytes.take(4)), '%PDF');

    await provider.deleteMenuDish(added.id);
    expect(provider.menuDishes.length, countBefore);
  });

  test('مبيعات اليوم لا تشمل طلبات الأيام السابقة ولا الملغاة', () async {
    final provider = BrisketProvider(repository: LocalBrisketRepository());
    await provider.initialize();
    final now = DateTime.now();
    GrillOrder order(DateTime at, double price, GrillOrderStatus status) =>
        GrillOrder(
          id: '$at$price',
          orderNumber: '#1',
          tableId: 't-1',
          tableCode: 'T1',
          waiterName: '',
          items: [
            OrderLineItem(
              dishId: 'd',
              dishName: 'd',
              unitPriceLyd: price,
              quantity: 1,
            ),
          ],
          status: status,
          kitchenNotes: '',
          createdAt: at,
          updatedAt: at,
        );
    final dayStart = BrisketProvider.businessDayStart(now);
    provider.allOrders = [
      order(now, 10, GrillOrderStatus.pending),
      order(dayStart, 5, GrillOrderStatus.served),
      order(now, 100, GrillOrderStatus.cancelled),
      order(
        dayStart.subtract(const Duration(minutes: 1)),
        1000,
        GrillOrderStatus.served,
      ),
    ];
    expect(provider.todaySalesLyd, 15);
  });

  test('يوم العمل يبدأ الساعة 5 صباحاً', () {
    DateTime start(int day, int hour, [int minute = 0]) =>
        BrisketProvider.businessDayStart(DateTime(2026, 1, day, hour, minute));
    expect(start(10, 23), DateTime(2026, 1, 10, 5));
    expect(start(11, 2), DateTime(2026, 1, 10, 5));
    expect(start(11, 4, 59), DateTime(2026, 1, 10, 5));
    expect(start(11, 5), DateTime(2026, 1, 11, 5));
    expect(start(1, 1), DateTime(2025, 12, 31, 5));
  });

  test('كل موظف يرى طاولات ومخزون وطلبات فرعه فقط', () async {
    final provider = BrisketProvider(repository: LocalBrisketRepository());
    await provider.initialize();

    await provider.loginWithPin('6666');
    expect(provider.activeBranch, Branch.rahba);
    provider.setActiveBranch(Branch.hawari); // ليس مديراً: لا أثر
    expect(provider.activeBranch, Branch.rahba);
    expect(provider.orders, isEmpty);

    final dish = provider.menuDishes.first;
    await provider.createGrillOrder(
      tableId: provider.tables.first.id,
      items: [
        OrderLineItem(
          dishId: dish.id,
          dishName: dish.name,
          unitPriceLyd: dish.priceLyd,
          quantity: 1,
        ),
      ],
      kitchenNotes: '',
      guestCount: 2,
    );
    expect(provider.orders.single.branch, Branch.rahba);
    expect(provider.occupiedTablesCount, 1);

    await provider.loginWithPin('3333');
    expect(provider.activeBranch, Branch.hawari);
    expect(provider.orders.every((o) => o.branch == Branch.hawari), isTrue);
    expect(provider.occupiedTablesCount, 2);
  });

  test('المدير يبدّل الفرع، واستلام المشتريات يزيد مخزون الفرع نفسه فقط',
      () async {
    final provider = BrisketProvider(repository: LocalBrisketRepository());
    await provider.initialize();
    await provider.loginWithPin('1111');
    double qty(String id) =>
        provider.allMaterials.firstWhere((m) => m.id == id).currentQty;

    provider.setActiveBranch(Branch.rahba);
    final hawariBefore = qty('rm-1');
    final rahbaBefore = qty('rm-1-rahba');
    await provider.createPurchaseOrder(
      materialId: 'rm-1-rahba',
      quantity: 10,
      unitCostLyd: 55,
      supplierName: 'ملحمة البركة',
      notes: '',
    );
    expect(provider.purchaseOrders.single.branch, Branch.rahba);
    await provider
        .receivePurchaseOrderIntoStock(provider.purchaseOrders.single.id);
    expect(qty('rm-1-rahba'), rahbaBefore + 10);
    expect(qty('rm-1'), hawariBefore);
  });

  test('سعر الطبق وتوفّره مستقلان في كل فرع', () async {
    final provider = BrisketProvider(repository: LocalBrisketRepository());
    await provider.initialize();
    await provider.loginWithPin('1111');
    provider.setActiveBranch(Branch.rahba);
    final dish = provider.menuDishes.firstWhere((d) => d.id == 'd-1-rahba');
    await provider.saveMenuDish(
      existingId: dish.id,
      name: dish.name,
      category: dish.category,
      priceLyd: 70,
      prepMinutes: dish.prepMinutes,
    );
    await provider.toggleDishAvailability(dish.id);
    await provider.saveMenuDish(
      name: 'طبق خاص بالرحبة',
      category: 'مشويات فحم',
      priceLyd: 50,
      prepMinutes: 10,
    );

    final reopened = BrisketProvider(repository: LocalBrisketRepository());
    await reopened.initialize();
    await reopened.loginWithPin('1111');
    final hawari = reopened.menuDishes.firstWhere((d) => d.id == 'd-1');
    expect(hawari.priceLyd, 62);
    expect(hawari.available, isTrue);
    expect(reopened.menuDishes.length, 9);
    reopened.setActiveBranch(Branch.rahba);
    final rahba = reopened.menuDishes.firstWhere((d) => d.id == 'd-1-rahba');
    expect(rahba.priceLyd, 70);
    expect(rahba.available, isFalse);
    expect(reopened.menuDishes.length, 10);
  });

  test('نقل موظف بين الفروع يُحفظ بعد إعادة التشغيل', () async {
    final provider = BrisketProvider(repository: LocalBrisketRepository());
    await provider.initialize();
    await provider.loginWithPin('1111');
    final s = provider.staff.firstWhere((s) => s.pin == '5555');
    await provider.updateStaffPayroll(
      staffId: s.id,
      baseSalaryLyd: s.baseSalaryLyd,
      overtimeHourlyRateLyd: s.overtimeHourlyRateLyd,
      overtimeHours: s.overtimeHours,
      deductionsLyd: s.deductionsLyd,
      advancesLyd: s.advancesLyd,
      shiftType: s.shiftType,
      branch: Branch.rahba,
    );
    expect(provider.staff.any((x) => x.id == s.id), isFalse);

    final reopened = BrisketProvider(repository: LocalBrisketRepository());
    await reopened.initialize();
    await reopened.loginWithPin('5555');
    expect(reopened.activeBranch, Branch.rahba);
  });

  test('البيانات القديمة بلا فروع تُنسب للهواري وتُجهّز الرحبة برصيد صفر',
      () async {
    final first = BrisketProvider(repository: LocalBrisketRepository());
    await first.initialize();
    final prefs = await SharedPreferences.getInstance();
    const key = 'brisket_mobile_state_v1';
    final old = jsonDecode(prefs.getString(key)!) as Map<String, dynamic>;
    for (final list in old.values.whereType<List<dynamic>>()) {
      list.removeWhere((e) => (e as Map)['branch'] == 'rahba');
      for (final e in list) {
        (e as Map).remove('branch');
      }
    }
    await prefs.setString(key, jsonEncode(old));

    final provider = BrisketProvider(repository: LocalBrisketRepository());
    await provider.initialize();
    await provider.loginWithPin('1111');
    expect(provider.tables.length, 8);
    expect(provider.orders.length, 3);
    expect(provider.staff.length, 5);
    provider.setActiveBranch(Branch.rahba);
    expect(provider.tables.length, 8);
    expect(provider.occupiedTablesCount, 0);
    expect(provider.menuDishes.length, 9);
    expect(provider.materials.length, 7);
    expect(provider.materials.every((m) => m.currentQty == 0), isTrue);
  });

  testWidgets('تشغيل واجهة Brisket بالعربية والدخول كمدير وفتح شاشة القائمة',
      (WidgetTester tester) async {
    await tester.pumpWidget(BrisketApp(repository: LocalBrisketRepository()));
    await tester.pumpAndSettle();

    expect(find.text('BRISKET'), findsOneWidget);
    expect(find.text('خالد المنصور'), findsOneWidget);

    final managerCard = find.text('خالد المنصور');
    await tester.ensureVisible(managerCard);
    await tester.pumpAndSettle();
    await tester.tap(managerCard);
    await tester.pumpAndSettle();

    expect(find.text('مبيعات اليوم'), findsOneWidget);
    expect(find.text('المشتريات'), findsOneWidget);
    expect(find.text('الرواتب'), findsOneWidget);
    expect(find.text('تقرير الرواتب PDF'), findsOneWidget);

    // تبديل الفرع من شريط المدير يعرض بيانات الفرع الآخر
    expect(find.text('2 / 8'), findsOneWidget);
    await tester.tap(find.text('فرع الرحبة'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 8'), findsOneWidget);
    expect(find.text('2 / 8'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
