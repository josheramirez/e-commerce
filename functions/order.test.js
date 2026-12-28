import assert from 'node:assert/strict';
import { test } from 'node:test';
import { InvalidOrder, orderEmail, payBefore, priceOrder, readEmail, readLines, receivedEmail, statusEmail } from './order.js';

const products = new Map([
  ['a', { title: 'Reloj', price: 10000, salePrice: 8000, stock: 3, productType: 'ProductType.single' }],
  ['b', { title: 'Polera', price: 1, stock: 9, productType: 'ProductType.variable', productVariations: [
    { id: '1', price: 5000, salePrice: 0, stock: 2, attributeValues: { Talla: 'M' } },
    { id: '2', price: 6000, stock: 1, attributeValues: { Talla: 'L' } }] }],
]);

test('uses the stored price and discounts the stock', () => {
  const lines = readLines([{ productId: 'a', quantity: 2, price: 1 }, { productId: 'b', variationId: '1', quantity: 1 }, { productId: 'b', variationId: '2', quantity: 1 }]);
  const order = priceOrder(lines, products);
  assert.equal(order.total, 16000 + 5000 + 6000 + 5000);
  assert.deepEqual(order.stockChanges.get('a'), { stock: 1 });
  assert.deepEqual(order.stockChanges.get('b').productVariations.map((v) => v.stock), [1, 0]);
});

test('repeated lines are joined, so they cannot pass the stock', () => {
  const order = priceOrder(readLines([{ productId: 'a', quantity: 2 }, { productId: 'a', quantity: 2 }]), products);
  assert.equal(order.enoughStock, false);
  assert.equal(order.current[0].stock, 3);
});

test('without variation, unknown variation or deleted product there is no stock', () => {
  for (const line of [{ productId: 'b' }, { productId: 'b', variationId: '9' }, { productId: 'a', variationId: '1' }, { productId: 'x' }]) {
    assert.equal(priceOrder(readLines([{ ...line, quantity: 1 }]), products).enoughStock, false);
  }
});

test('wrong carts are rejected', () => {
  for (const items of [null, [], [{ productId: 'a', quantity: -1 }], [{ productId: 'a', quantity: 1.5 }], [{ productId: 'a/b', quantity: 1 }], [{ productId: 'a', quantity: 100 }]]) {
    assert.throws(() => readLines(items), InvalidOrder);
  }
});

test('email', () => {
  const { subject, text } = orderEmail({ id: '7', totalAmount: 21000, subtotal: 16000, shippingCost: 5000, paymentMethod: 'Webpay', address: { Name: 'Ana', City: 'Copiapó' }, items: [{ quantity: 2, title: 'Reloj', price: 8000 }] }, 'ana@example.com');
  assert.equal(subject, 'Nuevo pedido 7 por $21.000');
  assert.match(text, /2 x Reloj {2}\$16\.000/);
});

test('only the transfers have a limit to pay', () => {
  assert.deepEqual(payBefore('Transferencia', 0), new Date(24 * 3600 * 1000));
  assert.equal(payBefore('Mercado Pago', 0), null);
});

test('email of a visitor', () => {
  assert.equal(readEmail(' Ana@Example.com '), 'ana@example.com');
  for (const email of [undefined, 5, '', 'ana', 'a@b', 'a@b.cl, c@d.cl', 'a@b.cl\nBcc: x@y.cl', `${'a'.repeat(300)}@b.cl`]) assert.equal(readEmail(email), null);
});

test('emails for the customer', () => {
  const order = { id: '7', status: 'OrderStatus.pending', totalAmount: 21000, subtotal: 16000, shippingCost: 5000, paymentMethod: 'Transferencia', address: { Name: 'Ana' }, items: [{ quantity: 2, title: 'Reloj', price: 8000 }] };
  assert.match(receivedEmail(order, 'Banco X\n123').text, /24 horas para transferir \$21\.000 a:\n\nBanco X\n123/);
  assert.match(receivedEmail(order).text, /Te enviaremos los datos/);
  assert.doesNotMatch(receivedEmail({ ...order, paymentMethod: 'Mercado Pago' }, 'Banco X').text, /Banco X/);
  assert.equal(statusEmail(order, order), null);
  assert.equal(statusEmail(order, { status: 'OrderStatus.processing' }), null);
  assert.match(statusEmail({ ...order, status: 'OrderStatus.shipped', deliveryDate: { toDate: () => new Date('2026-12-30T15:00:00Z') } }, order).text, /30 de diciembre/);
  assert.match(statusEmail({ ...order, status: 'OrderStatus.cancelled', cancelReason: 'unpaid' }, order).text, /no recibimos el pago/);
});
