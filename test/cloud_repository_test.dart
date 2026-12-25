import 'package:brisket_app/models/branch.dart';
import 'package:brisket_app/models/grill_order.dart';
import 'package:brisket_app/models/purchase_order.dart';
import 'package:brisket_app/models/staff_member.dart';
import 'package:brisket_app/services/brisket_repository.dart';
import 'package:brisket_app/services/firestore_repository.dart';
import 'package:brisket_app/state/brisket_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoAuth extends Fake implements FirebaseAuth {
  @override
  Future<void> signOut() async {}
}

/// Firestore وهمي مع دخول مباشر بالـ uid بدل Firebase Auth.
class _Repo extends FirestoreBrisketRepository {
  _Repo(this.db)
      : super(
          firestore: db,
          auth: _NoAuth(),
          createAccount: (email, _) async => 'uid-${email.split('@').first}',
        );

  final FirebaseFirestore db;

  @override
  Future<StaffMember?> signInWithEmailPassword({
    required String email,
    required String password,
    required List<StaffMember> knownStaff,
  }) async {
    final doc = await db.doc('staff/$email').get();
    return doc.exists
        ? StaffMember.fromMap({...doc.data()!, 'id': doc.id})
        : null;
  }

  /// يحاكي رفض الخادم للحفظ.
  bool rejectSaves = false;

  @override
  Future<void> saveSnapshot(BrisketSnapshot snapshot) =>
      rejectSaves ? Future.error('denied') : super.saveSnapshot(snapshot);
}

/// يمهل المزامنة لتوصل التغييرات إلى الأجهزة الأخرى.
Future<void> _sync() => Future<void>.delayed(const Duration(milliseconds: 30));

Future<String?> _order(BrisketProvider p, String tableId) {
  final dish = p.menuDishes.first;
  return p.createGrillOrder(
    tableId: tableId,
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
}

const _collections = [
  'staff',
  'tables',
  'menu_dishes',
  'orders',
  'raw_materials',
  'purchase_orders',
  'attendance',
  'meta',
];

Future<Map<String, Map<String, dynamic>>> _dump(FirebaseFirestore db) async => {
      for (final c in _collections)
        for (final d in (await db.collection(c).get()).docs)
          d.reference.path: d.data(),
    };

/// الحقول التي تغيّرت فعلاً في السحابة، لكل وثيقة.
Future<Map<String, Set<String>>> _changesDuring(
  FirebaseFirestore db,
  Future<void> Function() action,
) async {
  final before = await _dump(db);
  await action();
  await _sync();
  final after = await _dump(db);
  expect(after.keys, containsAll(before.keys));
  return {
    for (final e in after.entries)
      if (before[e.key] == null)
        e.key.split('/').first: {'<جديد>'}
      else if ('${before[e.key]}' != '${e.value}')
        e.key: {
          for (final k in e.value.keys)
            if ('${before[e.key]![k]}' != '${e.value[k]}') k,
        },
  };
}

void main() {
  late FakeFirebaseFirestore db;

  Future<BrisketProvider> login(String uid) async {
    final p = BrisketProvider(repository: _Repo(db));
    await p.initialize();
    expect(await p.loginWithEmailPassword(uid, 'secret'), isNull);
    expect(p.cloudNotice, CloudNotice.none);
    return p;
  }

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.doc('staff/boss').set({
      'name': 'المدير',
      'email': 'boss@brisket.ly',
      'role': 'manager',
      'branch': 'hawari',
    });
    final boss = await login('boss');
    for (final (name, role, branch) in [
      ('waiter', StaffRole.waiter, Branch.rahba),
      ('chef', StaffRole.kitchen, Branch.rahba),
      ('buyer', StaffRole.procurement, Branch.rahba),
    ]) {
      final err = await boss.addStaffMember(
        name: name,
        email: '$name@brisket.ly',
        phone: '',
        role: role,
        pin: '90${role.index}0',
        shiftType: ShiftType.evening,
        baseSalaryLyd: 1500,
        password: 'secret1',
        branch: branch,
      );
      expect(err, isNull);
    }
  });

  test('أول دخول للمدير يجهّز الفرعين بلا موظفين أو طلبات تجريبية', () async {
    final all = await _dump(db);
    int count(String c) => all.keys.where((k) => k.startsWith('$c/')).length;
    expect(count('tables'), 16);
    expect(count('menu_dishes'), 18);
    expect(count('raw_materials'), 14);
    expect(count('orders'), 0);
    expect(count('staff'), 4);
    expect(all['staff/uid-waiter']!['branch'], 'rahba');
  });

  test('الموظف لا يحمّل إلا بيانات فرعه وملفه', () async {
    final p = await login('uid-waiter');
    expect(p.allStaff.single.id, 'uid-waiter');
    expect(p.allTables.length, 8);
    expect(p.allTables.every((t) => t.branch == Branch.rahba), isTrue);
    expect(p.allMenuDishes.every((d) => d.branch == Branch.rahba), isTrue);
    expect(p.allMaterials.every((m) => m.branch == Branch.rahba), isTrue);
  });

  test('كل دور يكتب الحقول المسموحة له فقط', () async {
    final waiter = await login('uid-waiter');
    final table = waiter.tables.first;
    final dish = waiter.menuDishes.first;
    var changes = await _changesDuring(
      db,
      () => waiter.createGrillOrder(
        tableId: table.id,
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
      ),
    );
    expect(changes, {
      'orders': {'<جديد>'},
      'tables/${table.id}': {
        'status',
        'guestCount',
        'activeOrderId',
        'occupiedSince',
      },
      'meta/counters': {'orderCounter'},
    });

    changes = await _changesDuring(
      db,
      () => waiter.toggleClockShift('uid-waiter'),
    );
    expect(changes, {
      'attendance': {'<جديد>'},
      'staff/uid-waiter': {'onShift', 'shiftStartedAt'},
    });

    final chef = await login('uid-chef');
    final order = chef.orders.single;
    changes = await _changesDuring(
      db,
      () => chef.updateOrderStatus(order.id, GrillOrderStatus.grilling),
    );
    expect(changes, {
      'orders/${order.id}': {'status', 'updatedAt'},
    });
    changes = await _changesDuring(
      db,
      () => chef.toggleDishAvailability(dish.id),
    );
    expect(changes, {
      'menu_dishes/${dish.id}': {'available'},
    });
    changes = await _changesDuring(
      db,
      () => chef.updateOrderStatus(order.id, GrillOrderStatus.cancelled),
    );
    expect(changes['tables/${table.id}'], {
      'status',
      'guestCount',
      'activeOrderId',
      'occupiedSince',
    });
  });

  test('الضغط السريع وتعديل جهازين للرصيد نفسه لا يضيّعان أي كمية', () async {
    final chef = await login('uid-chef');
    final buyer = await login('uid-buyer');
    final id = chef.materials.first.id;
    await Future.wait([
      chef.adjustMaterialStock(id, 1),
      chef.adjustMaterialStock(id, 1),
      chef.adjustMaterialStock(id, 1),
      buyer.adjustMaterialStock(id, 5),
    ]);
    final doc = await db.doc('raw_materials/$id').get();
    expect(doc.data()!['currentQty'], 8);
  });

  test('استلام المشتريات يضيف الكمية مرة واحدة ولا يتكرر', () async {
    final buyer = await login('uid-buyer');
    final id = buyer.materials.first.id;
    await buyer.createPurchaseOrder(
      materialId: id,
      quantity: 10,
      unitCostLyd: 50,
      supplierName: 'مورد',
      notes: '',
    );
    final boss = await login('boss');
    boss.setActiveBranch(Branch.rahba);
    final poId = boss.pendingApprovalPOs.single.id;
    await boss.approvePurchaseOrder(poId);

    final first = await login('uid-buyer');
    final second = await login('uid-buyer');
    expect(await first.receivePurchaseOrderIntoStock(poId), isNull);
    expect(await second.receivePurchaseOrderIntoStock(poId), isNotNull);
    final doc = await db.doc('raw_materials/$id').get();
    expect(doc.data()!['currentQty'], 10);
    await _sync();
    expect(first.purchaseOrders.single.status, PurchaseOrderStatus.received);
  });

  test('طلب الصالة يظهر في المطبخ فوراً، وحالته تعود للصالة', () async {
    final waiter = await login('uid-waiter');
    final chef = await login('uid-chef');
    expect(await _order(waiter, waiter.tables.first.id), isNull);
    await _sync();
    expect(chef.activeKitchenOrders.length, 1);
    expect(chef.occupiedTablesCount, 1);

    await chef.updateOrderStatus(
      chef.orders.single.id,
      GrillOrderStatus.ready,
    );
    await _sync();
    expect(waiter.orders.single.status, GrillOrderStatus.ready);
  });

  test('تحديث وارد لا يُكتب فوقه عند حفظ شيء آخر', () async {
    final waiter = await login('uid-waiter');
    final chef = await login('uid-chef');
    await _order(waiter, waiter.tables.first.id);
    await _sync();
    final id = chef.orders.single.id;
    // الحفظان في اللحظة نفسها، قبل أن يعلم أي جهاز بتعديل الآخر
    await Future.wait([
      chef.updateOrderStatus(id, GrillOrderStatus.grilling),
      waiter.reserveTable(
        tableId: waiter.tables.last.id,
        guestName: 'ضيف',
        phone: '',
        time: '20:00',
        guests: 2,
      ),
    ]);
    await _sync();
    for (final p in [waiter, chef]) {
      expect(p.orders.single.status, GrillOrderStatus.grilling);
      expect(p.tables.last.reservationName, 'ضيف');
    }
  });

  test('أرقام الطلبات لا تتكرر، والضغط المزدوج لا يرسل طلبين', () async {
    final a = await login('uid-waiter');
    final b = await login('uid-waiter');
    await _order(a, a.tables[0].id);
    await _order(b, b.tables[1].id);
    await _order(a, a.tables[2].id);
    final results = await Future.wait([
      _order(b, b.tables[3].id),
      _order(b, b.tables[3].id),
    ]);
    expect(results.where((e) => e == null).length, 1);
    await _sync();
    final numbers = a.orders.map((o) => o.orderNumber).toList();
    expect(numbers.length, 4);
    expect(numbers.toSet().length, 4);
  });

  test('الحفظ المرفوض يعيد عرض البيانات الفعلية وينبّه الموظف', () async {
    final repo = _Repo(db);
    final chef = BrisketProvider(repository: repo);
    await chef.initialize();
    await chef.loginWithEmailPassword('uid-chef', 'secret');
    final dish = chef.menuDishes.first;
    repo.rejectSaves = true;
    await chef.toggleDishAvailability(dish.id);
    expect(chef.cloudNotice, CloudNotice.rejected);
    expect(
      chef.menuDishes.firstWhere((d) => d.id == dish.id).available,
      isTrue,
    );
  });

  test('نقل موظف أو حذفه يسري وهو داخل التطبيق', () async {
    final boss = await login('boss');
    final waiter = await login('uid-waiter');
    final s = boss.allStaff.firstWhere((s) => s.id == 'uid-waiter');
    await boss.updateStaffPayroll(
      staffId: s.id,
      baseSalaryLyd: s.baseSalaryLyd,
      overtimeHourlyRateLyd: s.overtimeHourlyRateLyd,
      overtimeHours: 0,
      deductionsLyd: 0,
      advancesLyd: 0,
      shiftType: s.shiftType,
      branch: Branch.hawari,
    );
    await _sync();
    expect(waiter.activeBranch, Branch.hawari);
    expect(waiter.tables.length, 8);
    expect(waiter.allTables.every((t) => t.branch == Branch.hawari), isTrue);

    await boss.deleteStaffMember(s.id);
    await _sync();
    expect(waiter.currentStaff, isNull);
    expect(waiter.allTables, isEmpty);
  });

  test('حذف المدير لموظف يصل إلى السحابة', () async {
    final boss = await login('boss');
    boss.setActiveBranch(Branch.rahba);
    await boss.deleteStaffMember('uid-waiter');
    expect((await db.doc('staff/uid-waiter').get()).exists, isFalse);
  });
}
