import 'package:brisket_app/models/branch.dart';
import 'package:brisket_app/models/grill_order.dart';
import 'package:brisket_app/models/purchase_order.dart';
import 'package:brisket_app/models/staff_member.dart';
import 'package:brisket_app/services/firestore_repository.dart';
import 'package:brisket_app/state/brisket_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// Firestore وهمي مع دخول مباشر بالـ uid بدل Firebase Auth.
class _Repo extends FirestoreBrisketRepository {
  _Repo(this.db)
      : super(
          firestore: db,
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

  @override
  Future<void> signOut() async {}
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
    expect(p.hasUnsavedChanges, isFalse);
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
    expect(first.purchaseOrders.single.status, PurchaseOrderStatus.received);
  });

  test('حذف المدير لموظف يصل إلى السحابة', () async {
    final boss = await login('boss');
    boss.setActiveBranch(Branch.rahba);
    await boss.deleteStaffMember('uid-waiter');
    expect((await db.doc('staff/uid-waiter').get()).exists, isFalse);
  });
}
