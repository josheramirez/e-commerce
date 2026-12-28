// Functions for Meta. They are apart from index.js so deploy-meta.sh can publish them without the secrets of the others.
import { FieldValue } from 'firebase-admin/firestore';
import { getStorage } from 'firebase-admin/storage';
import { logger } from 'firebase-functions';
import { defineSecret, defineString } from 'firebase-functions/params';
import { onRequest } from 'firebase-functions/v2/https';
import { db, transferInfo } from './setup.js';
import { catalogCsv, jpgSource } from './catalog.js';
import { photoPath } from './photo.js';
import { payBefore } from './order.js';
import { orderWeight } from './shipping.js';
import { answer, customerId, readMessages, send, validMetaSignature } from './whatsapp.js';

/**
 * Products and photos for the catalog of WhatsApp. Meta reads them from Hosting:
 * /catalog.csv has the products, and /photos/jpg/** the same photos of /photos/** as JPG.
 */
export const catalog = onRequest({ memory: '512MiB', concurrency: 10 }, async (request, response) => {
  if (!['GET', 'HEAD'].includes(request.method)) {
    response.status(404).end();
    return;
  }
  try {
    if (request.path === '/catalog.csv') {
      const products = await db.collection('Products').get();
      response.type('text/csv').send(catalogCsv(products.docs.map((product) => [product.id, product.data()])));
      return;
    }
    const source = jpgSource(request.path);
    const path = source && photoPath(source);
    if (!path) {
      response.status(404).end();
      return;
    }
    const [content] = await getStorage().bucket().file(path).download();
    const { toJpg } = await import('./jpg.js'); // Only here, so the other functions don't load it
    response.set('Cache-Control', 'public, max-age=31536000, s-maxage=31536000, immutable').type('image/jpeg').send(await toJpg(content));
  } catch (e) {
    if (e.code !== 404) logger.error('Catalog', request.path, e);
    response.set('Cache-Control', 'no-store').status(e.code === 404 ? 404 : 500).end();
  }
});

// ---------- Orders of WhatsApp

// Set with: firebase functions:secrets:set WA_TOKEN   (and WA_APP_SECRET, WA_VERIFY_TOKEN)
const waToken = defineSecret('WA_TOKEN');
const waAppSecret = defineSecret('WA_APP_SECRET');
const waVerifyToken = defineSecret('WA_VERIFY_TOKEN');
// In functions/.env.<project>
const contactPhone = defineString('CONTACT_PHONE', { default: '' });
// Id in Meta of the only number that the bot answers. The other numbers of the app are answered by people.
const botPhoneId = defineString('BOT_PHONE_ID', { default: '' });

const REMEMBERED = 20;

// Id of a number that people answer too: there the bot only takes the orders of the web, and doesn't save the other messages
const sharedPhoneId = defineString('SHARED_PHONE_ID', { default: '' });

/**
 * Saves what a message changes, and returns the answers to send. Meta can send the same message more than once:
 * it is answered again only if the answers could not be sent.
 */
async function processMessage(message) {
  const customer = customerId(message);
  const chatRef = db.collection('WhatsAppChats').doc(customer);
  const newOrder = { ...message, orderId: `WA-${db.collection('WhatsAppChats').doc().id.slice(0, 8).toUpperCase()}` };
  return db.runTransaction(async (transaction) => {
    const { seen = [], pending = null, ...chat } = (await transaction.get(chatRef)).data() ?? {};
    if (seen.includes(message.id)) return { chatRef, replies: pending?.id === message.id ? pending.replies : [] };

    const ids = [...new Set((message.type === 'order' ? message.items : chat.lines ?? []).map((line) => line.productId))]
      .filter((id) => /^[^/]{1,200}$/.test(id)).slice(0, 50);
    const [settings, ...products] = await transaction.getAll(db.doc('Settings/store'), ...ids.map((id) => db.collection('Products').doc(id)));
    const result = answer(chat, newOrder, {
      products: new Map(products.filter((p) => p.exists).map((p) => [p.id, p.data()])),
      settings: settings.data(),
      transferInfo: transferInfo.value(),
      contactPhone: contactPhone.value().replace(/\D/g, ''),
    });
    if (result.chat === chat && !result.replies.length) return { chatRef, replies: [] }; // Nothing to save
    const { order } = result;
    if (order) {
      for (const [id, change] of order.stockChanges) transaction.update(db.collection('Products').doc(id), change);
      transaction.create(db.doc(`Users/${customer}/Orders/${order.id}`), {
        id: order.id,
        userId: customer,
        channel: 'whatsapp',
        status: 'OrderStatus.pending',
        items: order.items,
        subtotal: order.subtotal,
        shippingCost: order.shippingCost,
        weight: orderWeight(settings.data(), order.current),
        totalAmount: order.total,
        paymentMethod: 'Transferencia',
        payBefore: payBefore('Transferencia'),
        address: { ...order.address, Id: 'whatsapp' },
        customerEmail: '',
        orderDate: FieldValue.serverTimestamp(),
        deliveryDate: null,
      });
    }
    transaction.set(chatRef, {
      ...result.chat,
      seen: [...seen, message.id].slice(-REMEMBERED),
      pending: result.replies.length ? { id: message.id, replies: result.replies } : null,
      updatedAt: FieldValue.serverTimestamp(),
    });
    return { chatRef, replies: result.replies };
  });
}

/** Messages that the customers send to the number of the API */
export const whatsapp = onRequest({ secrets: [waToken, waAppSecret, waVerifyToken] }, async (request, response) => {
  if (request.method === 'GET') { // Meta checks the address when it is configured
    const valid = request.query['hub.mode'] === 'subscribe' && request.query['hub.verify_token'] === waVerifyToken.value().trim();
    response.status(valid ? 200 : 403).type('text/plain').send(valid ? String(request.query['hub.challenge']) : '');
    return;
  }
  if (request.method !== 'POST' || !validMetaSignature(request.rawBody, request.get('x-hub-signature-256'), waAppSecret.value().trim())) {
    response.sendStatus(401);
    return;
  }
  let failed = false;
  for (const message of readMessages(request.body, botPhoneId.value().trim(), sharedPhoneId.value().trim())) {
    try {
      const { chatRef, replies } = await processMessage(message);
      for (const reply of replies) await send(waToken.value().trim(), message, reply);
      if (replies.length) await chatRef.update({ pending: null });
    } catch (error) {
      failed = true;
      logger.error('Message of WhatsApp', { id: message.id, reason: error.message });
    }
  }
  response.sendStatus(failed ? 500 : 200); // With 500 Meta sends it again later
});
