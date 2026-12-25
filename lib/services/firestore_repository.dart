import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/attendance_record.dart';
import '../models/grill_order.dart';
import '../models/purchase_order.dart';
import '../models/raw_material.dart';
import '../models/restaurant_table.dart';
import '../models/staff_member.dart';
import 'brisket_repository.dart';

typedef _Json = Map<String, dynamic>;

/// تنفيذ Firebase Auth + Cloud Firestore الفعلي لمشروع Brisket.
///
/// يحتفظ بآخر نسخة معروفة من السحابة ولا يكتب إلا ما تغيّر عنها، لأن قواعد
/// الحماية ترفض الدفعة كاملة إن تضمّنت سجلاً لا يحق للموظف تعديله.
class FirestoreBrisketRepository implements BrisketRepository {
  FirestoreBrisketRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    Future<String> Function(String email, String password)? createAccount,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _injectedAuth = auth,
        _createAccount = createAccount ?? _createAccountInSecondaryApp;

  static const _maxBatchWrites = 450;

  final FirebaseFirestore _db;
  final FirebaseAuth? _injectedAuth;
  final Future<String> Function(String email, String password) _createAccount;

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  /// مسار الوثيقة ← محتواها كما نعرفه في السحابة.
  Map<String, _Json> _synced = {};

  /// الكتابات تُنفّذ واحدة تلو الأخرى، وإلا حُسب فرق الرصيد نفسه مرتين.
  Future<void> _lastWrite = Future.value();

  Future<void> _enqueue(Future<void> Function() write) {
    final result = _lastWrite.then((_) => write());
    _lastWrite = result.catchError((_) {});
    return result;
  }

  @override
  bool get isCloudMode => true;

  @override
  Future<BrisketSnapshot> loadAll({StaffMember? viewer}) async {
    if (viewer == null) {
      throw StateError('تحميل بيانات السحابة يتطلب تسجيل الدخول أولاً');
    }
    final isManager = viewer.role == StaffRole.manager;
    final synced = <String, _Json>{};

    Future<List<_Json>> read(Query<_Json> query) async {
      final snap = await query.get();
      return snap.docs.map((d) {
        synced[d.reference.path] = d.data();
        return {...d.data(), 'id': d.id};
      }).toList();
    }

    // المدير يقرأ كل الفروع، وغيره يقيّد الاستعلام بفرعه كما تشترط القواعد
    Future<List<_Json>> readBranch(String name) {
      final col = _db.collection(name);
      return read(
        isManager ? col : col.where('branch', isEqualTo: viewer.branch.name),
      );
    }

    final attendanceCol = _db.collection('attendance');
    final results = await Future.wait([
      readBranch('tables'),
      readBranch('menu_dishes'),
      readBranch('orders'),
      readBranch('raw_materials'),
      viewer.role == StaffRole.waiter
          ? Future.value(<_Json>[])
          : readBranch('purchase_orders'),
      read(
        isManager
            ? attendanceCol.orderBy('clockIn', descending: true).limit(60)
            : attendanceCol.where('staffId', isEqualTo: viewer.id),
      ),
      if (isManager) read(_db.collection('staff')),
    ]);

    final List<StaffMember> staff;
    if (isManager) {
      staff = results[6].map(StaffMember.fromMap).toList();
    } else {
      final doc = await _db.collection('staff').doc(viewer.id).get();
      synced[doc.reference.path] = doc.data()!;
      staff = [
        StaffMember.fromMap({...doc.data()!, 'id': doc.id}),
      ];
    }

    final counters = await _db.collection('meta').doc('counters').get();
    final meta = counters.data();
    if (meta != null) synced[counters.reference.path] = meta;

    _synced = synced;
    return BrisketSnapshot(
      staff: staff,
      tables: results[0].map(RestaurantTable.fromMap).toList()
        ..sort((a, b) => a.code.compareTo(b.code)),
      menuDishes: results[1].map(GrillDish.fromMap).toList(),
      orders: results[2].map(GrillOrder.fromMap).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      materials: results[3].map(RawMaterial.fromMap).toList(),
      purchaseOrders: results[4].map(PurchaseOrder.fromMap).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      attendance: results[5].map(AttendanceRecord.fromMap).toList()
        ..sort((a, b) => b.clockIn.compareTo(a.clockIn)),
      orderCounter: (meta?['orderCounter'] as num?)?.toInt() ?? 1,
      poCounter: (meta?['poCounter'] as num?)?.toInt() ?? 1,
    );
  }

  @override
  Future<void> saveSnapshot(BrisketSnapshot snapshot) =>
      _enqueue(() => _writeChanges(snapshot));

  Future<void> _writeChanges(BrisketSnapshot snapshot) async {
    final target = <String, _Json>{
      for (final s in snapshot.staff) 'staff/${s.id}': s.toMap(),
      for (final t in snapshot.tables) 'tables/${t.id}': t.toMap(),
      for (final d in snapshot.menuDishes) 'menu_dishes/${d.id}': d.toMap(),
      for (final o in snapshot.orders) 'orders/${o.id}': o.toMap(),
      for (final m in snapshot.materials) 'raw_materials/${m.id}': m.toMap(),
      for (final po in snapshot.purchaseOrders)
        'purchase_orders/${po.id}': po.toMap(),
      for (final a in snapshot.attendance) 'attendance/${a.id}': a.toMap(),
      'meta/counters': {
        'orderCounter': snapshot.orderCounter,
        'poCounter': snapshot.poCounter,
      },
    };

    final writes = <void Function(WriteBatch)>[];
    target.forEach((path, next) {
      final ref = _db.doc(path);
      final before = _synced[path];
      if (before == null) {
        writes.add((batch) => batch.set(ref, next));
        return;
      }
      final changes = <String, dynamic>{
        for (final e in next.entries)
          if (!before.containsKey(e.key) || !_sameValue(before[e.key], e.value))
            e.key: _incrementIfCounter(e.key, before[e.key], e.value),
      };
      if (changes.isNotEmpty) {
        writes.add((batch) => batch.update(ref, changes));
      }
    });
    for (final path in _synced.keys) {
      if (!target.containsKey(path)) {
        writes.add((batch) => batch.delete(_db.doc(path)));
      }
    }

    for (var i = 0; i < writes.length; i += _maxBatchWrites) {
      final batch = _db.batch();
      for (final write in writes.skip(i).take(_maxBatchWrites)) {
        write(batch);
      }
      await batch.commit();
    }
    _synced = target;
  }

  /// الأرصدة والعدّادات تُرسل كفرق حتى لا يمحو جهاز ما سجّله جهاز آخر.
  static Object? _incrementIfCounter(String key, Object? before, Object? next) {
    const counters = {'currentQty', 'orderCounter', 'poCounter'};
    if (counters.contains(key) && before is num && next is num) {
      return FieldValue.increment(next - before);
    }
    return next;
  }

  static bool _sameValue(Object? a, Object? b) {
    if (a is List && b is List) {
      return a.length == b.length &&
          Iterable<int>.generate(a.length).every((i) => _sameValue(a[i], b[i]));
    }
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every((k) => b.containsKey(k) && _sameValue(a[k], b[k]));
    }
    return a == b;
  }

  /// البيانات التجريبية للوضع المحلي فقط، حتى لا تمحو بيانات المطعم الفعلية.
  @override
  Future<void> resetToSeedData() =>
      throw UnsupportedError('لا يمكن استعادة البيانات التجريبية في السحابة');

  @override
  Future<StaffMember?> signInWithEmailPassword({
    required String email,
    required String password,
    required List<StaffMember> knownStaff,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = cred.user?.uid;
    if (uid == null) return null;
    final doc = await _db.collection('staff').doc(uid).get();
    final data = doc.data();
    if (data == null) {
      await _auth.signOut();
      return null;
    }
    return StaffMember.fromMap({...data, 'id': uid});
  }

  @override
  Future<StaffMember> registerStaffAuthAccount({
    required StaffMember member,
    required String password,
  }) async {
    final uid = await _createAccount(member.email.trim(), password);
    return member.copyWith(id: uid);
  }

  /// إنشاء الحساب في التطبيق الأساسي يبدّل جلسة المدير بجلسة الموظف الجديد،
  /// لذلك يُنشأ عبر نسخة Firebase ثانوية مؤقتة.
  static Future<String> _createAccountInSecondaryApp(
    String email,
    String password,
  ) async {
    final app = await Firebase.initializeApp(
      name: 'staff-registration-${DateTime.now().microsecondsSinceEpoch}',
      options: Firebase.app().options,
    );
    try {
      final cred = await FirebaseAuth.instanceFor(app: app)
          .createUserWithEmailAndPassword(email: email, password: password);
      return cred.user!.uid;
    } finally {
      await app.delete();
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _synced = {};
  }

  @override
  Future<void> receivePurchaseOrderAtomically({
    required PurchaseOrder updatedPo,
    required RawMaterial updatedMaterial,
  }) =>
      _enqueue(() => _receive(updatedPo, updatedMaterial));

  Future<void> _receive(PurchaseOrder po, RawMaterial material) async {
    final poRef = _db.collection('purchase_orders').doc(po.id);
    final matRef = _db.collection('raw_materials').doc(material.id);
    final poChanges = {
      'status': po.status.name,
      'receivedAt': po.receivedAt?.millisecondsSinceEpoch,
    };
    final matChanges = {
      'unitCostLyd': material.unitCostLyd,
      'updatedAt': material.updatedAt.millisecondsSinceEpoch,
    };

    await _db.runTransaction((tx) async {
      final current = await tx.get(poRef);
      if (current.data()?['status'] != PurchaseOrderStatus.approved.name) {
        throw StateError('الطلب غير معتمد أو سبق استلامه');
      }
      tx.update(matRef, {
        ...matChanges,
        'currentQty': FieldValue.increment(po.quantity),
      });
      tx.update(poRef, poChanges);
    });

    // كُتبت بالفعل، فلا يعيد saveSnapshot إضافة الكمية
    final qtyBefore = _synced[matRef.path]?['currentQty'] as num? ?? 0;
    _synced[poRef.path] = {...?_synced[poRef.path], ...poChanges};
    _synced[matRef.path] = {
      ...?_synced[matRef.path],
      ...matChanges,
      'currentQty': qtyBefore + po.quantity,
    };
  }
}
