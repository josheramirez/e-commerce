import { callServer } from '../firebase.js';
import { Badge, Dialog, Empty, Field, Page, Select, Thumb, confirmDialog, formatDate, html, matches, money, pending, useAction, useState } from '../ui.js';
import { PAYMENT, STATUS, paymentOf, statusOf, useOrders, useStaffSettings } from '../data.js';
import { orderMessages, whatsapp } from '../messages.js';

// Until notifyOrder and notifyStatus are published (functions/index.js)
const SENDS_EMAILS = false;

const PERIODS = [['30', 'Últimos 30 días'], ['90', 'Últimos 90 días'], ['365', 'Último año'], ['3650', 'Todos']];

export const OrderTable = ({ orders, onOpen }) => html`<div class="table"><table>
  <thead><tr><th>Pedido</th><th>Cliente</th><th>Fecha</th><th class="num">Total</th><th>Estado</th></tr></thead>
  <tbody>${orders.map((o) => html`<tr key=${o.path}>
    <td><button class="link" onClick=${() => onOpen(o)}>${o.id}</button></td>
    <td>${o.address?.Name || '—'}<small>${o.customerEmail}</small></td>
    <td class="date">${formatDate(o.orderDate?.toDate(), true)}</td><td class="num">${money(o.totalAmount)}${paymentOf(o) && html`<small>${PAYMENT[paymentOf(o)]}</small>`}</td>
    <td><${Badge} type=${statusOf(o)}>${STATUS[statusOf(o)]}<//></td></tr>`)}</tbody></table></div>`;

export function Orders() {
  const [days, setDays] = useState('90');
  const [status, setStatus] = useState('');
  const [search, setSearch] = useState('');
  const [open, setOpen] = useState(null);
  const orders = useOrders(Number(days));
  const wait = pending(orders);
  const all = orders.data ?? [];
  const shown = all.filter((o) => (!status || statusOf(o) === status)
    && matches(search, o.id, o.customerEmail, o.address?.Name, o.address?.PhoneNumber, ...(o.items ?? []).map((i) => i.title)));

  return html`<${Page} title="Pedidos" actions=${html`<${Select} aria-label="Período" value=${days} onChange=${setDays} options=${PERIODS} />`}>
    <div class="filters"><input type="search" placeholder="Buscar por número, cliente o producto" aria-label="Buscar pedidos" value=${search} onInput=${(e) => setSearch(e.target.value)} />
      <div class="chips">${[['', 'Todos'], ...Object.entries(STATUS)].map(([id, label]) => html`<button key=${id} aria-pressed=${status === id} onClick=${() => setStatus(id)}>
        ${label} <small>${id ? all.filter((o) => statusOf(o) === id).length : all.length}</small></button>`)}</div></div>
    ${wait ?? (shown.length ? html`<${OrderTable} orders=${shown} onOpen=${(o) => setOpen(o.path)} />` : html`<${Empty}>${all.length ? 'Ningún pedido coincide con la búsqueda.' : 'No hay pedidos en este período.'}<//>`)}
    ${open && all.some((o) => o.path === open) && html`<${OrderDialog} order=${all.find((o) => o.path === open)} onClose=${() => setOpen(null)} />`}
  <//>`;
}

const dateInput = (date) => (date ? new Date(date.getTime() - date.getTimezoneOffset() * 60000).toISOString().slice(0, 10) : '');

export function OrderDialog({ order, onClose }) {
  const saved = { status: statusOf(order), date: dateInput(order.deliveryDate?.toDate()) };
  const [status, setStatus] = useState(saved.status);
  const [date, setDate] = useState(saved.date);
  const [busy, run] = useAction();
  const cancelled = saved.status === 'cancelled';
  const dirty = !cancelled && (status !== saved.status || date !== saved.date);
  const address = order.address ?? {};
  const phone = address.PhoneNumber ?? address.PhoneNumbe;
  const link = whatsapp(phone);
  const transfer = useStaffSettings();
  const transferInfo = transfer.data?.find((s) => s.id === 'transfer')?.info ?? '';

  const save = async (e) => {
    e.preventDefault();
    if (status === 'cancelled' && !await confirmDialog('Cancelar pedido', 'Los productos vuelven al stock y no se puede deshacer.', 'Cancelar pedido')) return;
    // At noon, so the day is the same in any time zone of Chile
    const done = await run(() => callServer('updateOrder', {
      userId: order.path.split('/')[1], orderId: order.id, status, deliveryDate: date ? new Date(`${date}T12:00:00`).toISOString() : null,
    }), 'Pedido actualizado');
    if (done) onClose();
  };

  return html`<${Dialog} title=${`Pedido ${order.id}`} onClose=${onClose} dirty=${dirty} wide>
    <form onSubmit=${save}><div class="body">
      <p class="muted">${formatDate(order.orderDate?.toDate(), true)} · ${order.paymentMethod}${paymentOf(order) && html` · <strong>${PAYMENT[paymentOf(order)]}</strong>`}</p>
      ${order.payment?.id && html`<p class="muted">Pago ${order.payment.id}${order.payment.paidAt && `, recibido el ${formatDate(order.payment.paidAt.toDate(), true)}`}</p>`}
      <ul class="rows">${(order.items ?? []).map((item, i) => html`<li key=${i}><${Thumb} src=${item.image} />
        <span>${item.title}<small>${Object.entries(item.selectedVariation ?? {}).map(([k, v]) => `${k}: ${v}`).join(', ')}</small></span>
        <span>${item.quantity} × ${money(item.price)}</span><strong>${money(item.quantity * item.price)}</strong></li>`)}</ul>
      <dl class="totals">${order.shippingCost != null && html`<div><dt>Envío${order.weight > 0 && ` (${(order.weight / 1000).toLocaleString('es-CL')} kg)`}</dt><dd>${money(order.shippingCost)}</dd></div>`}
        <div><dt>Total</dt><dd><strong>${money(order.totalAmount)}</strong></dd></div></dl>
      <section><h3>Enviar a</h3><p><strong>${address.Name}</strong><br />
        ${[address.Street, address.City ?? address.city, address.State, address.PostalCode, address.Country].filter(Boolean).join(', ')}<br />
        ${phone}${link && html` · <a href=${link} target="_blank" rel="noreferrer">WhatsApp</a>`}
        ${order.customerEmail && html`<br /><a href=${`mailto:${order.customerEmail}`}>${order.customerEmail}</a>`}</p></section>
      ${link && !cancelled && html`<section class="no-print"><h3>Avisar por WhatsApp</h3>
        <div class="chips">${orderMessages(order, transferInfo).map(([label, text]) => html`<a key=${label} href=${whatsapp(phone, text)} target="_blank" rel="noreferrer" title=${text}>${label}</a>`)}</div>
        <p class="muted">Abre el chat con el mensaje escrito; solo falta enviarlo.${(transfer.data || transfer.error) && !transferInfo && order.paymentMethod === 'Transferencia' && ' Faltan los datos de transferencia: el dueño los agrega en Ajustes.'}</p></section>`}
      ${saved.status === 'pending' && order.payBefore && html`<p class="muted no-print">Plazo para pagar: ${formatDate(order.payBefore.toDate(), true)}. Si recibiste el pago, cámbialo a “En preparación”: si sigue pendiente, se cancela solo un día después del plazo.</p>`}
      ${cancelled ? html`<p><${Badge} type="cancelled">Cancelado<//> ${order.cancelReason === 'unpaid' && 'No se recibió el pago a tiempo. '}Los productos volvieron al stock.${paymentOf(order) === 'paid' && ' El cliente ya pagó: devuelve el dinero desde tu cuenta de Mercado Pago.'}</p>` : html`<div class="grid no-print">
        <${Field} label="Estado" hint=${SENDS_EMAILS && order.customerEmail ? 'El cliente recibe un correo cuando cambia' : undefined}><${Select} value=${status} onChange=${setStatus} options=${Object.entries(STATUS)} /><//>
        <${Field} label="Fecha de entrega" hint="El cliente la ve en Mis Pedidos"><input type="date" value=${date} onInput=${(e) => setDate(e.target.value)} /><//></div>`}
      ${order.updatedBy && html`<p class="muted no-print">Último cambio: ${order.updatedBy}, ${formatDate(order.updatedAt?.toDate(), true)}</p>`}
    </div><footer class="no-print"><button type="button" onClick=${() => print()}>Imprimir</button>
      ${!cancelled && html`<button class="primary" disabled=${busy || !dirty}>${busy ? 'Guardando…' : 'Guardar'}</button>`}</footer></form><//>`;
}
