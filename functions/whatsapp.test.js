import assert from 'node:assert/strict';
import { createHmac } from 'node:crypto';
import { test } from 'node:test';
import { answer, customerId, findCommune, readMessages, validMetaSignature } from './whatsapp.js';

const products = new Map([
  ['1', { title: 'Gato', price: 10000, salePrice: 8000, stock: 3, weight: 300 }],
  ['7', { title: 'Llavero', productType: 'ProductType.variable', productVariations: [{ id: 'a:b', price: 5000, stock: 1, attributeValues: { Color: 'Rojo' } }] }],
]);
const context = { products, settings: { shippingCost: 4000 }, transferInfo: 'Banco X', contactPhone: '56911111111', now: 1e12 };
const base = { phone: '56987654321', userId: 'CL.1', store: { id: '9', phone: '56922222222' }, text: '', button: '', items: [] };
const text = (value) => ({ ...base, type: 'text', text: value });
const button = (value) => ({ ...base, type: 'interactive', button: value });
const order = (...items) => ({ ...base, type: 'order', orderId: 'WA-1', items });
const cat = { productId: '1', variationId: '', quantity: 2 };
const words = (result) => result.replies.map((r) => r.text?.body ?? r.interactive.body.text).join('\n');

/** Sends the messages in order, and returns the last result */
const talk = (messages, ctx = context) => messages.reduce((last, message) => answer(last?.chat, message, ctx), undefined);
const upToConfirm = [order(cat), text('copiapo'), text('Los Carrera 123'), text('Ana Pérez')];

test('a whole order', () => {
  assert.match(words(talk(upToConfirm.slice(0, 1))), /2 x Gato: \$16\.000[\s\S]*comuna/);
  const asked = talk(upToConfirm);
  assert.match(words(asked), /Envío: \$4\.000\n\*Total: \$20\.000\*[\s\S]*Los Carrera 123, Copiapó, Atacama\nTeléfono: 987654321/);
  assert.ok(asked.replies[0].interactive.action.buttons.every((b) => b.reply.title.length <= 20));
  const done = answer(asked.chat, button('confirm:WA-1'), context);
  assert.equal(done.order.total, 20000);
  assert.deepEqual(done.order.address, { City: 'Copiapó', State: 'Atacama', Country: 'Chile', PostalCode: '', Street: 'Los Carrera 123', Name: 'Ana Pérez', PhoneNumber: '987654321' });
  assert.deepEqual([...done.order.stockChanges], [['1', { stock: 1 }]]);
  assert.match(words(done), /WA-1[\s\S]*Banco X[\s\S]*wa\.me\/56911111111/);
  const again = answer(done.chat, button('confirm:WA-1'), context); // Pressed twice
  assert.equal(again.order, undefined);
});

test('price or stock that changed before confirming', () => {
  const { chat } = talk(upToConfirm);
  const change = (fields) => ({ ...context, products: new Map([['1', { ...products.get('1'), ...fields }]]) });
  const dearer = answer(chat, button('confirm:WA-1'), change({ salePrice: 9000 }));
  assert.equal(dearer.order, undefined);
  assert.match(words(dearer), /El precio cambió[\s\S]*\$22\.000/);
  assert.equal(answer(dearer.chat, button('confirm:WA-1'), change({ salePrice: 9000 })).order.total, 22000);
  const sold = answer(chat, button('confirm:WA-1'), change({ stock: 1 }));
  assert.equal(sold.order, undefined);
  assert.match(words(sold), /Gato: quedan 1/);
});

test('carts that cannot be sold', () => {
  assert.match(words(talk([order({ ...cat, quantity: 4 }, { productId: 'x', variationId: '', quantity: 1 })])), /Gato: quedan 3\n• Un producto que ya no está: agotado/);
  assert.match(words(talk([order()])), /no es válido/);
  assert.match(words(talk([order({ productId: '7', variationId: 'a:b', quantity: 1 })])), /Llavero \(Rojo\): \$5\.000/);
});

test('buttons of another cart, changing the address and cancelling', () => {
  const { chat } = talk(upToConfirm);
  assert.equal(answer(chat, button('confirm:WA-0'), context).chat, chat);
  assert.equal(answer(chat, button('address:WA-1'), context).chat.step, 'commune');
  for (const message of [button('cancel:WA-1'), text('Cancelar')]) assert.equal(answer(chat, message, context).chat.step, undefined);
});

test('wrong answers are asked again', () => {
  const { chat } = talk([order(cat)]);
  assert.match(words(answer(chat, text('pedro de'), context)), /San Pedro de Atacama/);
  assert.equal(answer(chat, text('zzz'), context).chat.step, 'commune');
  assert.match(words(answer(chat, { ...base, type: 'image' }, context)), /solo puedo leer texto/);
  const hidden = { ...base, phone: '' }; // Customer with a username
  const named = answer({ ...talk(upToConfirm.slice(0, 3)).chat }, { ...hidden, type: 'text', text: 'Ana Pérez' }, context);
  assert.equal(named.chat.step, 'phone');
  assert.equal(answer(named.chat, { ...hidden, type: 'text', text: '+56 9 8765 4321' }, context).chat.address.PhoneNumber, '987654321');
});

test('the help is sent once per hour', () => {
  const first = answer(undefined, text('hola'), context);
  assert.match(words(first), /wa\.me\/c\/56922222222/);
  assert.equal(answer(first.chat, text('gracias'), { ...context, now: 1e12 + 1000 }).replies.length, 0);
  assert.equal(answer(first.chat, text('hola'), { ...context, now: 1e12 + 4e6 }).replies.length, 1);
});

test('communes', () => {
  assert.equal(findCommune('Ñuñoa, Metropolitana').found.commune, 'Ñuñoa');
  assert.equal(findCommune('constructor').found, undefined);
});

test('notifications of Meta', () => {
  const body = { entry: [{ changes: [
    { field: 'messages', value: { metadata: { display_phone_number: '+56 9 2222 2222', phone_number_id: '9' }, messages: [
      { id: 'a', from_user_id: 'CL.1', type: 'order', order: { product_items: [{ product_retailer_id: '7:a:b', quantity: 1 }] } }] } },
    { field: 'messages', value: { statuses: [{ id: 'b' }] } }] }] };
  const [message, ...rest] = readMessages(body, '9');
  assert.equal(rest.length, 0);
  assert.deepEqual(message.items, [{ productId: '7', variationId: 'a:b', quantity: 1 }]);
  assert.equal(message.store.phone, '56922222222');
  assert.equal(customerId(message), 'wa-CL-1');
  for (const other of ['8', '', undefined]) assert.deepEqual(readMessages(body, other), []); // Number answered by people
  assert.deepEqual(readMessages({}, '9'), []);

  const raw = Buffer.from('{"a":1}');
  const signature = `sha256=${createHmac('sha256', 's').update(raw).digest('hex')}`;
  assert.equal(validMetaSignature(raw, signature, 's'), true);
  for (const [b, sig, secret] of [[raw, signature, 'x'], [Buffer.from('{}'), signature, 's'], [raw, undefined, 's'], [raw, signature, '']]) {
    assert.equal(validMetaSignature(b, sig, secret), false);
  }
});
