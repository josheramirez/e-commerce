import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { test } from 'node:test';
import { attemptKey, paymentRequest, paymentStatus, validSignature } from './payment.js';

const order = { id: '1798086051000', totalAmount: 24300, shippingCost: 4300, items: [{ title: 'Dado', price: 10000, quantity: 2 }] };

test('request with the total of the order', () => {
  const body = paymentRequest(order, 'ana@example.com');
  assert.equal(body.total_amount, '24300');
  assert.equal(body.external_reference, order.id);
  assert.deepEqual(body.items, [{ title: 'Dado', unit_price: '10000', quantity: 2 }, { title: 'Envío', unit_price: '4300', quantity: 1 }]);
  // Prices with decimals: the detail doesn't add up, so only the total is sent
  assert.equal(paymentRequest({ ...order, totalAmount: 24301 }, 'a@b.cl').items, undefined);
});

test('only the full payment of this order counts as paid', () => {
  const paid = { status: 'processed', external_reference: order.id, currency: 'CLP', total_paid_amount: '24300' };
  assert.equal(paymentStatus(paid, order), 'paid');
  assert.equal(paymentStatus({ ...paid, total_paid_amount: '24299' }, order), null);
  assert.equal(paymentStatus({ ...paid, external_reference: 'other' }, order), null);
  assert.equal(paymentStatus({ ...paid, currency: 'ARS' }, order), null);
  assert.deepEqual(['created', 'processing', 'failed', 'canceled', 'refunded', 'new'].map((status) => paymentStatus({ status }, order)),
    ['waiting', 'pending', 'rejected', 'expired', 'refunded', null]);
});

test('signature of the notifications', () => {
  const v1 = createHmac('sha256', 'key').update('id:ord01abc;request-id:r1;ts:1742505638683;').digest('hex');
  const message = { signature: `ts=1742505638683,v1=${v1}`, requestId: 'r1', dataId: 'ORD01ABC', secret: 'key' };
  assert.equal(validSignature(message), true);
  for (const change of [{ dataId: 'ORD02' }, { requestId: 'r2' }, { secret: 'other' }, { secret: '' }, { signature: '' }, { signature: `ts=1,v1=${v1}` }, { signature: 'ts=1,v1=a' }]) {
    assert.equal(validSignature({ ...message, ...change }), false);
  }
});

test('key of an attempt', () => {
  assert.match(attemptKey('u', 'o', 1), /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-8[0-9a-f]{3}-[0-9a-f]{12}$/);
  assert.equal(attemptKey('u', 'o', 1), attemptKey('u', 'o', 1));
  assert.notEqual(attemptKey('u', 'o', 1), attemptKey('u', 'o', 2));
});
