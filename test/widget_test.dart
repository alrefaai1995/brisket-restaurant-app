import 'package:brisket_app/main.dart';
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
        await PdfReportService.buildPayrollReportPdf(provider.staff);
    final purchasingBytes = await PdfReportService.buildPurchasingReportPdf(
      purchaseOrders: provider.purchaseOrders,
      lowStockMaterials: provider.lowStockMaterials,
    );

    // التحقق من صحة ترويسة ملفات PDF (%PDF)
    expect(String.fromCharCodes(receiptBytes.take(4)), '%PDF');
    expect(String.fromCharCodes(payrollBytes.take(4)), '%PDF');
    expect(String.fromCharCodes(purchasingBytes.take(4)), '%PDF');

    await provider.deleteMenuDish(added.id);
    expect(provider.menuDishes.length, countBefore);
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
  });
}
