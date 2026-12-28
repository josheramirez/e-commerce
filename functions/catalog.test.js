import assert from 'node:assert/strict';
import { test } from 'node:test';
import { catalogCsv, jpgSource, jpgUrl } from './catalog.js';
import { photoPath } from './photo.js';

const photo = (name) => `https://firebasestorage.googleapis.com/v0/b/b/o/${encodeURIComponent(`Products/Images/${name}`)}?alt=media&token=1`;
const single = { productType: 'ProductType.single', title: 'Gato', description: 'Dice "hola", y\nsaluda', price: 10000, salePrice: 0, stock: 2, thumbnail: photo('a.webp'), brand: { name: 'China' } };
const lines = (...products) => catalogCsv(products).trimEnd().split('\n').slice(1);

test('product without variations', () => {
  assert.deepEqual(lines(['1', single]), [
    '1,Gato,"Dice ""hola"", y saluda",in stock,new,10000 CLP,,https://lacopiachina.web.app/?product=1,https://lacopiachina.web.app/photos/jpg/Products/Images/a.webp.jpg,,China,,,',
  ]);
});

test('sale price and stock', () => {
  assert.match(lines(['1', { ...single, salePrice: 8000, stock: 0 }])[0], /,out of stock,new,10000 CLP,8000 CLP,/);
  // The store charges the sale price even if it is higher
  assert.match(lines(['1', { ...single, salePrice: 12000 }])[0], /,new,12000 CLP,,/);
});

test('each variation is a row of the same group', () => {
  const [red, big, ...rest] = lines(['7', {
    ...single, productType: 'ProductType.variable', price: 0,
    productVariations: [
      { id: '1', price: 500, stock: 1, image: photo('b.webp'), attributeValues: { Color: 'Rojo' } },
      { id: '2', price: 900, stock: 0, attributeValues: { Modelo: 'A: 1, 2' } },
      { id: '1', price: 700, stock: 5, attributeValues: { Modelo: 'Repetido' } },
      { id: '3', price: 0, stock: 5, attributeValues: { Modelo: 'B' } },
    ],
  }]);
  assert.match(red, /^7:1,Gato - Rojo,.*,in stock,new,500 CLP,.*b\.webp\.jpg,.*a\.webp\.jpg,China,7,Rojo,$/);
  assert.match(big, /^7:2,"Gato - A: 1, 2",.*,out of stock,new,900 CLP,.*,China,7,,Modelo:A 1 2$/);
  assert.equal(rest.length, 0); // Repeated id, and without price
});

test('products that Meta would reject are left out', () => {
  assert.deepEqual(lines(['1', { ...single, price: 0 }], ['2', { ...single, thumbnail: '' }], ['3', { ...single, title: ' ' }]), []);
});

test('the address of a JPG gives back its photo', () => {
  const path = new URL(jpgUrl(photo('café 100%.webp'))).pathname;
  assert.equal(photoPath(jpgSource(path)), 'Products/Images/café 100%.webp');
  assert.equal(jpgUrl('https://example.com/a.png'), '');
  assert.equal(jpgSource('/photos/Products/a.webp'), null);
  assert.equal(photoPath(jpgSource('/photos/jpg/User/a.png.jpg')), null); // Photos of profiles
});
