import assert from 'node:assert/strict';
import { test } from 'node:test';
import { CHILE, orderWeight, shippingCost } from './shipping.js';

test('list of Chile', () => {
  assert.equal(Object.keys(CHILE).length, 16);
  assert.equal(new Set(Object.values(CHILE).flat()).size, 346); // No commune is repeated
});

test('price of the commune, the region or the general one', () => {
  const settings = { shippingCost: 6000, shippingRegions: { Atacama: 3000 }, shippingCommunes: { 'Copiapó': 0 }, freeShippingFrom: 50000 };
  const cost = (State, City, subtotal = 1000) => shippingCost(settings, { State, City }, subtotal, 300);
  assert.equal(cost('Atacama', 'Copiapó'), 0);
  assert.equal(cost('Atacama', 'Vallenar'), 3000);
  assert.equal(cost('Metropolitana', 'Santiago'), 6000);
  assert.equal(cost('Metropolitana', 'Santiago', 49999), 6000);
  assert.equal(cost('Metropolitana', 'Santiago', 50000), 0);
  assert.equal(shippingCost(undefined, { State: 'Maule', City: 'Talca' }, 1000, 300), 5000);
  assert.equal(shippingCost({ shippingCost: 'x', shippingRegions: { Maule: -1 } }, { State: 'Maule', City: 'Talca' }, 1000, 300), 5000);
});

test('the commune must be of the region', () => {
  for (const address of [undefined, {}, { State: '', City: 'santiago' }, { State: 'Metropolitana', City: 'Copiapó' }, { State: 'constructor', City: 'x' }]) {
    assert.equal(shippingCost({}, address, 1000, 300), null);
  }
});

test('price by weight', () => {
  const settings = { shippingTiers: [
    { upTo: 3000, cost: 5600, regions: { Atacama: 4200 }, communes: {} },
    { upTo: 500, cost: 4300, regions: { Atacama: 3100 }, communes: { 'Copiapó': 2000 } },
  ] };
  const cost = (State, City, weight) => shippingCost(settings, { State, City }, 1000, weight);
  assert.equal(cost('Maule', 'Talca', 300), 4300);
  assert.equal(cost('Maule', 'Talca', 500), 4300);
  assert.equal(cost('Maule', 'Talca', 501), 5600);
  assert.equal(cost('Atacama', 'Copiapó', 500), 2000);
  assert.equal(cost('Atacama', 'Copiapó', 600), 4200); // This tier has no price for the commune
  assert.equal(cost('Maule', 'Talca', 3000), 5600);
  assert.equal(cost('Maule', 'Talca', 3300), 5600 + 4300); // Two packages
  assert.equal(cost('Maule', 'Talca', 6000), 5600 * 2);
});

test('weight of the order', () => {
  assert.equal(orderWeight({}, [{ quantity: 2 }, { weight: 1200, quantity: 1 }]), 1800);
  assert.equal(orderWeight({ defaultWeight: 250 }, [{ weight: 0, quantity: 2 }]), 500);
});
