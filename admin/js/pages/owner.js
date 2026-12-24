// Pages that only the owner can see.
import { sendPasswordResetEmail } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-auth.js';
import { doc, setDoc } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-firestore.js';
import { auth, callServer, db } from '../firebase.js';
import { Amount, Field, Page, Select, Text, confirmDialog, html, pending, toast, useAction, useState } from '../ui.js';
import { CHILE } from '../chile.js';
import { useSettings, useStaff } from '../data.js';

const ROLES = [['worker', 'Trabajador'], ['owner', 'Dueño']];

export function Staff() {
  const staff = useStaff();
  const [email, setEmail] = useState('');
  const [role, setRole] = useState('worker');
  const [busy, run] = useAction();
  const add = async (e) => {
    e.preventDefault();
    const address = email.trim().toLowerCase();
    const done = await run(async () => {
      const { created } = await callServer('setStaff', { email: address, role });
      if (created) await sendPasswordResetEmail(auth, address);
    }, 'Listo. Si no tenía cuenta, le llegará un correo para crear su contraseña.');
    if (done) setEmail('');
  };
  const remove = async (person) => {
    if (!await confirmDialog('Quitar acceso', `${person.email} ya no podrá usar el panel. Su cuenta de la app no se borra. Puede tardar hasta 1 hora si tiene el panel abierto.`, 'Quitar acceso')) return;
    run(() => callServer('setStaff', { email: person.email, role: null }), 'Acceso quitado');
  };
  return html`<${Page} title="Equipo">
    <section class="panel"><h2>Agregar persona</h2><form class="inline" onSubmit=${add}>
      <${Field} label="Correo"><${Text} type="email" required value=${email} onChange=${setEmail} /><//>
      <${Field} label="Rol"><${Select} value=${role} onChange=${setRole} options=${ROLES} /><//>
      <button class="primary" disabled=${busy}>Dar acceso</button></form>
      <p class="muted">Un trabajador maneja pedidos, productos, contenido y datos de clientes. Un dueño también maneja el equipo, los ajustes y puede desactivar cuentas.</p></section>
    ${pending(staff) ?? html`<div class="table"><table><thead><tr><th>Persona</th><th>Rol</th><th></th></tr></thead><tbody>
      ${[...staff.data].sort((a, b) => a.email.localeCompare(b.email)).map((p) => html`<tr key=${p.id}><td>${p.email}<small>${p.name}</small></td>
        ${p.id === auth.currentUser.uid ? html`<td>${ROLES.find(([id]) => id === p.role)?.[1]}</td><td class="muted">Eres tú</td>` : html`
        <td><${Select} aria-label=${`Rol de ${p.email}`} value=${p.role} disabled=${busy} options=${ROLES} onChange=${(next) => run(() => callServer('setStaff', { email: p.email, role: next }), 'Rol cambiado')} /></td>
        <td><button class="danger" disabled=${busy} onClick=${() => remove(p)}>Quitar acceso</button></td>`}</tr>`)}</tbody></table></div>`}<//>`;
}

export function Settings() {
  const settings = useSettings();
  return html`<${Page} title="Ajustes">${pending(settings) ?? html`<${Shipping} saved=${settings.data.find((s) => s.id === 'store') ?? {}} />`}<//>`;
}

/** Price that can be empty, to use the general one */
const Price = ({ value, onChange, ...props }) => html`<input type="number" inputmode="numeric" min="0" step="1" value=${value ?? ''}
  onInput=${(e) => onChange(e.target.value === '' ? undefined : Math.max(0, Math.round(Number(e.target.value) || 0)))} ...${props} />`;

const without = (prices, name) => Object.fromEntries(Object.entries(prices).filter(([key]) => key !== name));
const regionOf = (commune) => Object.keys(CHILE).find((region) => CHILE[region].includes(commune)) ?? '';

function Shipping({ saved }) {
  const read = () => ({
    shippingCost: saved.shippingCost ?? 5000, freeShippingFrom: saved.freeShippingFrom ?? 0,
    shippingRegions: saved.shippingRegions ?? {}, shippingCommunes: saved.shippingCommunes ?? {},
  });
  const [initial, setInitial] = useState(read);
  const [form, setForm] = useState(initial);
  const [region, setRegion] = useState('');
  const [commune, setCommune] = useState('');
  const [price, setPrice] = useState();
  const [busy, run] = useAction();
  const set = (key) => (value) => setForm((f) => ({ ...f, [key]: value }));
  const setPriceOf = (key, name, value) => setForm((f) => ({ ...f, [key]: value === undefined ? without(f[key], name) : { ...f[key], [name]: value } }));
  const dirty = JSON.stringify(form) !== JSON.stringify(initial);

  const save = async (e) => {
    e.preventDefault();
    if (commune) { toast('Pulsa "Agregar comuna", o deja la comuna sin elegir.', 'error'); return; }
    // The whole list of prices is replaced, so the ones that were removed disappear
    if (await run(() => setDoc(doc(db, 'Settings', 'store'), form, { mergeFields: Object.keys(form) }), 'Precios de envío guardados')) setInitial(form);
  };
  const add = () => {
    if (!commune || price === undefined) { toast('Elige la comuna y escribe su precio.', 'error'); return; }
    setPriceOf('shippingCommunes', commune, price);
    setCommune('');
    setPrice(undefined);
  };

  return html`<form onSubmit=${save}>
    <section class="panel"><h2>Envío</h2><div class="inline">
      <${Field} label="Precio general" hint="Para las regiones sin precio propio"><${Amount} value=${form.shippingCost} onChange=${set('shippingCost')} /><//>
      <${Field} label="Envío gratis desde" hint="Total de los productos. 0 para no usarlo"><${Amount} value=${form.freeShippingFrom} onChange=${set('freeShippingFrom')} /><//></div></section>
    <section class="panel"><h2>Precio por región</h2><p class="muted">Si dejas una región vacía, se cobra el precio general. 0 es envío gratis.</p>
      <div class="prices">${Object.keys(CHILE).map((name) => html`<label key=${name}><span>${name}</span>
        <${Price} value=${form.shippingRegions[name]} placeholder=${form.shippingCost} onChange=${(value) => setPriceOf('shippingRegions', name, value)} /></label>`)}</div></section>
    <section class="panel"><h2>Comunas con precio especial</h2><p class="muted">Reemplaza el precio de su región.</p>
      ${Object.keys(form.shippingCommunes).length > 0 && html`<ul class="rows">${Object.keys(form.shippingCommunes).sort((a, b) => a.localeCompare(b, 'es')).map((name) => html`<li key=${name}>
        <span><strong>${name}</strong><small>${regionOf(name)}</small></span>
        <${Amount} class="quick" aria-label=${`Precio de ${name}`} value=${form.shippingCommunes[name]} onChange=${(value) => setPriceOf('shippingCommunes', name, value)} />
        <button type="button" class="danger" aria-label=${`Quitar ${name}`} onClick=${() => setPriceOf('shippingCommunes', name)}>Quitar</button></li>`)}</ul>`}
      <div class="inline"><${Field} label="Región"><${Select} value=${region} onChange=${(value) => { setRegion(value); setCommune(''); }} options=${[['', 'Elige'], ...Object.keys(CHILE).map((r) => [r, r])]} /><//>
        <${Field} label="Comuna"><${Select} value=${commune} onChange=${setCommune} disabled=${!region} options=${[['', 'Elige'], ...(CHILE[region] ?? []).filter((c) => !(c in form.shippingCommunes)).map((c) => [c, c])]} /><//>
        <${Field} label="Precio"><${Price} value=${price} onChange=${setPrice} /><//>
        <button type="button" onClick=${add}>Agregar comuna</button></div></section>
    <div class="actions save"><button class="primary" disabled=${busy || !dirty}>${busy ? 'Guardando…' : 'Guardar precios'}</button>
      ${dirty && html`<span class="muted">Hay cambios sin guardar</span>`}</div></form>`;
}
