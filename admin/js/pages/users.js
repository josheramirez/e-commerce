import { collection, doc, getDocs, orderBy, query, updateDoc } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-firestore.js';
import { callServer, db, errorText, useLive } from '../firebase.js';
import { Badge, Dialog, Empty, Field, Page, Text, confirmDialog, formatDate, html, matches, pending, useAction, useEffect, useState } from '../ui.js';
import { OrderDialog, OrderTable } from './orders.js';

const fullName = (user) => [user.firstName, user.lastName].filter(Boolean).join(' ') || 'Sin nombre';

export function Users({ role }) {
  const users = useLive('Users', () => collection(db, 'Users'));
  const [search, setSearch] = useState('');
  const [open, setOpen] = useState(null);
  const [limit, setLimit] = useState(50);
  const wait = pending(users);
  const shown = (users.data ?? []).filter((u) => matches(search, fullName(u), u.email, u.phoneNumber, u.username))
    .sort((a, b) => fullName(a).localeCompare(fullName(b), 'es'));
  return html`<${Page} title="Clientes">
    <div class="filters"><input type="search" placeholder="Buscar por nombre, correo o teléfono" aria-label="Buscar clientes" value=${search} onInput=${(e) => { setSearch(e.target.value); setLimit(50); }} /></div>
    ${wait ?? (shown.length ? html`<div class="table"><table><thead><tr><th>Cliente</th><th>Correo</th><th>Teléfono</th></tr></thead>
      <tbody>${shown.slice(0, limit).map((u) => html`<tr key=${u.id}><td><button class="link" onClick=${() => setOpen(u)}>${fullName(u)}</button></td><td>${u.email}</td><td>${u.phoneNumber}</td></tr>`)}</tbody></table></div>`
    : html`<${Empty}>${users.data.length ? 'Ningún cliente coincide con la búsqueda.' : 'Todavía no hay clientes registrados.'}<//>`)}
    ${shown.length > limit && html`<p class="more"><button onClick=${() => setLimit(limit + 50)}>Mostrar más</button></p>`}
    ${open && html`<${UserDialog} key=${open.id} user=${open} role=${role} onClose=${() => setOpen(null)} />`}<//>`;
}

function UserDialog({ user, role, onClose }) {
  const [initial] = useState({ firstName: user.firstName ?? '', lastName: user.lastName ?? '', phoneNumber: user.phoneNumber ?? '' });
  const [form, setForm] = useState(initial);
  const [account, setAccount] = useState(null);
  const [info, setInfo] = useState(null);
  const [order, setOrder] = useState(null);
  const [busy, run] = useAction();
  const set = (key) => (value) => setForm((f) => ({ ...f, [key]: value }));
  const load = async () => {
    const [orders, addresses] = await Promise.all([
      getDocs(query(collection(db, 'Users', user.id, 'Orders'), orderBy('orderDate', 'desc'))), getDocs(collection(db, 'Users', user.id, 'Addresses'))]);
    const read = (snapshot) => snapshot.docs.map((d) => ({ ...d.data(), id: d.id, path: d.ref.path }));
    setInfo({ orders: read(orders), addresses: read(addresses) });
  };
  useEffect(() => {
    load().catch((e) => setInfo({ error: errorText(e) }));
    callServer('manageUser', { userId: user.id }).then(setAccount).catch((e) => setAccount({ error: errorText(e) }));
  }, []);

  const save = async (e) => {
    e.preventDefault();
    const data = Object.fromEntries(Object.entries(form).map(([k, v]) => [k, v.trim()]));
    const done = await run(async () => {
      if (!data.firstName) throw new Error('Escribe el nombre.');
      if (data.phoneNumber && !/^\+?\d{9,15}$/.test(data.phoneNumber.replace(/[\s()-]/g, ''))) throw new Error('El teléfono no es válido. Ej: 912345678');
      await updateDoc(doc(db, 'Users', user.id), data);
    }, 'Cliente guardado');
    if (done) onClose();
  };
  const toggle = async () => {
    const disabled = !account.disabled;
    if (disabled && !await confirmDialog('Desactivar cuenta', `${fullName(user)} no podrá entrar a la app hasta que la actives de nuevo.`, 'Desactivar')) return;
    await run(async () => setAccount(await callServer('manageUser', { userId: user.id, disabled })), disabled ? 'Cuenta desactivada' : 'Cuenta activada');
  };

  return html`<${Dialog} title=${fullName(user)} onClose=${onClose} dirty=${JSON.stringify(form) !== JSON.stringify(initial)} wide>
    <form onSubmit=${save}><div class="body">
      <div class="grid"><${Field} label="Nombre"><${Text} value=${form.firstName} onChange=${set('firstName')} maxlength="60" /><//>
        <${Field} label="Apellido"><${Text} value=${form.lastName} onChange=${set('lastName')} maxlength="60" /><//>
        <${Field} label="Teléfono"><${Text} type="tel" value=${form.phoneNumber} onChange=${set('phoneNumber')} /><//>
        <${Field} label="Correo" hint="Solo lo puede cambiar el cliente"><input value=${user.email ?? ''} disabled /><//></div>
      <section><h3>Cuenta</h3>${!account ? html`<p class="muted">Cargando…</p>` : account.error ? html`<p class="error-text">${account.error}</p>` : !account.exists ? html`<p class="muted">Eliminó su cuenta.</p>`
        : html`<p><${Badge} type=${account.disabled ? 'cancelled' : 'delivered'}>${account.disabled ? 'Desactivada' : 'Activa'}<//>
          ${account.emailVerified ? 'Correo verificado' : 'Correo sin verificar'} · Última entrada: ${formatDate(account.lastSignIn && new Date(account.lastSignIn), true)}</p>
          ${role === 'owner' && html`<button type="button" class=${account.disabled ? '' : 'danger'} disabled=${busy} onClick=${toggle}>${account.disabled ? 'Activar cuenta' : 'Desactivar cuenta'}</button>`}`}</section>
      ${!info ? html`<p class="muted">Cargando…</p>` : info.error ? html`<p class="error-text">${info.error}</p>` : html`
        <section><h3>Pedidos</h3>${info.orders.length ? html`<${OrderTable} orders=${info.orders} onOpen=${setOrder} />` : html`<p class="muted">No ha hecho pedidos.</p>`}</section>
        <section><h3>Direcciones</h3>${info.addresses.length ? html`<ul class="rows">${info.addresses.map((a) => html`<li key=${a.id}><span><strong>${a.Name}</strong>
          <small>${[a.Street, a.City ?? a.city, a.State, a.Country].filter(Boolean).join(', ')} · ${a.PhoneNumber ?? a.PhoneNumbe}</small></span></li>`)}</ul>` : html`<p class="muted">No tiene direcciones.</p>`}</section>`}
    </div><footer><button class="primary" disabled=${busy}>${busy ? 'Guardando…' : 'Guardar'}</button></footer></form>
    ${order && html`<${OrderDialog} order=${order} onClose=${() => { setOrder(null); load().catch((e) => setInfo({ error: errorText(e) })); }} />`}<//>`;
}
