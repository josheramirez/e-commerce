import assert from 'node:assert/strict';
import { test } from 'node:test';
import { CHILE, shippingCost } from './shipping.js';

test('list of Chile', () => {
  assert.equal(Object.keys(CHILE).length, 16);
  assert.equal(new Set(Object.values(CHILE).flat()).size, 346); // No commune is repeated
});

test('price of the commune, the region or the general one', () => {
  const settings = { shippingCost: 6000, shippingRegions: { Atacama: 3000 }, shippingCommunes: { 'Copiapó': 0 }, freeShippingFrom: 50000 };
  const cost = (State, City, subtotal = 1000) => shippingCost(settings, { State, City }, subtotal);
  assert.equal(cost('Atacama', 'Copiapó'), 0);
  assert.equal(cost('Atacama', 'Vallenar'), 3000);
  assert.equal(cost('Metropolitana', 'Santiago'), 6000);
  assert.equal(cost('Metropolitana', 'Santiago', 49999), 6000);
  assert.equal(cost('Metropolitana', 'Santiago', 50000), 0);
  assert.equal(shippingCost(undefined, { State: 'Maule', City: 'Talca' }, 1000), 5000);
  assert.equal(shippingCost({ shippingCost: 'x', shippingRegions: { Maule: -1 } }, { State: 'Maule', City: 'Talca' }, 1000), 5000);
});

test('the commune must be of the region', () => {
  for (const address of [undefined, {}, { State: '', City: 'santiago' }, { State: 'Metropolitana', City: 'Copiapó' }, { State: 'constructor', City: 'x' }]) {
    assert.equal(shippingCost({}, address, 1000), null);
  }
});
