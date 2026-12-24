// Pages that only the owner can see.
import { sendPasswordResetEmail } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-auth.js';
import { doc, setDoc } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-firestore.js';
import { auth, callServer, db } from '../firebase.js';
import { Amount, Field, Page, Select, Text, confirmDialog, html, pending, useAction, useState } from '../ui.js';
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
  return html`<${Page} title="Ajustes">${pending(settings) ?? html`<${Shipping} saved=${settings.data.find((s) => s.id === 'store')?.shippingCost ?? 5000} />`}<//>`;
}

function Shipping({ saved }) {
  const [cost, setCost] = useState(saved);
  const [busy, run] = useAction();
  return html`<section class="panel"><h2>Envío</h2><form class="inline" onSubmit=${(e) => {
    e.preventDefault();
    run(() => setDoc(doc(db, 'Settings', 'store'), { shippingCost: cost }, { merge: true }), 'Costo de envío guardado');
  }}><${Field} label="Costo de envío"><${Amount} value=${cost} onChange=${setCost} /><//>
    <button class="primary" disabled=${busy || cost === saved}>Guardar</button></form>
    <p class="muted">Se suma a cada pedido nuevo. Usa 0 para envío gratis.</p></section>`;
}
