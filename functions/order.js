// Calculations of an order, without Firebase, so they can be tested alone.

import { DEFAULT_SHIPPING_COST } from './shipping.js';
import { totalStock } from './staff.js';

export const PAYMENT_METHODS = ['Paypal', 'Tarjeta Credito', 'Webpay', 'Mercado Pago', 'BitCoins', 'Transferencia'];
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

/** Text of the email for the store */
export function orderEmail(order, customer) {
  const a = order.address ?? {};
  const oneLine = (text) => String(text ?? '').replace(/\s+/g, ' ').trim();
  return {
    subject: `Nuevo pedido ${order.id} por ${pesos(order.totalAmount)}`,
    text: [
      `Pedido: ${order.id}`,
      `Pago: ${order.paymentMethod}`,
      '',
      ...order.items.map((i) => {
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
      `Correo del cliente: ${oneLine(customer) || 'sin correo'}`,
    ].join('\n'),
  };
}
