import { getAuth } from 'firebase-admin/auth';
import { FieldValue } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { logger } from 'firebase-functions';
import { defineSecret, defineString } from 'firebase-functions/params';
import { onDocumentCreated, onDocumentUpdated } from 'firebase-functions/v2/firestore';
import { HttpsError, onCall, onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import nodemailer from 'nodemailer';
import { db, transferInfo } from './setup.js';
import { GRACE, InvalidOrder, PAYMENT_METHODS, TRANSFER, orderEmail, payBefore, priceOrder, readEmail, readLines, receivedEmail, statusEmail } from './order.js';
import { MERCADO_PAGO, attemptKey, cancelPayment, createPayment, getPayment, paymentRequest, paymentStatus, validSignature } from './payment.js';
import { photoPath, storageUrl } from './photo.js';
import { orderWeight, shippingCost } from './shipping.js';
import { ROLES, STATUSES, restock, roleOf } from './staff.js';

// Catalog and orders of WhatsApp
export * from './meta.js';

const isId = (value) => typeof value === 'string' && /^[\w-]{1,128}$/.test(value);

const isGuest = (token) => token?.firebase?.sign_in_provider === 'anonymous';

/**
 * Creates an order with the prices and stock of the database, and discounts the stock.
 * If the price or stock changed, nothing is saved and the app receives the current values.
 */
export const placeOrder = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError('unauthenticated', 'Debes iniciar sesión para hacer un pedido.');
  const { orderId, addressId, paymentMethod, expectedTotal } = data ?? {};
  if (!isId(orderId) || !isId(addressId)) throw new HttpsError('invalid-argument', 'El pedido no es válido.');
  if (!PAYMENT_METHODS.includes(paymentMethod)) throw new HttpsError('invalid-argument', 'Elige un método de pago.');
  // Visitors buy with an anonymous session, which has no email
  const customerEmail = auth.token.email ?? (isGuest(auth.token) ? readEmail(data.email) : '');
  if (customerEmail === null) throw new HttpsError('invalid-argument', 'Escribe un correo válido.');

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
      payBefore: payBefore(paymentMethod),
      customerEmail,
      orderDate: FieldValue.serverTimestamp(),
      deliveryDate: null,
    });
    return { orderId, totalAmount: order.total };
  });
});

/** Bank account from the panel, or the one of the server if the owner hasn't written it */
const readTransferInfo = async () => String((await db.doc('StaffSettings/transfer').get()).get('info') || transferInfo.value()).trim();

/** Bank account to pay an order. Only who made it can see the account. */
export const transferDetails = onCall(async ({ auth, data }) => {
  if (!auth) throw new HttpsError('unauthenticated', 'Debes iniciar sesión para pagar.');
  if (!isId(data?.orderId)) throw new HttpsError('invalid-argument', 'El pedido no es válido.');
  const order = (await db.doc(`Users/${auth.uid}/Orders/${data.orderId}`).get()).data();
  if (order?.paymentMethod !== TRANSFER || order.status !== 'OrderStatus.pending') {
    throw new HttpsError('invalid-argument', 'Este pedido no tiene una transferencia pendiente.');
  }
  return { info: await readTransferInfo() };
});

/**
 * Gives the orders and addresses that a visitor made without account to the account where they logged in.
 * `guestToken` is the one of the anonymous session, so nobody can take the orders of another person.
 */
export const claimGuestOrders = onCall(async ({ auth, data }) => {
  if (!auth || isGuest(auth.token)) throw new HttpsError('unauthenticated', 'Debes iniciar sesión.');
  const guest = await getAuth().verifyIdToken(String(data?.guestToken ?? '')).catch(() => null);
  if (!guest || !isGuest(guest)) throw new HttpsError('invalid-argument', 'La sesión no es válida.');
  const from = db.collection('Users').doc(guest.uid);
  const to = db.collection('Users').doc(auth.uid);
  const moved = await db.runTransaction(async (transaction) => {
    const [orders, addresses, own] = await Promise.all([
      transaction.get(from.collection('Orders').limit(100)), transaction.get(from.collection('Addresses').limit(50)), transaction.get(to.collection('Addresses').limit(1))]);
    const payments = await Promise.all(orders.docs.filter((o) => o.get('payment')).map((o) => transaction.get(db.collection('Payments').where('order', '==', o.ref.path))));
    for (const order of orders.docs) {
      transaction.create(to.collection('Orders').doc(order.id), { ...order.data(), userId: auth.uid, movedFrom: guest.uid });
      transaction.delete(order.ref);
    }
    for (const payment of payments.flatMap((p) => p.docs)) transaction.update(payment.ref, { order: `${to.path}/Orders/${payment.get('order').split('/').pop()}` });
    for (const address of addresses.docs) {
      transaction.set(to.collection('Addresses').doc(address.id), { ...address.data(), SelectedAddress: own.empty && address.get('SelectedAddress') === true });
      transaction.delete(address.ref);
    }
    return orders.size;
  });
  await getAuth().deleteUser(guest.uid).catch((error) => logger.warn('Guest not deleted', { message: error.message }));
  return { moved };
});

// ---------- Mercado Pago

// Set with: firebase functions:secrets:set MP_ACCESS_TOKEN   (and MP_WEBHOOK_SECRET)
const mpToken = defineSecret('MP_ACCESS_TOKEN');
const mpWebhookSecret = defineSecret('MP_WEBHOOK_SECRET');

/**
 * Asks Mercado Pago for a payment and saves its state in the order. Payments/{id of Mercado Pago} says which order it is.
 * Returns the order, or null if the payment is not of this store.
 */
async function syncPayment(id) {
  const link = await db.collection('Payments').doc(id).get();
  if (!link.exists) return null;
  const payment = await getPayment(mpToken.value().trim(), id);
  const ref = db.doc(link.get('order'));
  return db.runTransaction(async (transaction) => {
    const order = (await transaction.get(ref)).data();
    if (!order) return null;
    const status = paymentStatus(payment, order);
    if (!status) {
      logger.error('Payment not recognized', { id, status: payment.status, paid: payment.total_paid_amount });
      return order;
    }
    // An old attempt doesn't change the current one, unless it was the one that was paid
    const saved = order.payment ?? {};
    if (saved.status === status && saved.id === id) return order;
    if (saved.id !== id && (status !== 'paid' || saved.status === 'paid')) {
      if (status === 'paid') logger.error('Order paid twice', { id, other: saved.id, order: order.id });
      return order;
    }
    const changed = { ...saved, id, status, ...(status === 'paid' && { paidAt: new Date() }) };
    transaction.update(ref, { payment: changed });
    return { ...order, payment: changed };
  });
}

const paymentInfo = (order) => ({
  status: order.payment?.status ?? 'waiting',
  checkoutUrl: order.payment?.status === 'waiting' ? order.payment.checkoutUrl : null,
});

async function readOwnOrder(auth, data) {
  if (!auth) throw new HttpsError('unauthenticated', 'Debes iniciar sesión para pagar.');
  if (!isId(data?.orderId)) throw new HttpsError('invalid-argument', 'El pedido no es válido.');
  const ref = db.doc(`Users/${auth.uid}/Orders/${data.orderId}`);
  const order = (await ref.get()).data();
  if (order?.paymentMethod !== MERCADO_PAGO) throw new HttpsError('invalid-argument', 'Este pedido no se paga con Mercado Pago.');
  return { ref, order: (order.payment?.id && await syncPayment(order.payment.id)) || order };
}

/** Address of Mercado Pago to pay an order. A rejected or expired payment is replaced by a new one. */
export const startPayment = onCall({ secrets: [mpToken] }, async ({ auth, data }) => {
  const { ref, order } = await readOwnOrder(auth, data);
  if (order.payment && !['rejected', 'expired'].includes(order.payment.status)) return paymentInfo(order);
  if (order.status === 'OrderStatus.cancelled') throw new HttpsError('invalid-argument', 'Este pedido está cancelado.');
  const email = auth.token.email ?? order.customerEmail;
  if (!email) throw new HttpsError('invalid-argument', 'Tu cuenta no tiene correo. Agrégalo para pagar con Mercado Pago.');

  const attempt = (order.payment?.attempt ?? 0) + 1;
  const created = await createPayment(mpToken.value().trim(), paymentRequest(order, email), attemptKey(auth.uid, order.id, attempt));
  const payment = { id: created.id, status: 'waiting', checkoutUrl: created.checkout_url, attempt };
  await db.batch().set(db.collection('Payments').doc(created.id), { order: ref.path }).update(ref, { payment }).commit();
  return paymentInfo({ payment });
});

/** For the app, when the customer comes back from Mercado Pago */
export const checkPayment = onCall({ secrets: [mpToken] }, async ({ auth, data }) => paymentInfo((await readOwnOrder(auth, data)).order));

/** Notifications of Mercado Pago. They only say that something changed: the state is always asked to its API. */
export const mercadoPagoWebhook = onRequest({ secrets: [mpToken, mpWebhookSecret] }, async (request, response) => {
  const id = request.query['data.id'];
  const valid = validSignature({
    signature: request.get('x-signature'), requestId: request.get('x-request-id'), dataId: id, secret: mpWebhookSecret.value().trim(),
  });
  if (!valid) { response.sendStatus(401); return; }
  try {
    if (isId(id)) await syncPayment(id);
    response.sendStatus(200);
  } catch (error) {
    logger.error('Notification of Mercado Pago', { id, message: error.message });
    response.sendStatus(500); // It is sent again later
  }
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

/** Cancels an order and returns its products to the stock. `order` was read in the same transaction. */
async function cancelOrder(transaction, order, fields) {
  const ids = [...new Set((order.get('items') ?? []).map((item) => item.productId))];
  const products = ids.length ? await transaction.getAll(...ids.map((id) => db.collection('Products').doc(id))) : [];
  const changes = restock(order.get('items'), new Map(products.filter((p) => p.exists).map((p) => [p.id, p.data()])));
  for (const [id, change] of changes) transaction.update(db.collection('Products').doc(id), change);
  transaction.update(order.ref, { status: 'OrderStatus.cancelled', payBefore: null, updatedAt: FieldValue.serverTimestamp(), ...fields });
}

/**
 * Cancels the orders whose transfer never arrived, so their products can be sold again. The store keeps an order
 * by changing its state. Cloud Scheduler isn't available in the region of the others. The orders from before this existed don't have payBefore, and aren't touched.
 */
export const cancelUnpaidOrders = onSchedule({ schedule: 'every 60 minutes', region: 'southamerica-east1' }, async () => {
  const limit = new Date(Date.now() - GRACE);
  const expired = await db.collectionGroup('Orders').where('payBefore', '<=', limit).limit(200).get();
  for (const { ref } of expired.docs) {
    try {
      await db.runTransaction(async (transaction) => {
        const order = await transaction.get(ref);
        const last = order.get('payBefore')?.toDate();
        if (order.get('status') !== 'OrderStatus.pending' || !last || last > limit) return; // It changed meanwhile
        await cancelOrder(transaction, order, { cancelReason: 'unpaid', updatedBy: 'Cancelación automática' });
      });
      logger.info('Unpaid order cancelled', { orderId: ref.id });
    } catch (error) {
      logger.error('Unpaid order not cancelled', { orderId: ref.id, message: error.message });
    }
  }
});

/** Changes the state of an order. Cancelling returns the stock, and can't be undone. */
export const updateOrder = onCall({ secrets: [mpToken] }, async ({ auth, data }) => {
  requireRole(auth, 'owner', 'worker');
  const { userId, orderId, status, deliveryDate = null } = data ?? {};
  if (!isId(userId) || !isId(orderId) || !STATUSES.includes(status)) throw new HttpsError('invalid-argument', 'El pedido no es válido.');
  const date = deliveryDate === null ? null : new Date(deliveryDate);
  if (date && Number.isNaN(date.getTime())) throw new HttpsError('invalid-argument', 'La fecha no es válida.');

  const ref = db.doc(`Users/${userId}/Orders/${orderId}`);
  const payment = await db.runTransaction(async (transaction) => {
    const order = await transaction.get(ref);
    if (!order.exists) throw new HttpsError('not-found', 'El pedido ya no existe.');
    if (order.get('status') === 'OrderStatus.cancelled') throw new HttpsError('failed-precondition', 'El pedido está cancelado.');
    const fields = { deliveryDate: date, updatedBy: auth.token.email ?? auth.uid };
    if (status === 'cancelled') await cancelOrder(transaction, order, fields);
    else {
      transaction.update(ref, {
        ...fields,
        status: `OrderStatus.${status}`,
        ...(status !== 'pending' && { payBefore: null }), // It was paid: it isn't cancelled alone any more
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
    return order.get('payment');
  });
  if (status === 'cancelled' && payment?.status === 'waiting') {
    // So the customer can't pay it any more. If they are paying right now, the panel shows it as paid.
    await cancelPayment(mpToken.value().trim(), payment.id, attemptKey(userId, orderId, `cancel-${payment.attempt}`))
      .then(() => syncPayment(payment.id))
      .catch((error) => logger.error('Payment not cancelled', { id: payment.id, message: error.message }));
  }
  return {};
});

// ---------- Emails

// Set with: firebase functions:secrets:set GMAIL_USER   (and GMAIL_APP_PASSWORD)
const gmailUser = defineSecret('GMAIL_USER');
const gmailPassword = defineSecret('GMAIL_APP_PASSWORD');

const sendEmail = (message) => {
  const store = gmailUser.value().trim();
  return nodemailer
    .createTransport({ service: 'gmail', auth: { user: store, pass: gmailPassword.value().replace(/\s/g, '') } })
    .sendMail({ from: { name: 'La Copiachina', address: store }, to: store, ...message });
};
const emailOptions = { document: 'Users/{userId}/Orders/{orderId}', secrets: [gmailUser, gmailPassword] };

/** Sends each new order to the email of the store, and the confirmation to the customer. */
export const notifyOrder = onDocumentCreated(emailOptions, async (event) => {
  const order = event.data?.data();
  if (!order || order.movedFrom) return; // Moved to an account: it was already notified
  const customer = order.customerEmail;
  const results = await Promise.allSettled([
    sendEmail({ replyTo: customer || undefined, ...orderEmail(order, customer) }),
    customer && readTransferInfo().then((info) => sendEmail({ to: customer, ...receivedEmail(order, info) })),
  ]);
  for (const { reason } of results) if (reason) logger.error('Email of the order not sent', { orderId: order.id, message: reason.message });
  if (results.every((r) => r.status === 'fulfilled')) logger.info('Order notified', { orderId: order.id });
});

/** Tells the customer by email that their order was confirmed, sent, delivered or cancelled. */
export const notifyStatus = onDocumentUpdated(emailOptions, async (event) => {
  const order = event.data?.after.data();
  const message = order?.customerEmail && statusEmail(order, event.data.before.data());
  if (message) await sendEmail({ to: order.customerEmail, ...message });
});

/**
 * Photos of the store through Hosting, whose servers keep a copy: Storage takes about 2 seconds to answer.
 * A photo is never overwritten (storage.rules), so the copies can be kept for a year.
 */
export const photo = onRequest(async (request, response) => {
  response.set('Access-Control-Allow-Origin', '*'); // The same for everyone, so there is one copy of each photo
  const path = photoPath(request.path);
  if (!['GET', 'HEAD'].includes(request.method) || !path) {
    response.status(404).end();
    return;
  }
  const bucket = getStorage().bucket();
  try {
    const file = bucket.file(path);
    const [[{ contentType }], [content]] = await Promise.all([file.getMetadata(), file.download()]);
    if (!contentType?.startsWith('image/')) {
      response.status(404).end();
      return;
    }
    response.set('Cache-Control', 'public, max-age=31536000, s-maxage=31536000, immutable').type(contentType).send(content);
  } catch (e) {
    if (e.code === 404) {
      response.set('Cache-Control', 'no-store').status(404).end();
      return;
    }
    logger.error('Photo', path, e);
    response.set('Cache-Control', 'no-store').redirect(302, storageUrl(bucket.name, path)); // Slower, but it is shown
  }
});
