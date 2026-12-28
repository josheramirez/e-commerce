// Conversation of an order made from the catalog of WhatsApp or from the cart of the web, without Firebase, so it can be tested alone.
import { createHmac, timingSafeEqual } from 'node:crypto';
import { InvalidOrder, pesos, priceOrder, readLines } from './order.js';
import { CHILE, orderWeight, shippingCost } from './shipping.js';

const HELP_EVERY = 60 * 60 * 1000;
const WAIT = 2 * 60 * 60 * 1000; // After it, what the customer writes isn't the answer to an old question
const MAX_TEXT = 4096; // Of WhatsApp

/** Checks that the notification comes from Meta. `body` is the text exactly as it arrived. */
export function validMetaSignature(body, signature, secret) {
  if (!secret || !body) return false;
  const expected = Buffer.from(`sha256=${createHmac('sha256', secret).update(body).digest('hex')}`);
  const received = Buffer.from(String(signature ?? ''));
  return expected.length === received.length && timingSafeEqual(expected, received);
}

/** Items of the message that the web writes (orderMessage, in WhatsAppUtil.dart), or null if it is any other text */
function webItems(text) {
  const code = text.match(/^C[oó]digo web: *(\S+)/im)?.[1];
  if (!code) return null;
  try {
    return code.split(',').map((line) => {
      const [id, quantity] = line.split('=');
      const [productId, variationId = ''] = id.split(':').map(decodeURIComponent);
      return { productId, variationId, quantity: Number(quantity) };
    });
  } catch {
    return []; // Badly copied: it is answered that the cart isn't valid
  }
}

/**
 * Messages of a notification sent to the number `botPhoneId`, or to `sharedPhoneId`: a number that people answer too,
 * where the bot only takes the orders of the web. The phone is missing if the customer hides it with a username: then there is a userId.
 */
export function readMessages(body, botPhoneId, sharedPhoneId = '') {
  const numbers = [botPhoneId, sharedPhoneId].filter(Boolean);
  return (body?.entry ?? []).flatMap((entry) => entry.changes ?? []).filter((change) => change.field === 'messages' && numbers.includes(change.value?.metadata?.phone_number_id))
    .flatMap(({ value }) => (value?.messages ?? []).filter((m) => m.id && (m.from || m.from_user_id)).map((m) => {
      const web = webItems(m.text?.body ?? '');
      return {
        id: m.id,
        phone: m.from ?? '',
        userId: m.from_user_id ?? '',
        store: { id: value.metadata?.phone_number_id, phone: String(value.metadata?.display_phone_number ?? '').replace(/\D/g, '') },
        shared: value.metadata.phone_number_id !== botPhoneId,
        type: web ? 'order' : m.type,
        text: m.text?.body?.trim() ?? '',
        button: m.interactive?.button_reply?.id ?? '',
        // The ids are the ones of catalogId (catalog.js)
        items: web ?? (m.order?.product_items ?? []).map((item) => {
          const [productId, ...variation] = String(item.product_retailer_id).split(':');
          return { productId, variationId: variation.join(':'), quantity: Number(item.quantity) };
        }),
      };
    }));
}

/** Who is writing, as an id of Firestore */
export const customerId = (message) => `wa-${(message.phone || message.userId).replace(/[^\w-]/g, '-')}`;

const plain = (text) => text.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
const COMMUNES = Object.entries(CHILE).flatMap(([region, communes]) => communes.map((commune) => ({ region, commune, key: plain(commune) })));

/** The commune that somebody wrote ("copiapo", "Copiapó, Atacama"), or the ones with a similar name */
export function findCommune(text) {
  const keys = [plain(text), plain(text.split(',')[0])];
  const found = COMMUNES.find((c) => keys.includes(c.key));
  return { found, similar: found || keys[1].length < 3 ? [] : COMMUNES.filter((c) => c.key.includes(keys[1])).slice(0, 5).map((c) => c.commune) };
}

const say = (text) => ({ type: 'text', text: { body: text.slice(0, MAX_TEXT) } });
const ask = (text, buttons) => ({
  type: 'interactive',
  interactive: {
    type: 'button',
    body: { text: text.slice(0, 1024) },
    action: { buttons: buttons.map(([id, title]) => ({ type: 'reply', reply: { id, title } })) },
  },
});

const ASK_COMMUNE = '¿A qué *comuna* lo enviamos?\n\nPuedes escribir *cancelar* en cualquier momento.';
const short = (text) => String(text ?? '').replace(/\s+/g, ' ').trim().slice(0, 60);

/**
 * Answers a message. `chat` is what was saved of the conversation, and `products` a Map of id -> data with the ones of the cart.
 * Returns the new chat, the answers, and the order to save if the customer confirmed it.
 */
export function answer(chat, message, context) {
  const now = context.now ?? Date.now();
  const result = reply(chat, message, { ...context, now });
  if (result.chat?.step && result.chat !== chat) result.chat = { ...result.chat, at: now, storeId: message.store.id };
  return result;
}

function reply(chat, message, { products, settings, transferInfo = '', contactPhone = '', now }) {
  const end = (...replies) => ({ chat: { helpedAt: chat?.helpedAt ?? 0 }, replies });
  const price = (lines, address) => priceOrder(lines, products, (subtotal, items) =>
    (address ? shippingCost(settings, address, subtotal, orderWeight(settings, items)) : 0));
  const noStock = (order) => end(say(['No tenemos stock suficiente de:', ...order.current.filter((l) => l.stock < l.quantity).map((l) =>
    `• ${short(products.get(l.productId)?.title) || 'Un producto que ya no está'}: ${l.stock ? `quedan ${l.stock}` : 'agotado'}`),
  '', 'Envía un carrito nuevo, por favor.'].join('\n')));
  const confirm = (state, notice = '') => {
    const order = price(state.lines, state.address);
    if (!order.enoughStock) return noStock(order);
    const a = state.address;
    return {
      chat: { ...state, step: 'confirm', total: order.total },
      replies: [ask([
        ...(notice ? [notice, ''] : []),
        `Productos: ${pesos(order.subtotal)}`, `Envío: ${order.shippingCost ? pesos(order.shippingCost) : 'gratis'}`, `*Total: ${pesos(order.total)}*`, '',
        `Recibe: ${a.Name}`, `Dirección: ${a.Street}, ${a.City}, ${a.State}`, `Teléfono: ${a.PhoneNumber}`, 'Pago: transferencia, dentro de 24 horas', '', '¿Confirmas el pedido?',
      ].join('\n'), [[`confirm:${state.orderId}`, 'Confirmar'], [`address:${state.orderId}`, 'Cambiar dirección'], [`cancel:${state.orderId}`, 'Cancelar']])],
    };
  };

  if (message.type === 'order') {
    let lines;
    try {
      lines = readLines(message.items);
    } catch (e) {
      if (e instanceof InvalidOrder) return end(say(e.message));
      throw e;
    }
    const order = price(lines);
    if (!order.enoughStock) return noStock(order);
    return {
      chat: { helpedAt: chat?.helpedAt ?? 0, step: 'commune', lines, orderId: message.orderId, address: {} },
      replies: [
        say(['¡Gracias! Este es tu pedido:', '', ...order.items.map((i) => {
          const options = Object.values(i.selectedVariation ?? {}).join(', ');
          return `• ${i.quantity} x ${short(i.title)}${options ? ` (${short(options)})` : ''}: ${pesos(i.price * i.quantity)}`;
        }), '', `*Productos: ${pesos(order.subtotal)}*, más el envío`].join('\n')),
        say(ASK_COMMUNE),
      ],
    };
  }

  if (message.button) {
    const [action, orderId] = message.button.split(':');
    if (chat?.step !== 'confirm' || chat.orderId !== orderId) {
      return { chat, replies: [say('Ese pedido ya fue confirmado, cancelado o reemplazado. Para comprar de nuevo, envía un carrito nuevo.')] };
    }
    if (action === 'cancel') return end(say('Pedido cancelado. No se hizo ningún cobro.'));
    if (action === 'address') return { chat: { ...chat, step: 'commune', address: {} }, replies: [say(ASK_COMMUNE)] };
    const order = price(chat.lines, chat.address);
    if (!order.enoughStock) return noStock(order);
    if (order.total !== chat.total) return confirm(chat, 'El precio cambió. Revisa el total nuevo:');
    return {
      ...end(say([
        `¡Pedido *${chat.orderId}* recibido! Total: *${pesos(order.total)}*`, '',
        transferInfo ? `Datos para la transferencia:\n${transferInfo}` : 'Te escribiremos con los datos para la transferencia.',
        '', 'Tienes *24 horas* para transferir. Si no recibimos el pago, el pedido se cancela.',
        ...(message.shared || contactPhone ? ['', `Envía el comprobante ${message.shared ? 'en este chat' : `a https://wa.me/${contactPhone}`} para que despachemos tu pedido.`] : []),
      ].join('\n'))),
      order: { ...order, id: chat.orderId, address: chat.address },
    };
  }

  if (!chat?.step || chat.storeId !== message.store.id || now - (chat.at ?? 0) > WAIT) {
    if (message.shared) return { chat, replies: [] }; // A person answers it
    if (now - (chat?.helpedAt ?? 0) < HELP_EVERY) return { chat, replies: [] }; // It would answer to each "gracias"
    return {
      chat: { ...chat, helpedAt: now },
      replies: [say([
        '¡Hola! Soy el asistente de pedidos de La Copiachina.', '', `Para comprar, abre el catálogo, arma tu carrito y envíalo: https://wa.me/c/${message.store.phone}`,
        ...(contactPhone ? ['', `Para hablar con una persona o enviar un comprobante: https://wa.me/${contactPhone}`] : []),
      ].join('\n'))],
    };
  }

  const text = message.text.replace(/\s+/g, ' ');
  if (plain(text) === 'cancelar') return end(say('Pedido cancelado. No se hizo ningún cobro.'));
  const again = (reply) => ({ chat, replies: [say(reply)] });
  if (message.type !== 'text') return again('Por ahora solo puedo leer texto. Responde escribiendo, por favor.');
  const save = (step, fields, question) => {
    const state = { ...chat, step, address: { ...chat.address, ...fields } };
    return step === 'confirm' ? confirm(state) : { chat: state, replies: [say(question)] };
  };

  if (chat.step === 'commune') {
    const { found, similar } = findCommune(text);
    if (!found) return again(similar.length ? `¿Cuál es? Escribe el nombre completo: ${similar.join(', ')}.` : 'No encontré esa comuna. Revisa cómo está escrita e inténtalo de nuevo.');
    return save('street', { City: found.commune, State: found.region, Country: 'Chile', PostalCode: '' }, `${found.commune}, ${found.region}. ¿Cuál es la *calle y número*? Agrega el departamento si corresponde.`);
  }
  if (chat.step === 'street') {
    if (text.length < 5 || text.length > 200) return again('Escribe la calle y el número, por favor.');
    return save('name', { Street: text }, '¿Cuál es el *nombre y apellido* de quien recibe?');
  }
  if (chat.step === 'name') {
    if (text.length < 3 || text.length > 80) return again('Escribe el nombre y apellido, por favor.');
    // Chilean numbers are saved without the country code, like the ones of the app
    if (message.phone) return save('confirm', { Name: text, PhoneNumber: message.phone.replace(/^56(?=\d{9}$)/, '') });
    return save('phone', { Name: text }, '¿Cuál es el *teléfono* de contacto?');
  }
  if (chat.step === 'phone') {
    const digits = text.replace(/\D/g, '').replace(/^56(?=\d{9}$)/, '');
    if (digits.length < 9 || digits.length > 15) return again('Escribe el teléfono con sus 9 números, por favor.');
    return save('confirm', { PhoneNumber: digits });
  }
  return again('Usa los botones del mensaje anterior para confirmar o cancelar el pedido.');
}

/** Sends an answer with the API of WhatsApp */
export async function send(token, message, reply) {
  const response = await fetch(`https://graph.facebook.com/v27.0/${encodeURIComponent(message.store.id)}/messages`, {
    method: 'POST',
    headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
    body: JSON.stringify({ messaging_product: 'whatsapp', recipient_type: 'individual', ...(message.phone ? { to: message.phone } : { recipient: message.userId }), ...reply }),
    signal: AbortSignal.timeout(10000),
  });
  if (!response.ok) throw new Error(`WhatsApp ${response.status}: ${(await response.text()).slice(0, 300)}`);
}
