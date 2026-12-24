import { Badge, Empty, Page, Thumb, formatDate, html, money, pending } from '../ui.js';
import { STATUS, statusOf, stockOf, useOrders, useProducts } from '../data.js';

const LOW_STOCK = 1;

export function Home() {
  const orders = useOrders();
  const products = useProducts();
  const wait = pending(orders, products);
  if (wait) return html`<${Page} title="Inicio">${wait}<//>`;

  const startOf = (days) => { const d = new Date(); d.setHours(0, 0, 0, 0); d.setDate(d.getDate() - days); return d; };
  const sold = orders.data.filter((o) => statusOf(o) !== 'cancelled');
  const since = (days) => sold.filter((o) => o.orderDate?.toDate() >= startOf(days));
  const total = (list) => list.reduce((sum, o) => sum + (o.totalAmount || 0), 0);
  const open = orders.data.filter((o) => ['pending', 'processing'].includes(statusOf(o)));
  const low = products.data.filter((p) => stockOf(p) <= LOW_STOCK).sort((a, b) => stockOf(a) - stockOf(b));

  return html`<${Page} title="Inicio">
    <dl class="figures">
      ${[['Hoy', since(0)], ['Últimos 7 días', since(6)], ['Últimos 30 días', since(29)]].map(([label, list]) => html`<div key=${label}>
        <dt>${label}</dt><dd>${money(total(list))}</dd><small>${list.length} ${list.length === 1 ? 'pedido' : 'pedidos'}</small></div>`)}
    </dl>
    <p class="muted">Suma los pedidos no cancelados, con el envío. Un pedido pendiente puede no estar pagado todavía.</p>
    <div class="columns">
      <section class="panel"><h2>Por atender <a href="#/pedidos">Ver pedidos</a></h2>
        ${open.length === 0 ? html`<${Empty}>No hay pedidos por atender.<//>` : html`<ul class="rows">${open.slice(0, 8).map((o) => html`<li key=${o.path}>
          <span><strong>${o.address?.Name || o.customerEmail || o.id}</strong><small>${formatDate(o.orderDate?.toDate(), true)}</small></span>
          <span>${money(o.totalAmount)}</span><${Badge} type=${statusOf(o)}>${STATUS[statusOf(o)]}<//></li>`)}</ul>`}</section>
      <section class="panel"><h2>Poco stock <a href="#/productos">Ver productos</a></h2>
        ${low.length === 0 ? html`<${Empty}>Todos los productos tienen stock.<//>` : html`<ul class="rows">${low.slice(0, 8).map((p) => html`<li key=${p.id}>
          <${Thumb} src=${p.thumbnail} /><span>${p.title}</span><${Badge} type=${stockOf(p) ? 'pending' : 'cancelled'}>${stockOf(p) ? `Queda ${stockOf(p)}` : 'Agotado'}<//></li>`)}</ul>`}
        ${low.length > 8 && html`<p class="muted">Y ${low.length - 8} más.</p>`}</section>
    </div><//>`;
}
