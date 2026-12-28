// Pages that only the owner can see.
import { sendPasswordResetEmail } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-auth.js';
import { doc, setDoc } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-firestore.js';
import { auth, callServer, db } from '../firebase.js';
import { Amount, Field, Page, Select, Text, confirmDialog, html, pending, toast, useAction, useState } from '../ui.js';
import { CHILE } from '../chile.js';
import { useSettings, useStaff, useStaffSettings } from '../data.js';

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
  const staffSettings = useStaffSettings();
  return html`<${Page} title="Ajustes">${pending(staffSettings) ?? html`<${Transfer} saved=${staffSettings.data.find((s) => s.id === 'transfer')?.info ?? ''} />`}
    ${pending(settings) ?? html`<${Shipping} saved=${settings.data.find((s) => s.id === 'store') ?? {}} />`}<//>`;
}

/** Only the staff can read it: the prices of Settings are public */
function Transfer({ saved }) {
  const [info, setInfo] = useState(saved);
  const [busy, run] = useAction();
  const save = (e) => {
    e.preventDefault();
    run(() => setDoc(doc(db, 'StaffSettings', 'transfer'), { info: info.trim() }), 'Datos de transferencia guardados');
  };
  return html`<form onSubmit=${save}><section class="panel"><h2>Datos para transferencia</h2>
    <${Field} label="Banco, tipo y número de cuenta, nombre, RUT y correo" hint="El cliente los ve al terminar su pedido, en su correo y en el aviso de WhatsApp. El bot usa otra copia de estos datos.">
      <textarea rows="6" maxlength="500" value=${info} onInput=${(e) => setInfo(e.target.value)}></textarea><//>
    <div class="actions"><button class="primary" disabled=${busy || info.trim() === saved}>${busy ? 'Guardando…' : 'Guardar datos'}</button></div></section></form>`;
}

/** Price that can be empty, to use the general one */
const Price = ({ value, onChange, ...props }) => html`<input type="number" inputmode="numeric" min="0" step="1" value=${value ?? ''}
  onInput=${(e) => onChange(e.target.value === '' ? undefined : Math.max(0, Math.round(Number(e.target.value) || 0)))} ...${props} />`;

const without = (prices, name) => Object.fromEntries(Object.entries(prices).filter(([key]) => key !== name));
const regionOf = (commune) => Object.keys(CHILE).find((region) => CHILE[region].includes(commune)) ?? '';

// Shown until the owner saves the prices: Blue Express from Copiapó, to the door (October 2026)
const FAR_REGIONS = ['Arica y Parinacota', 'Tarapacá', 'Antofagasta', 'Aysén', 'Magallanes'];
const SUGGESTED = [[500, 4300, 3100, 5200], [3000, 5600, 4200, 9500], [6000, 7300, 4800, 14500], [16000, 9200, 5400, 17000]]
  .map(([upTo, cost, atacama, far]) => ({ upTo, cost, regions: { Atacama: atacama, ...Object.fromEntries(FAR_REGIONS.map((name) => [name, far])) }, communes: {} }));

const readTiers = (saved) => {
  if (saved.shippingTiers?.length) return saved.shippingTiers.map((t) => ({ upTo: t.upTo, cost: t.cost, regions: t.regions ?? {}, communes: t.communes ?? {} }));
  if (saved.shippingCost === undefined) return SUGGESTED;
  // Before there was only one price, for any weight
  return [{ upTo: 500, cost: saved.shippingCost, regions: saved.shippingRegions ?? {}, communes: saved.shippingCommunes ?? {} }];
};

function Shipping({ saved }) {
  const [initial, setInitial] = useState(() => ({ freeShippingFrom: saved.freeShippingFrom ?? 0, defaultWeight: saved.defaultWeight ?? 300, shippingTiers: readTiers(saved) }));
  const [form, setForm] = useState(initial);
  const [isSaved, setIsSaved] = useState(!!saved.shippingTiers?.length);
  const [communes, setCommunes] = useState(() => [...new Set(initial.shippingTiers.flatMap((t) => Object.keys(t.communes)))]);
  const [region, setRegion] = useState('');
  const [commune, setCommune] = useState('');
  const [busy, run] = useAction();
  const tiers = form.shippingTiers;
  const set = (key) => (value) => setForm((f) => ({ ...f, [key]: value }));
  const setTier = (i, change) => setForm((f) => ({ ...f, shippingTiers: f.shippingTiers.map((t, j) => (j === i ? { ...t, ...change(t) } : t)) }));
  const setPriceOf = (i, key, name, value) => setTier(i, (t) => ({ [key]: value === undefined ? without(t[key], name) : { ...t[key], [name]: value } }));
  const dirty = !isSaved || JSON.stringify(form) !== JSON.stringify(initial);

  const check = () => {
    if (commune) return 'Pulsa "Agregar comuna", o deja la comuna sin elegir.';
    if (form.defaultWeight < 1) return 'El peso normal debe ser mayor que 0.';
    if (tiers.some((t, i) => t.upTo <= (tiers[i - 1]?.upTo ?? 0))) return 'Cada peso debe ser mayor que el anterior.';
    const empty = communes.find((name) => tiers.every((t) => t.communes[name] === undefined));
    return empty && `Escribe un precio para ${empty}, o quítala.`;
  };
  const save = async (e) => {
    e.preventDefault();
    const problem = check();
    if (problem) { toast(problem, 'error'); return; }
    // The whole document is replaced, so the prices that were removed disappear
    if (await run(() => setDoc(doc(db, 'Settings', 'store'), form), 'Precios de envío guardados')) { setInitial(form); setIsSaved(true); }
  };
  const addCommune = () => {
    if (!commune) { toast('Elige la comuna.', 'error'); return; }
    setCommunes([...communes, commune]);
    setCommune('');
  };
  const removeCommune = (name) => {
    setCommunes(communes.filter((c) => c !== name));
    tiers.forEach((_, i) => setPriceOf(i, 'communes', name));
  };
  const weightName = (t) => `hasta ${t.upTo} gramos`;
  const row = (key, name, fallback) => tiers.map((t, i) => html`<td class="num" key=${i}><${Price} class="quick" aria-label=${`${name}, ${weightName(t)}`}
    value=${t[key][name]} placeholder=${fallback(t)} onChange=${(value) => setPriceOf(i, key, name, value)} /></td>`);

  return html`<form onSubmit=${save}>
    <section class="panel"><h2>Envío</h2><div class="inline">
      <${Field} label="Envío gratis desde" hint="Total de los productos. 0 para no usarlo"><${Amount} value=${form.freeShippingFrom} onChange=${set('freeShippingFrom')} /><//>
      <${Field} label="Peso normal en gramos" hint="Para los productos sin peso propio"><${Amount} value=${form.defaultWeight} onChange=${set('defaultWeight')} /><//></div></section>
    <section class="panel"><h2>Precios por región y peso</h2>
      <p class="muted">Si dejas un precio vacío, se cobra el que se ve en gris. 0 es envío gratis. Un pedido más pesado que la última columna se cobra como varios paquetes.</p>
      <div class="table rates"><table><thead><tr><th>Hasta (gramos)</th>${tiers.map((t, i) => html`<th class="num" key=${i}>
          <${Amount} class="quick" aria-label=${`Peso máximo ${i + 1}`} value=${t.upTo} onChange=${(value) => setTier(i, () => ({ upTo: value }))} />
          ${tiers.length > 1 && html`<button type="button" class="link" aria-label=${`Quitar ${weightName(t)}`} onClick=${() => set('shippingTiers')(tiers.filter((_, j) => j !== i))}>Quitar</button>`}</th>`)}</tr></thead>
        <tbody><tr><td><strong>Precio general</strong></td>${tiers.map((t, i) => html`<td class="num" key=${i}><${Amount} class="quick" aria-label=${`Precio general, ${weightName(t)}`}
            value=${t.cost} onChange=${(value) => setTier(i, () => ({ cost: value }))} /></td>`)}</tr>
          ${Object.keys(CHILE).map((name) => html`<tr key=${name}><td>${name}</td>${row('regions', name, (t) => t.cost)}</tr>`)}
          ${communes.map((name) => html`<tr key=${`c-${name}`}><td><strong>${name}</strong><small>${regionOf(name)} · <button type="button" class="link" aria-label=${`Quitar ${name}`} onClick=${() => removeCommune(name)}>Quitar</button></small></td>
            ${row('communes', name, (t) => t.regions[regionOf(name)] ?? t.cost)}</tr>`)}</tbody></table></div>
      <div class="actions"><button type="button" disabled=${tiers.length >= 8} onClick=${() => { const last = tiers.at(-1); set('shippingTiers')([...tiers, { upTo: last.upTo * 2, cost: last.cost, regions: {}, communes: {} }]); }}>Agregar peso</button></div></section>
    <section class="panel"><h2>Comuna con precio especial</h2><p class="muted">Se agrega al final de la tabla y reemplaza el precio de su región.</p>
      <div class="inline"><${Field} label="Región"><${Select} value=${region} onChange=${(value) => { setRegion(value); setCommune(''); }} options=${[['', 'Elige'], ...Object.keys(CHILE).map((r) => [r, r])]} /><//>
        <${Field} label="Comuna"><${Select} value=${commune} onChange=${setCommune} disabled=${!region} options=${[['', 'Elige'], ...(CHILE[region] ?? []).filter((c) => !communes.includes(c)).map((c) => [c, c])]} /><//>
        <button type="button" onClick=${addCommune}>Agregar comuna</button></div></section>
    <div class="actions save"><button class="primary" disabled=${busy || !dirty}>${busy ? 'Guardando…' : 'Guardar precios'}</button>
      ${dirty && html`<span class="muted">${isSaved ? 'Hay cambios sin guardar' : 'Estos precios aún no se cobran: revísalos y guárdalos'}</span>`}</div></form>`;
}
