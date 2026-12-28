// Messages of WhatsApp for the customer, written from the order. The person of the store presses send.
import { formatDate, money } from './ui.js';

/** Chilean numbers are saved without the country code */
export function whatsapp(phone, text = '') {
  const digits = String(phone ?? '').replace(/\D/g, '');
  if (digits.length < 9) return null;
  return `https://wa.me/${digits.length === 9 ? `56${digits}` : digits}${text && `?text=${encodeURIComponent(text)}`}`;
}

/** List of [name, text] */
export function orderMessages(order, transferInfo = '') {
  const name = String(order.address?.Name ?? '').trim().split(/\s+/)[0];
  const hello = `Hola${name && ` ${name}`}, `;
  const id = `*${order.id}*`;
  const total = `*${money(order.totalAmount)}*`;
  const date = order.deliveryDate?.toDate();
  const transfer = order.paymentMethod === 'Transferencia'
    ? ['', `Tienes 24 horas para transferir${transferInfo ? ' a:' : '. Te enviaremos los datos por aquí.'}`, ...(transferInfo ? [transferInfo] : []), '', 'Envíanos el comprobante por aquí para que despachemos tu pedido.']
    : [];
  return [
    ['Pedido recibido', [`${hello}recibimos tu pedido ${id} en La Copiachina por ${total}.`, ...transfer]],
    ['Pago confirmado', [`${hello}confirmamos el pago de tu pedido ${id} por ${total}. ¡Gracias!`, 'Te avisaremos por aquí cuando lo enviemos.']],
    ['Pedido enviado', [`${hello}tu pedido ${id} va en camino.`, ...(date ? [`Fecha estimada de entrega: ${formatDate(date)}.`] : []), '¡Gracias por comprar en La Copiachina!']],
  ].map(([label, lines]) => [label, lines.join('\n')]);
}
