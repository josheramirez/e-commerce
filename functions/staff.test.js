import assert from 'node:assert/strict';
import { test } from 'node:test';
import { restock, roleOf } from './staff.js';

test('roles', () => {
  const owner = 'Dueno@tienda.cl';
  assert.equal(roleOf({ email: 'dueno@tienda.cl', email_verified: true }, owner), 'owner');
  assert.equal(roleOf({ email: 'dueno@tienda.cl', email_verified: false }, owner), null); // Anyone can register with that email
  assert.equal(roleOf({ email: 'x@x.cl', email_verified: true, role: 'worker' }, owner), 'worker');
  assert.equal(roleOf({ email: 'x@x.cl', role: 'admin' }, owner), null);
  assert.equal(roleOf({ email: '', email_verified: true }, ''), null);
  assert.equal(roleOf(undefined, owner), null);
});

test('cancelling returns the stock', () => {
  const products = new Map([
    ['a', { stock: 1, productType: 'ProductType.single' }],
    ['b', { productType: 'ProductType.variable', stock: 0, productVariations: [{ id: '1', stock: 0 }, { id: '2', stock: 4 }] }],
  ]);
  const changes = restock([{ productId: 'a', variationId: '', quantity: 2 }, { productId: 'b', variationId: '1', quantity: 1 },
    { productId: 'b', variationId: '2', quantity: 1 }, { productId: 'deleted', variationId: '', quantity: 1 }], products);
  assert.deepEqual(changes.get('a'), { stock: 3 });
  assert.deepEqual(changes.get('b'), { productVariations: [{ id: '1', stock: 1 }, { id: '2', stock: 5 }], stock: 6 });
  assert.equal(changes.size, 2);
});
