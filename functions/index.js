import { initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { defineSecret } from 'firebase-functions/params';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';
import { HttpsError, onCall } from 'firebase-functions/v2/https';
import { setGlobalOptions } from 'firebase-functions/v2';
import nodemailer from 'nodemailer';
import { InvalidOrder, PAYMENT_METHODS, SHIPPING_COST, orderEmail, priceOrder, readLines } from './order.js';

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
    const [saved, address, ...products] = await transaction.getAll(orderRef, user.collection('Addresses').doc(addressId), ...productRefs);
    // The app tried again after losing the answer: the order is not repeated
    if (saved.exists) return { orderId, totalAmount: saved.get('totalAmount') };
    if (!address.exists) throw new HttpsError('not-found', 'Selecciona una dirección de envío.');

    const order = priceOrder(lines, new Map(products.filter((p) => p.exists).map((p) => [p.id, p.data()])));
    if (!order.enoughStock || order.total !== expectedTotal) {
      throw new HttpsError('failed-precondition', 'El precio o el stock cambió.', { items: order.current });
    }

    for (const [id, change] of order.stockChanges) transaction.update(db.collection('Products').doc(id), change);
    transaction.create(orderRef, {
      id: orderId,
      userId: auth.uid,
      status: 'OrderStatus.pending',
      items: order.items,
      subtotal: order.subtotal,
      shippingCost: SHIPPING_COST,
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
