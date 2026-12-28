// Calculations of an order, without Firebase, so they can be tested alone.

import { DEFAULT_SHIPPING_COST } from './shipping.js';
import { totalStock } from './staff.js';

export const TRANSFER = 'Transferencia';
export const PAYMENT_METHODS = ['Mercado Pago', TRANSFER]; // Only the ones that can be charged

const HOUR = 60 * 60 * 1000;
export const HOURS_TO_PAY = 24;
/** The order is cancelled this time after the limit, so the store can check the transfers of the last minute */
export const GRACE = 24 * HOUR;

/** Limit to pay an order, or null if it has none. Only the orders with a limit are cancelled alone. */
export const payBefore = (method, now = Date.now()) => (method === TRANSFER ? new Date(now + HOURS_TO_PAY * HOUR) : null);

/** Email of a visitor without account, or null if it isn't valid */
export function readEmail(value) {
  const email = typeof value === 'string' ? value.trim().toLowerCase() : '';
  return email.length <= 254 && /^[^\s@,;<>"]+@[^\s@,;<>"]+\.[^\s@,;<>".]{2,}$/.test(email) ? email : null;
}
const MAX_LINES = 50;
const MAX_QUANTITY = 99;

export class InvalidOrder extends Error {}

/** Checks what the app sent and joins repeated products. Prices sent by the app are ignored. */
export function readLines(items) {
  if (!Array.isArray(items) || items.length === 0 || items.length > MAX_LINES) throw new InvalidOrder('El carro no es válido.');
  const lines = new Map();
  for (const item of items) {
    const { productId, variationId = '', quantity } = item ?? {};
    const valid = typeof productId === 'string' && /^[^/]{1,200}$/.test(productId) && typeof variationId === 'string'
      && Number.isInteger(quantity) && quantity > 0;
    if (!valid) throw new InvalidOrder('El carro no es válido.');
    const key = JSON.stringify([productId, variationId]);
    const line = lines.get(key) ?? { productId, variationId, quantity: 0 };
    line.quantity += quantity;
    if (line.quantity > MAX_QUANTITY) throw new InvalidOrder(`Máximo ${MAX_QUANTITY} unidades por producto.`);
    lines.set(key, line);
  }
  return [...lines.values()];
}

/**
 * Calculates the order with the stored products (Map of id -> data).
 * `current` has the real price and the stock of each line, for the app to correct its cart.
 * `stockChanges` has the new fields of each product. `shippingFor` gives the shipping cost for a subtotal and
 * the lines with their weight (0 if the product doesn't have it).
 */
export function priceOrder(lines, products, shippingFor = () => DEFAULT_SHIPPING_COST) {
  const items = [];
  const current = [];
  const stockChanges = new Map();
  let subtotal = 0;
  let enoughStock = true;

  for (const { productId, variationId, quantity } of lines) {
    const product = products.get(productId);
    const isVariable = product?.productType === 'ProductType.variable';
    const variations = stockChanges.get(productId)?.productVariations ?? product?.productVariations ?? [];
    const variation = isVariable ? variations.find((v) => v.id === variationId) : undefined;
    // A product with variations can only be bought by choosing one, and the others never have one
    const source = isVariable ? variation : variationId === '' ? product : undefined;
    const price = source ? (Number(source.salePrice) > 0 ? Number(source.salePrice) : Number(source.price)) : 0;
    const stock = source && price > 0 ? Math.max(0, Number(source.stock) || 0) : 0;
    const weight = Math.max(0, Number(product?.weight) || 0);
    current.push({ productId, variationId, price, stock, weight, quantity });

    if (stock < quantity) {
      enoughStock = false;
      continue;
    }
    subtotal += price * quantity;
    items.push({
      productId,
      variationId,
      quantity,
      price,
      title: product.title ?? '',
      image: (isVariable ? variation.image : product.thumbnail) ?? '',
      brandName: product.brand?.name ?? '',
      selectedVariation: isVariable ? variation.attributeValues ?? {} : null,
    });
    if (isVariable) {
      const changed = variations.map((v) => (v.id === variationId ? { ...v, stock: stock - quantity } : v));
      stockChanges.set(productId, { productVariations: changed, stock: totalStock(changed) });
    } else {
      stockChanges.set(productId, { stock: stock - quantity });
    }
  }
  const shippingCost = shippingFor(subtotal, current);
  return { items, current, stockChanges, enoughStock, subtotal, shippingCost, total: subtotal + shippingCost };
}

export const pesos = (value) => `$${String(Math.round(value)).replace(/\B(?=(\d{3})+$)/g, '.')}`;

const oneLine = (text) => String(text ?? '').replace(/\s+/g, ' ').trim();

/** Products, totals and address, the same in all the emails */
function orderLines(order) {
  const a = order.address ?? {};
  return [
    ...(order.items ?? []).map((i) => {
      const options = Object.entries(i.selectedVariation ?? {}).map(([k, v]) => `${k}: ${v}`).join(', ');
      return `${i.quantity} x ${oneLine(i.title)}${options ? ` (${options})` : ''}  ${pesos(i.price * i.quantity)}`;
    }),
    '',
    `Productos: ${pesos(order.subtotal)}`,
    `Envío: ${pesos(order.shippingCost)}`,
    `Total: ${pesos(order.totalAmount)}`,
    '',
    `Enviar a: ${oneLine(a.Name)}`,
    `Teléfono: ${oneLine(a.PhoneNumber ?? a.PhoneNumbe)}`,
    `Dirección: ${[a.Street, a.City ?? a.city, a.State, a.PostalCode, a.Country].map(oneLine).filter(Boolean).join(', ')}`,
  ];
}

/** Text of the email for the store */
export function orderEmail(order, customer) {
  return {
    subject: `Nuevo pedido ${order.id} por ${pesos(order.totalAmount)}`,
    text: [`Pedido: ${order.id}`, `Pago: ${order.paymentMethod}`, '', ...orderLines(order), `Correo del cliente: ${oneLine(customer) || 'sin correo'}`].join('\n'),
  };
}

const SIGNATURE = ['', 'Si tienes dudas, responde este correo.', 'La Copiachina'];

/** Text of the email for the customer when the order is created */
export function receivedEmail(order, transferInfo = '') {
  const transfer = order.paymentMethod === TRANSFER ? [
    '', `Tienes ${HOURS_TO_PAY} horas para transferir ${pesos(order.totalAmount)}${transferInfo ? ' a:' : '. Te enviaremos los datos para hacerlo.'}`,
    ...(transferInfo ? ['', transferInfo] : []),
    '', `Después envíanos el comprobante, indicando el pedido ${order.id}. Si no recibimos el pago, el pedido se cancela.`,
  ] : [];
  return {
    subject: `Recibimos tu pedido ${order.id}`,
    text: ['¡Gracias por comprar en La Copiachina!', '', `Pedido: ${order.id}`, ...transfer, '', ...orderLines(order), ...SIGNATURE].join('\n'),
  };
}

/** Text of the email for the customer when the state changes, or null if there is nothing to tell */
export function statusEmail(order, before) {
  if (order.status === before.status) return null;
  const date = order.deliveryDate?.toDate?.();
  const [subject, ...lines] = {
    'OrderStatus.processing': [`Confirmamos tu pedido ${order.id}`, 'Confirmamos tu pedido y ya lo estamos preparando. Te avisaremos cuando lo enviemos.'],
    'OrderStatus.shipped': [`Tu pedido ${order.id} va en camino`, 'Tu pedido va en camino.',
      ...(date ? [`Fecha estimada de entrega: ${date.toLocaleDateString('es-CL', { timeZone: 'America/Santiago', day: 'numeric', month: 'long' })}.`] : [])],
    'OrderStatus.delivered': [`Entregamos tu pedido ${order.id}`, 'Tu pedido fue entregado. ¡Gracias por comprar en La Copiachina!'],
    'OrderStatus.cancelled': [`Cancelamos tu pedido ${order.id}`, order.cancelReason === 'unpaid'
      ? 'Cancelamos tu pedido porque no recibimos el pago a tiempo. Si ya pagaste, responde este correo con el comprobante.'
      : 'Tu pedido fue cancelado.'],
  }[order.status] ?? [];
  return subject ? { subject, text: [...lines, ...SIGNATURE].join('\n') } : null;
}
