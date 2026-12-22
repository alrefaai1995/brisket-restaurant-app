import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../data/seed_data.dart';
import '../models/attendance_record.dart';
import '../models/grill_order.dart';
import '../models/purchase_order.dart';
import '../models/raw_material.dart';
import '../models/restaurant_table.dart';
import '../models/staff_member.dart';
import 'brisket_repository.dart';

/// تنفيذ Firebase Auth + Cloud Firestore الفعلي لمشروع Brisket.
class FirestoreBrisketRepository implements BrisketRepository {
  FirestoreBrisketRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  @override
  bool get isCloudMode => true;

  @override
  Future<BrisketSnapshot> loadAll() async {
    final staffSnap = await _db.collection('staff').get();
    if (staffSnap.docs.isEmpty) {
      await resetToSeedData();
      return loadAll();
    }

    final tablesSnap = await _db.collection('tables').orderBy('code').get();
    final menuSnap = await _db.collection('menu_dishes').get();
    final ordersSnap = await _db
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .get();
    final materialsSnap = await _db.collection('raw_materials').get();
    final poSnap = await _db
        .collection('purchase_orders')
        .orderBy('createdAt', descending: true)
        .get();
    final attSnap = await _db
        .collection('attendance')
        .orderBy('clockIn', descending: true)
        .limit(60)
        .get();
    final metaDoc = await _db.collection('meta').doc('counters').get();
    final meta = metaDoc.data() ?? const <String, dynamic>{};

    return BrisketSnapshot(
      staff: staffSnap.docs.map((d) => StaffMember.fromMap(d.data())).toList(),
      tables:
          tablesSnap.docs.map((d) => RestaurantTable.fromMap(d.data())).toList(),
      menuDishes: menuSnap.docs.isNotEmpty
          ? menuSnap.docs.map((d) => GrillDish.fromMap(d.data())).toList()
          : List.of(SeedData.grillMenu),
      orders: ordersSnap.docs.map((d) => GrillOrder.fromMap(d.data())).toList(),
      materials:
          materialsSnap.docs.map((d) => RawMaterial.fromMap(d.data())).toList(),
      purchaseOrders:
          poSnap.docs.map((d) => PurchaseOrder.fromMap(d.data())).toList(),
      attendance:
          attSnap.docs.map((d) => AttendanceRecord.fromMap(d.data())).toList(),
      orderCounter: (meta['orderCounter'] as num?)?.toInt() ?? 403,
      poCounter: (meta['poCounter'] as num?)?.toInt() ?? 42,
    );
  }

  @override
  Future<void> saveSnapshot(BrisketSnapshot snapshot) async {
    final batch = _db.batch();
    for (final s in snapshot.staff) {
      batch.set(_db.collection('staff').doc(s.id), s.toMap());
    }
    for (final t in snapshot.tables) {
      batch.set(_db.collection('tables').doc(t.id), t.toMap());
    }
    for (final d in snapshot.menuDishes) {
      batch.set(_db.collection('menu_dishes').doc(d.id), d.toMap());
    }
    for (final o in snapshot.orders) {
      batch.set(_db.collection('orders').doc(o.id), o.toMap());
    }
    for (final m in snapshot.materials) {
      batch.set(_db.collection('raw_materials').doc(m.id), m.toMap());
    }
    for (final po in snapshot.purchaseOrders) {
      batch.set(_db.collection('purchase_orders').doc(po.id), po.toMap());
    }
    for (final a in snapshot.attendance) {
      batch.set(_db.collection('attendance').doc(a.id), a.toMap());
    }
    batch.set(_db.collection('meta').doc('counters'), {
      'orderCounter': snapshot.orderCounter,
      'poCounter': snapshot.poCounter,
    });
    await batch.commit();
  }

  @override
  Future<void> resetToSeedData() async {
    final seed = BrisketSnapshot(
      staff: SeedData.initialStaff(),
      tables: SeedData.initialTables(),
      menuDishes: List.of(SeedData.grillMenu),
      orders: SeedData.initialOrders(),
      materials: SeedData.initialMaterials(),
      purchaseOrders: SeedData.initialPurchaseOrders(),
      attendance: SeedData.initialAttendance(),
      orderCounter: 403,
      poCounter: 42,
    );
    await saveSnapshot(seed);
  }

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
    if (uid != null) {
      final doc = await _db.collection('staff').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return StaffMember.fromMap(doc.data()!);
      }
    }
    final normalized = email.trim().toLowerCase();
    for (final s in knownStaff) {
      if (s.email.toLowerCase() == normalized) return s;
    }
    return null;
  }

  @override
  Future<void> registerStaffAuthAccount({
    required StaffMember member,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: member.email.trim(),
      password: password,
    );
    final uid = cred.user?.uid ?? member.id;
    final stored = member.copyWith(id: uid);
    await _db.collection('staff').doc(uid).set(stored.toMap());
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> receivePurchaseOrderAtomically({
    required PurchaseOrder updatedPo,
    required RawMaterial updatedMaterial,
  }) async {
    final poRef = _db.collection('purchase_orders').doc(updatedPo.id);
    final matRef = _db.collection('raw_materials').doc(updatedMaterial.id);

    await _db.runTransaction((tx) async {
      final matSnap = await tx.get(matRef);
      if (matSnap.exists && matSnap.data() != null) {
        final current = RawMaterial.fromMap(matSnap.data()!);
        final nextQty = current.currentQty + updatedPo.quantity;
        tx.update(matRef, {
          'currentQty': nextQty,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        });
      } else {
        tx.set(matRef, updatedMaterial.toMap());
      }
      tx.set(poRef, updatedPo.toMap());
    });
  }
}
