import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { defineSecret, defineString } from 'firebase-functions/params';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { setGlobalOptions } from 'firebase-functions/v2';
import nodemailer from 'nodemailer';
import { InvalidOrder, PAYMENT_METHODS, orderEmail, priceOrder, readLines } from './order.js';
import { orderWeight, shippingCost } from './shipping.js';
import { ROLES, STATUSES, restock, roleOf } from './staff.js';

initializeApp();
const db = getFirestore();

// Same region as the database. The low limit of instances avoids surprises in the bill.
setGlobalOptions({ region: 'southamerica-west1', maxInstances: 5 });

const isId = (value) => typeof value === 'string' && /^[\w-]{1,128}$/.test(value);

/**
 * Creates an order with the prices and stock of the database, and discounts the stock.
 * If the price or stock changed, nothing is saved and the app receives the current values.
 */
export const placeOrder = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError('unauthenticated', 'Debes iniciar sesión para hacer un pedido.');
  const { orderId, addressId, paymentMethod, expectedTotal } = data ?? {};
  if (!isId(orderId) || !isId(addressId)) throw new HttpsError('invalid-argument', 'El pedido no es válido.');
  if (!PAYMENT_METHODS.includes(paymentMethod)) throw new HttpsError('invalid-argument', 'Elige un método de pago.');

  let lines;
  try {
    lines = readLines(data.items);
  } catch (e) {
    if (e instanceof InvalidOrder) throw new HttpsError('invalid-argument', e.message);
    throw e;
  }

  const user = db.collection('Users').doc(auth.uid);
  const orderRef = user.collection('Orders').doc(orderId);
  const productRefs = [...new Set(lines.map((line) => line.productId))].map((id) => db.collection('Products').doc(id));

  return db.runTransaction(async (transaction) => {
    const [saved, address, settings, ...products] = await transaction.getAll(
      orderRef, user.collection('Addresses').doc(addressId), db.doc('Settings/store'), ...productRefs);
    // The app tried again after losing the answer: the order is not repeated
    if (saved.exists) return { orderId, totalAmount: saved.get('totalAmount') };
    if (!address.exists) throw new HttpsError('not-found', 'Selecciona una dirección de envío.');

    const shippingFor = (subtotal, items) => shippingCost(settings.data(), address.data(), subtotal, orderWeight(settings.data(), items));
    if (shippingFor(0, []) === null) throw new HttpsError('invalid-argument', 'Edita tu dirección y elige la región y la comuna de la lista.');
    const order = priceOrder(lines, new Map(products.filter((p) => p.exists).map((p) => [p.id, p.data()])), shippingFor);
    if (!order.enoughStock || order.total !== expectedTotal) {
      throw new HttpsError('failed-precondition', 'El precio o el stock cambió.', { items: order.current, shippingCost: order.shippingCost });
    }

    for (const [id, change] of order.stockChanges) transaction.update(db.collection('Products').doc(id), change);
    transaction.create(orderRef, {
      id: orderId,
      userId: auth.uid,
      status: 'OrderStatus.pending',
      items: order.items,
      subtotal: order.subtotal,
      shippingCost: order.shippingCost,
      weight: orderWeight(settings.data(), order.current),
      totalAmount: order.total,
      paymentMethod,
      address: { ...address.data(), Id: address.id },
      customerEmail: auth.token.email ?? '',
      orderDate: FieldValue.serverTimestamp(),
      deliveryDate: null,
    });
    return { orderId, totalAmount: order.total };
  });
});

// ---------- Admin panel (admin/)

// In functions/.env.<project>, which is not in git
const ownerEmail = defineString('OWNER_EMAIL');

function requireRole(auth, ...roles) {
  const role = roleOf(auth?.token, ownerEmail.value());
  if (!roles.includes(role)) throw new HttpsError('permission-denied', 'No tienes permiso para hacer esto.');
  return role;
}

async function setRole(user, role) {
  await getAuth().setCustomUserClaims(user.uid, { ...user.customClaims, role: role ?? undefined });
  const staff = db.collection('Staff').doc(user.uid);
  if (role) await staff.set({ email: user.email, name: user.displayName ?? '', role });
  else await staff.delete();
}

/** Role of who opens the panel. Gives the owner of the project their role the first time. */
export const adminSession = onCall(async ({ auth }) => {
  const role = roleOf(auth?.token, ownerEmail.value());
  if (role === 'owner' && auth.token.role !== 'owner') await setRole(await getAuth().getUser(auth.uid), 'owner');
  return { role };
});

/** Gives, changes or removes (role null) the access of a person to the panel */
export const setStaff = onCall(async ({ auth, data }) => {
  requireRole(auth, 'owner');
  const email = String(data?.email ?? '').trim().toLowerCase();
  const role = data?.role ?? null;
  if (!/^\S+@\S+\.\S+$/.test(email)) throw new HttpsError('invalid-argument', 'El correo no es válido.');
  if (role !== null && !ROLES.includes(role)) throw new HttpsError('invalid-argument', 'El rol no es válido.');
  if (email === auth.token.email?.toLowerCase() || email === ownerEmail.value().trim().toLowerCase()) {
    throw new HttpsError('failed-precondition', 'No puedes cambiar tu propio acceso ni el del dueño principal.');
  }

  let created = false;
  const user = await getAuth().getUserByEmail(email).catch(async (e) => {
    if (e.code !== 'auth/user-not-found') throw e;
    if (!role) throw new HttpsError('not-found', 'No existe una cuenta con ese correo.');
    created = true;
    return getAuth().createUser({ email }); // Without password: they choose it from the email the panel sends
  });
  // Somebody else could have registered with that email
  if (role && !created && !user.emailVerified) {
    const isStaff = (await db.collection('Staff').doc(user.uid).get()).exists;
    if (!isStaff) throw new HttpsError('failed-precondition', 'Esa cuenta todavía no verifica su correo. Pídele que lo haga desde la app.');
  }
  await setRole(user, role);
  if (!role) await getAuth().revokeRefreshTokens(user.uid);
  return { created };
});

/** State of the account of a customer. Only the owner can disable it. */
export const manageUser = onCall(async ({ auth, data }) => {
  const role = requireRole(auth, 'owner', 'worker');
  if (!isId(data?.userId)) throw new HttpsError('invalid-argument', 'El cliente no es válido.');
  let user = await getAuth().getUser(data.userId).catch(() => null);
  if (!user) return { exists: false };
  if (typeof data.disabled === 'boolean') {
    if (role !== 'owner') throw new HttpsError('permission-denied', 'Solo el dueño puede hacer esto.');
    if (roleOf({ ...user.customClaims, email: user.email, email_verified: true }, ownerEmail.value())) {
      throw new HttpsError('failed-precondition', 'Es parte del equipo. Quítale primero el acceso al panel.');
    }
    user = await getAuth().updateUser(user.uid, { disabled: data.disabled });
    if (data.disabled) await getAuth().revokeRefreshTokens(user.uid);
  }
  return { exists: true, disabled: user.disabled, emailVerified: user.emailVerified, lastSignIn: user.metadata.lastSignInTime ?? null };
});

/** Changes the state of an order. Cancelling returns the stock, and can't be undone. */
export const updateOrder = onCall(async ({ auth, data }) => {
  requireRole(auth, 'owner', 'worker');
  const { userId, orderId, status, deliveryDate = null } = data ?? {};
  if (!isId(userId) || !isId(orderId) || !STATUSES.includes(status)) throw new HttpsError('invalid-argument', 'El pedido no es válido.');
  const date = deliveryDate === null ? null : new Date(deliveryDate);
  if (date && Number.isNaN(date.getTime())) throw new HttpsError('invalid-argument', 'La fecha no es válida.');

  const ref = db.doc(`Users/${userId}/Orders/${orderId}`);
  await db.runTransaction(async (transaction) => {
    const order = await transaction.get(ref);
    if (!order.exists) throw new HttpsError('not-found', 'El pedido ya no existe.');
    if (order.get('status') === 'OrderStatus.cancelled') throw new HttpsError('failed-precondition', 'El pedido está cancelado.');
    if (status === 'cancelled') {
      const ids = [...new Set((order.get('items') ?? []).map((item) => item.productId))];
      const products = ids.length ? await transaction.getAll(...ids.map((id) => db.collection('Products').doc(id))) : [];
      const changes = restock(order.get('items'), new Map(products.filter((p) => p.exists).map((p) => [p.id, p.data()])));
      for (const [id, change] of changes) transaction.update(db.collection('Products').doc(id), change);
    }
    transaction.update(ref, {
      status: `OrderStatus.${status}`,
      deliveryDate: date,
      updatedBy: auth.token.email ?? auth.uid,
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
  return {};
});

// ---------- Emails

// Set with: firebase functions:secrets:set GMAIL_USER   (and GMAIL_APP_PASSWORD)
const gmailUser = defineSecret('GMAIL_USER');
const gmailPassword = defineSecret('GMAIL_APP_PASSWORD');

/** Sends each new order to the email of the store. */
export const notifyOrder = onDocumentCreated(
  { document: 'Users/{userId}/Orders/{orderId}', secrets: [gmailUser, gmailPassword] },
  async (event) => {
    const order = event.data?.data();
    if (!order) return;
    const store = gmailUser.value().trim();
    const { subject, text } = orderEmail(order, order.customerEmail);
    await nodemailer
      .createTransport({ service: 'gmail', auth: { user: store, pass: gmailPassword.value().replace(/\s/g, '') } })
      .sendMail({ from: store, to: store, replyTo: order.customerEmail || undefined, subject, text });
    logger.info('Order notified', { orderId: order.id });
  },
);
