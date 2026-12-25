import 'dart:async';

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
/// يتابع البيانات لحظياً، ويحتفظ بما يعرضه التطبيق حالياً فلا يكتب إلا ما تغيّر
/// عنه: قواعد الحماية ترفض الدفعة كاملة إن تضمّنت سجلاً لا يحق للموظف تعديله.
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

  /// اسم المجموعة ← المعرّف ← المحتوى كما هو معروض في التطبيق الآن.
  /// يتغيّر مع قوائم BrisketProvider في اللحظة نفسها، وإلا عُدّ تحديث جهاز آخر
  /// تعديلاً محلياً وكُتب فوقه.
  final Map<String, Map<String, _Json>> _shown = {};

  List<StreamSubscription<void>> _subscriptions = [];

  @override
  bool get isCloudMode => true;

  @override
  Future<BrisketSnapshot> loadAll() =>
      throw UnsupportedError('السحابة تُقرأ عبر startSync');

  @override
  Future<void> startSync({
    required StaffMember viewer,
    required void Function(CloudUpdate update) onUpdate,
    required void Function(Object error) onError,
  }) async {
    await _stopSync();
    final isManager = viewer.role == StaffRole.manager;
    final firstLoads = <Future<void>>[];

    void listen<T>(
      String name,
      Stream<List<_Json>> source,
      T Function(_Json) parse,
      _Json Function(T) toMap,
      CloudUpdate Function(List<T>) update, {
      int Function(T, T)? sort,
    }) {
      final ready = Completer<void>();
      firstLoads.add(ready.future);
      _subscriptions.add(
        source.listen(
          (docs) {
            final items = docs.map(parse).toList();
            if (sort != null) items.sort(sort);
            _shown[name] = {
              for (final m in items.map(toMap)) m['id'] as String: m,
            };
            onUpdate(update(items));
            if (!ready.isCompleted) ready.complete();
          },
          onError: (Object e) {
            if (ready.isCompleted) {
              onError(e);
            } else {
              ready.completeError(e);
            }
          },
        ),
      );
    }

    Stream<List<_Json>> watch(Query<_Json> query) => query.snapshots().map(
          (snap) => [
            for (final d in snap.docs) {...d.data(), 'id': d.id},
          ],
        );

    // المدير يقرأ كل الفروع، وغيره يقيّد الاستعلام بفرعه كما تشترط القواعد
    Stream<List<_Json>> watchBranch(String name) {
      final col = _db.collection(name);
      return watch(
        isManager ? col : col.where('branch', isEqualTo: viewer.branch.name),
      );
    }

    final attendance = _db.collection('attendance');
    listen(
      'staff',
      isManager
          ? watch(_db.collection('staff'))
          : _db.collection('staff').doc(viewer.id).snapshots().map(
                (d) => [
                  if (d.exists) {...d.data()!, 'id': d.id},
                ],
              ),
      StaffMember.fromMap,
      (s) => s.toMap(),
      (list) => CloudUpdate(staff: list),
    );
    listen(
      'tables',
      watchBranch('tables'),
      RestaurantTable.fromMap,
      (t) => t.toMap(),
      (list) => CloudUpdate(tables: list),
      sort: (a, b) => a.code.compareTo(b.code),
    );
    listen(
      'menu_dishes',
      watchBranch('menu_dishes'),
      GrillDish.fromMap,
      (d) => d.toMap(),
      (list) => CloudUpdate(menuDishes: list),
    );
    listen(
      'orders',
      watchBranch('orders'),
      GrillOrder.fromMap,
      (o) => o.toMap(),
      (list) => CloudUpdate(orders: list),
      sort: (a, b) => b.createdAt.compareTo(a.createdAt),
    );
    listen(
      'raw_materials',
      watchBranch('raw_materials'),
      RawMaterial.fromMap,
      (m) => m.toMap(),
      (list) => CloudUpdate(materials: list),
    );
    listen(
      'purchase_orders',
      // القواعد لا تسمح للصالة بقراءة المشتريات
      viewer.role == StaffRole.waiter
          ? Stream.value(const <_Json>[])
          : watchBranch('purchase_orders'),
      PurchaseOrder.fromMap,
      (po) => po.toMap(),
      (list) => CloudUpdate(purchaseOrders: list),
      sort: (a, b) => b.createdAt.compareTo(a.createdAt),
    );
    listen(
      'attendance',
      watch(
        isManager
            ? attendance.orderBy('clockIn', descending: true).limit(60)
            : attendance.where('staffId', isEqualTo: viewer.id),
      ),
      AttendanceRecord.fromMap,
      (a) => a.toMap(),
      (list) => CloudUpdate(attendance: list),
      sort: (a, b) => b.clockIn.compareTo(a.clockIn),
    );

    try {
      await Future.wait(firstLoads);
      if (isManager) await _ensureCounters();
    } catch (_) {
      await _stopSync();
      rethrow;
    }
  }

  Future<void> _stopSync() async {
    final old = _subscriptions;
    _subscriptions = [];
    await Future.wait(old.map((s) => s.cancel()));
  }

  DocumentReference<_Json> get _counters =>
      _db.collection('meta').doc('counters');

  Future<void> _ensureCounters() async {
    if ((await _counters.get()).exists) return;
    await _counters.set({'orderCounter': 1, 'poCounter': 1});
  }

  @override
  Future<int> reserveNumber(NumberSeries series) {
    final field = switch (series) {
      NumberSeries.order => 'orderCounter',
      NumberSeries.purchaseOrder => 'poCounter',
    };
    return _db.runTransaction((tx) async {
      final doc = await tx.get(_counters);
      final number = (doc.data()![field] as num).toInt();
      tx.update(_counters, {field: number + 1});
      return number;
    });
  }

  @override
  Future<void> saveSnapshot(BrisketSnapshot snapshot) async {
    Map<String, _Json> byId(Iterable<_Json> maps) => {
          for (final m in maps) m['id'] as String: m,
        };
    final target = {
      'staff': byId(snapshot.staff.map((e) => e.toMap())),
      'tables': byId(snapshot.tables.map((e) => e.toMap())),
      'menu_dishes': byId(snapshot.menuDishes.map((e) => e.toMap())),
      'orders': byId(snapshot.orders.map((e) => e.toMap())),
      'raw_materials': byId(snapshot.materials.map((e) => e.toMap())),
      'purchase_orders': byId(snapshot.purchaseOrders.map((e) => e.toMap())),
      'attendance': byId(snapshot.attendance.map((e) => e.toMap())),
    };

    // تُحسب الفروق قبل أي انتظار، حتى لا يصل تحديث من جهاز آخر في المنتصف
    final writes = <void Function(WriteBatch)>[];
    target.forEach((name, items) {
      final shown = _shown[name] ?? const {};
      final col = _db.collection(name);
      items.forEach((id, next) {
        final before = shown[id];
        if (before == null) {
          writes.add((batch) => batch.set(col.doc(id), next));
          return;
        }
        final changes = <String, dynamic>{
          for (final e in next.entries)
            if (!_sameValue(before[e.key], e.value))
              e.key: _asIncrement(e.key, before[e.key], e.value),
        };
        if (changes.isNotEmpty) {
          writes.add((batch) => batch.update(col.doc(id), changes));
        }
      });
      for (final id in shown.keys) {
        if (!items.containsKey(id)) {
          writes.add((batch) => batch.delete(col.doc(id)));
        }
      }
      _shown[name] = items;
    });

    for (var i = 0; i < writes.length; i += _maxBatchWrites) {
      final batch = _db.batch();
      for (final write in writes.skip(i).take(_maxBatchWrites)) {
        write(batch);
      }
      await batch.commit();
    }
  }

  /// الرصيد يُرسل كفرق حتى لا يمحو جهاز ما سجّله جهاز آخر.
  static Object? _asIncrement(String key, Object? before, Object? next) =>
      key == 'currentQty' && before is num && next is num
          ? FieldValue.increment(next - before)
          : next;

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
    await _stopSync();
    _shown.clear();
    await _auth.signOut();
  }

  @override
  Future<void> receivePurchaseOrderAtomically({
    required PurchaseOrder updatedPo,
    required RawMaterial updatedMaterial,
  }) async {
    final poRef = _db.collection('purchase_orders').doc(updatedPo.id);
    final matRef = _db.collection('raw_materials').doc(updatedMaterial.id);
    await _db.runTransaction((tx) async {
      final current = await tx.get(poRef);
      if (current.data()?['status'] != PurchaseOrderStatus.approved.name) {
        throw StateError('الطلب غير معتمد أو سبق استلامه');
      }
      tx.update(matRef, {
        'currentQty': FieldValue.increment(updatedPo.quantity),
        'unitCostLyd': updatedMaterial.unitCostLyd,
        'updatedAt': updatedMaterial.updatedAt.millisecondsSinceEpoch,
      });
      tx.update(poRef, {
        'status': updatedPo.status.name,
        'receivedAt': updatedPo.receivedAt?.millisecondsSinceEpoch,
      });
    });
  }
}
