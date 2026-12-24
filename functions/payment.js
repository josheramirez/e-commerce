// Mercado Pago (Checkout Pro with the Orders API), without Firebase, so it can be tested alone.
// https://www.mercadopago.cl/developers/es/docs/checkout-pro-orders/overview
import { createHash, createHmac, timingSafeEqual } from 'node:crypto';

const API = 'https://api.mercadopago.com/v1/orders';
const RETURN_URL = 'https://lacopiachina-admin.web.app/pago.html';

export const MERCADO_PAGO = 'Mercado Pago';

/** What is sent to Mercado Pago to charge an order of the store. The pesos have no decimals. */
export function paymentRequest(order, email) {
  const total = Math.round(order.totalAmount);
  const items = order.items.map((i) => ({ title: String(i.title || 'Producto').slice(0, 150), unit_price: Math.round(i.price), quantity: i.quantity }));
  if (order.shippingCost > 0) items.push({ title: 'Envío', unit_price: Math.round(order.shippingCost), quantity: 1 });
  const sum = items.reduce((s, i) => s + i.unit_price * i.quantity, 0);
  return {
    type: 'online',
    processing_mode: 'manual',
    total_amount: String(total),
    external_reference: order.id,
    description: `Pedido ${order.id} de La Copiachina`,
    expiration_time: 'P1D',
    payer: { email },
    // Optional, and rejected if they don't add up to the total
    ...(sum === total && { items: items.map((i) => ({ ...i, unit_price: String(i.unit_price) })) }),
    config: { online: { success_url: RETURN_URL, failure_url: RETURN_URL, pending_url: RETURN_URL, auto_return: 'all' } },
  };
}

/**
 * State for the store: waiting (nobody has paid), pending (being reviewed), paid, rejected, expired or refunded.
 * Null if it is not known, or if what was paid is not the total of the order.
 */
export function paymentStatus(payment, order) {
  switch (payment.status) {
    case 'created': return 'waiting';
    case 'processing':
    case 'action_required': return 'pending';
    case 'failed': return 'rejected';
    case 'canceled': return 'expired';
    case 'refunded': return 'refunded';
    case 'processed': {
      const correct = payment.external_reference === order.id && (payment.currency ?? 'CLP') === 'CLP'
        && Number(payment.total_paid_amount) >= Math.round(order.totalAmount);
      return correct ? 'paid' : null;
    }
    default: return null;
  }
}

/** The same attempt has always the same key, so pressing twice never creates two payments */
export function attemptKey(userId, orderId, attempt) {
  const hash = createHash('sha256').update(`${userId}/${orderId}/${attempt}`).digest('hex');
  return hash.replace(/^(.{8})(.{4}).(.{3}).(.{3})(.{12}).*/, '$1-$2-4$3-8$4-$5');
}

/** If a notification was really sent by Mercado Pago */
export function validSignature({ signature = '', requestId = '', dataId = '', secret }) {
  const parts = Object.fromEntries(String(signature).split(',').map((part) => part.trim().split('=', 2)));
  if (!secret || !parts.ts || !parts.v1) return false;
  const text = `${dataId ? `id:${String(dataId).toLowerCase()};` : ''}${requestId ? `request-id:${requestId};` : ''}ts:${parts.ts};`;
  const expected = Buffer.from(createHmac('sha256', secret).update(text).digest('hex'));
  const received = Buffer.from(parts.v1);
  return expected.length === received.length && timingSafeEqual(expected, received);
}

async function request(token, path, options = {}) {
  const response = await fetch(`${API}${path}`, {
    ...options,
    headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json', ...options.headers },
    signal: AbortSignal.timeout(15000),
  });
  if (!response.ok) throw new Error(`Mercado Pago ${response.status}: ${(await response.text()).slice(0, 500)}`);
  return response.json();
}

export const createPayment = (token, body, key) => request(token, '', { method: 'POST', body: JSON.stringify(body), headers: { 'x-idempotency-key': key } });
export const getPayment = (token, id) => request(token, `/${encodeURIComponent(id)}`);
export const cancelPayment = (token, id, key) => request(token, `/${encodeURIComponent(id)}/cancel`, { method: 'POST', headers: { 'x-idempotency-key': key } });
