import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, deleteDoc, doc, getDoc, getDocs, increment, onSnapshot, query, runTransaction,
  setDoc, updateDoc, where, writeBatch,
} from 'firebase/firestore';

let env;
const as = (uid) => env.authenticatedContext(uid).firestore();
const inBranch = (db, name, branch) =>
  getDocs(query(collection(db, name), where('branch', '==', branch)));

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-brisket',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});
after(() => env.cleanup());

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const put = (path, data) => setDoc(doc(db, path), data);
    await put('staff/boss', { role: 'manager', branch: 'hawari' });
    for (const role of ['waiter', 'kitchen', 'procurement']) {
      await put(`staff/${role}`, { role, branch: 'rahba', baseSalaryLyd: 1500, onShift: false, shiftStartedAt: null });
    }
    for (const branch of ['hawari', 'rahba']) {
      await put(`tables/${branch}`, { branch, status: 'occupied', guestCount: 2, activeOrderId: branch, occupiedSince: 1, seats: 4 });
      await put(`orders/${branch}`, { branch, status: 'pending', updatedAt: 1, items: [] });
      await put(`menu_dishes/${branch}`, { branch, priceLyd: 60, available: true });
      await put(`raw_materials/${branch}`, { branch, currentQty: 5, unitCostLyd: 50, updatedAt: 1 });
      await put(`purchase_orders/${branch}`, { branch, status: 'approved', quantity: 10, receivedAt: null });
      await put(`purchase_orders/${branch}-new`, { branch, status: 'pendingApproval', quantity: 10, receivedAt: null });
    }
    await put('attendance/w', { branch: 'rahba', staffId: 'waiter', clockIn: 1, clockOut: null });
    await put('meta/counters', { orderCounter: 10, poCounter: 10 });
  });
});

const branchCollections = ['tables', 'orders', 'menu_dishes', 'raw_materials'];

test('كل موظف يقرأ فرعه فقط، والمدير يقرأ الكل', async () => {
  for (const role of ['waiter', 'kitchen', 'procurement']) {
    for (const name of branchCollections) {
      await assertSucceeds(inBranch(as(role), name, 'rahba'));
      await assertFails(inBranch(as(role), name, 'hawari'));
      await assertFails(getDocs(collection(as(role), name)));
    }
  }
  for (const name of [...branchCollections, 'staff', 'purchase_orders', 'attendance']) {
    await assertSucceeds(getDocs(collection(as('boss'), name)));
  }
  await assertSucceeds(inBranch(as('procurement'), 'purchase_orders', 'rahba'));
  await assertFails(inBranch(as('procurement'), 'purchase_orders', 'hawari'));
  await assertFails(inBranch(as('waiter'), 'purchase_orders', 'rahba'));
});

test('حساب بلا وثيقة موظف، أو زائر، لا يصل إلى شيء', async () => {
  const anon = env.unauthenticatedContext().firestore();
  for (const db of [as('stranger'), anon]) {
    await assertFails(inBranch(db, 'tables', 'rahba'));
    await assertFails(getDoc(doc(db, 'meta/counters')));
    await assertFails(setDoc(doc(db, 'staff/stranger'), { role: 'manager', branch: 'rahba' }));
  }
});

test('الرواتب خاصة، والموظف لا يغيّر دوره أو فرعه أو راتبه', async () => {
  const db = as('waiter');
  await assertSucceeds(getDoc(doc(db, 'staff/waiter')));
  await assertFails(getDoc(doc(db, 'staff/kitchen')));
  await assertSucceeds(updateDoc(doc(db, 'staff/waiter'), { onShift: true, shiftStartedAt: 5 }));
  for (const change of [{ role: 'manager' }, { branch: 'hawari' }, { baseSalaryLyd: 9000 }]) {
    await assertFails(updateDoc(doc(db, 'staff/waiter'), change));
  }
});

test('الصالة: إرسال طلب كما يكتبه التطبيق، ولفرعها فقط', async () => {
  const db = as('waiter');
  const send = (branch) => {
    const batch = writeBatch(db);
    batch.set(doc(db, `orders/new-${branch}`), { branch, status: 'pending', items: [] });
    batch.update(doc(db, `tables/${branch}`), { status: 'occupied', guestCount: 3, activeOrderId: `new-${branch}`, occupiedSince: 2 });
    batch.update(doc(db, 'meta/counters'), { orderCounter: increment(1) });
    return batch.commit();
  };
  await assertSucceeds(send('rahba'));
  await assertFails(send('hawari'));
  await assertFails(updateDoc(doc(db, 'tables/rahba'), { branch: 'hawari' }));
  await assertFails(updateDoc(doc(db, 'orders/rahba'), { items: [{ quantity: 0 }] }));
  await assertFails(updateDoc(doc(db, 'meta/counters'), { orderCounter: 1 }));
  await assertFails(updateDoc(doc(db, 'menu_dishes/rahba'), { priceLyd: 1 }));
});

test('حجز رقم الطلب من جهازين معاً لا يتكرر', async () => {
  const reserve = (uid) => {
    const db = as(uid);
    const ref = doc(db, 'meta/counters');
    return runTransaction(db, async (tx) => {
      const number = (await tx.get(ref)).data().orderCounter;
      tx.update(ref, { orderCounter: number + 1 });
      return number;
    });
  };
  const numbers = await Promise.all([reserve('waiter'), reserve('boss'), reserve('waiter')]);
  assert.deepEqual(numbers.sort(), [10, 11, 12]);
});

test('طلب الصالة يصل إلى متابعة المطبخ فوراً', async () => {
  const mine = query(collection(as('kitchen'), 'orders'), where('branch', '==', 'rahba'));
  const arrived = new Promise((resolve, reject) => {
    const stop = onSnapshot(mine, (snap) => {
      if (snap.docs.some((d) => d.id === 'live')) {
        stop();
        resolve();
      }
    }, reject);
  });
  await setDoc(doc(as('waiter'), 'orders/live'), { branch: 'rahba', status: 'pending', items: [] });
  await arrived;
});

test('المطبخ: حالة الطلب والتوفّر والاستهلاك وإلغاء الطلب', async () => {
  const db = as('kitchen');
  await assertSucceeds(updateDoc(doc(db, 'orders/rahba'), { status: 'grilling', updatedAt: 2 }));
  await assertFails(updateDoc(doc(db, 'orders/hawari'), { status: 'grilling', updatedAt: 2 }));
  await assertSucceeds(updateDoc(doc(db, 'menu_dishes/rahba'), { available: false }));
  await assertFails(updateDoc(doc(db, 'menu_dishes/rahba'), { priceLyd: 1 }));
  await assertFails(updateDoc(doc(db, 'menu_dishes/hawari'), { available: false }));
  await assertSucceeds(updateDoc(doc(db, 'raw_materials/rahba'), { currentQty: increment(-1), updatedAt: 2 }));
  await assertFails(updateDoc(doc(db, 'raw_materials/rahba'), { unitCostLyd: 1 }));
  await assertFails(updateDoc(doc(db, 'tables/rahba'), { guestCount: 9 }));
  const batch = writeBatch(db);
  batch.update(doc(db, 'orders/rahba'), { status: 'cancelled', updatedAt: 3 });
  batch.update(doc(db, 'tables/rahba'), { status: 'available', guestCount: 0, activeOrderId: null, occupiedSince: null });
  await assertSucceeds(batch.commit());
});

test('المشتريات: إنشاء واستلام، والاعتماد للمدير فقط', async () => {
  const db = as('procurement');
  const po = (branch, status) => setDoc(doc(db, `purchase_orders/x-${branch}-${status}`), { branch, status, quantity: 1 });
  await assertSucceeds(po('rahba', 'pendingApproval'));
  await assertFails(po('rahba', 'approved'));
  await assertFails(po('hawari', 'pendingApproval'));
  await assertFails(updateDoc(doc(db, 'purchase_orders/rahba-new'), { status: 'approved' }));
  await assertFails(updateDoc(doc(db, 'purchase_orders/rahba'), { status: 'received', quantity: 99 }));
  const receive = (branch) => runTransaction(db, async (tx) => {
    await tx.get(doc(db, `purchase_orders/${branch}`));
    tx.update(doc(db, `raw_materials/${branch}`), { currentQty: increment(10), unitCostLyd: 55, updatedAt: 2 });
    tx.update(doc(db, `purchase_orders/${branch}`), { status: 'received', receivedAt: 2 });
  });
  await assertSucceeds(receive('rahba'));
  await assertFails(receive('hawari'));
  await assertSucceeds(updateDoc(doc(as('boss'), 'purchase_orders/hawari-new'), { status: 'approved', approvedByName: 'x' }));
});

test('الحضور: كل موظف لنفسه، ولا يعدّل سجلاً مغلقاً', async () => {
  const db = as('waiter');
  const own = (uid) => getDocs(query(collection(db, 'attendance'), where('staffId', '==', uid)));
  await assertSucceeds(own('waiter'));
  await assertFails(own('kitchen'));
  await assertSucceeds(setDoc(doc(db, 'attendance/n'), { branch: 'rahba', staffId: 'waiter', clockIn: 2, clockOut: null }));
  await assertFails(setDoc(doc(db, 'attendance/k'), { branch: 'rahba', staffId: 'kitchen', clockIn: 2, clockOut: null }));
  await assertFails(updateDoc(doc(db, 'attendance/w'), { clockIn: 0 }));
  await assertSucceeds(updateDoc(doc(db, 'attendance/w'), { clockOut: 9 }));
  await assertFails(updateDoc(doc(db, 'attendance/w'), { clockOut: 99 }));
});

test('الحذف للمدير فقط', async () => {
  for (const name of branchCollections) {
    for (const role of ['waiter', 'kitchen', 'procurement']) {
      await assertFails(deleteDoc(doc(as(role), `${name}/rahba`)));
    }
    await assertSucceeds(deleteDoc(doc(as('boss'), `${name}/rahba`)));
  }
});
