// Pieces shared by all the pages.
import { html, render, useEffect, useRef, useState } from '../vendor/preact-htm.js';
import { errorText, uploadPhoto } from './firebase.js';

export * from '../vendor/preact-htm.js';

export const money = (value) => `$${Math.round(Number(value) || 0).toLocaleString('es-CL')}`;
export const normalize = (text) => String(text ?? '').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');
export const matches = (search, ...texts) => normalize(texts.join(' ')).includes(normalize(search.trim()));
export const formatDate = (date, time = false) => (date
  ? date.toLocaleString('es-CL', { day: '2-digit', month: 'short', year: 'numeric', ...(time && { hour: '2-digit', minute: '2-digit' }) })
  : '—');

const ICONS = {
  home: 'M3 11l9-8 9 8v10h-6v-6H9v6H3z', orders: 'M6 2h12v20l-3-2-3 2-3-2-3 2zM9 7h6M9 11h6', products: 'M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4M12 11v10',
  categories: 'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z', brands: 'M3 12V3h9l9 9-9 9zM7.5 7.5h.01', banners: 'M3 5h18v14H3zM3 16l5-5 4 4 3-3 6 5',
  news: 'M3 10v4h4l8 5V5L7 10zM19 9a4 4 0 010 6', users: 'M9 11a4 4 0 100-8 4 4 0 000 8zM2 21a7 7 0 0114 0M16 3.5a4 4 0 010 7M18 14a7 7 0 014 7',
  staff: 'M12 2l8 3v6c0 5-3.5 9-8 11-4.5-2-8-6-8-11V5zM9 12l2 2 4-4', settings: 'M4 6h10M18 6h2M4 12h2M10 12h10M4 18h8M16 18h4M16 4v4M8 10v4M14 16v4',
  close: 'M5 5l14 14M19 5L5 19', logout: 'M10 3H4v18h6M15 8l4 4-4 4M19 12H9', plus: 'M12 4v16M4 12h16', trash: 'M4 7h16M9 7V4h6v3M6 7l1 14h10l1-14',
};
export const Icon = ({ name }) => html`<svg class="icon" viewBox="0 0 24 24" aria-hidden="true"><path d=${ICONS[name]} /></svg>`;

// ---------- Messages

let toastTimer;
export function toast(text, type = 'ok') {
  let box = document.getElementById('toast');
  if (!box) {
    box = document.createElement('div');
    box.id = 'toast';
    box.setAttribute('role', 'status');
  }
  (document.querySelector('dialog[open]') ?? document.body).append(box); // Over the open dialog
  box.className = `show ${type}`;
  box.textContent = text;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { box.className = ''; }, type === 'ok' ? 3000 : 7000);
}

/** `[busy, run]`: run(action, message) shows the result and avoids double clicks. Returns true if it worked. */
export function useAction() {
  const [busy, setBusy] = useState(false);
  const running = useRef(false);
  return [busy, async (action, message) => {
    if (running.current) return false;
    running.current = true;
    setBusy(true);
    try {
      await action();
      if (message) toast(message);
      return true;
    } catch (error) {
      toast(errorText(error), 'error');
      return false;
    } finally {
      running.current = false;
      setBusy(false);
    }
  }];
}

// ---------- Dialogs

export function Dialog({ title, onClose, children, wide, dirty }) {
  const dialog = useRef();
  useEffect(() => {
    const element = dialog.current;
    element.showModal();
    return () => { // The message stays when the dialog closes
      const message = document.getElementById('toast');
      if (message && element.contains(message)) document.body.append(message);
    };
  }, []);
  const close = async () => { if (!dirty || await confirmDialog('Hay cambios sin guardar', '¿Quieres cerrar y perderlos?', 'Perder cambios')) onClose(); };
  return html`<dialog ref=${dialog} class=${wide ? 'wide' : ''} aria-label=${title}
    onCancel=${(e) => { if (e.target === dialog.current) { e.preventDefault(); close(); } }}>
    <header><h2>${title}</h2><button type="button" class="plain" aria-label="Cerrar" onClick=${close}><${Icon} name="close" /></button></header>
    ${children}
  </dialog>`;
}

export function confirmDialog(title, text, action) {
  return new Promise((resolve) => {
    const box = document.createElement('div');
    (document.querySelector('dialog[open]') ?? document.body).append(box);
    const finish = (value) => { render(null, box); box.remove(); resolve(value); };
    render(html`<${Dialog} title=${title} onClose=${() => finish(false)}>
      <div class="body"><p>${text}</p></div>
      <footer><button type="button" onClick=${() => finish(false)}>Volver</button>
        <button type="button" class="danger" onClick=${() => finish(true)}>${action}</button></footer>
    <//>`, box);
  });
}

// ---------- Forms

export const Field = ({ label, hint, children, full }) => html`<label class=${`field ${full ? 'full' : ''}`}><span>${label}</span>${children}${hint && html`<small>${hint}</small>`}</label>`;

export const Text = ({ value, onChange, ...props }) => html`<input value=${value ?? ''} onInput=${(e) => onChange(e.target.value)} ...${props} />`;

/** Whole number, 0 or more. Empty is 0. */
export const Amount = ({ value, onChange, ...props }) => html`<input type="number" inputmode="numeric" min="0" step="1" value=${value ?? 0}
  onInput=${(e) => onChange(Math.max(0, Math.round(Number(e.target.value) || 0)))} onFocus=${(e) => e.target.select()} ...${props} />`;

export const Check = ({ label, value, onChange }) => html`<label class="check"><input type="checkbox" checked=${!!value} onChange=${(e) => onChange(e.target.checked)} />${label}</label>`;

export const Select = ({ value, onChange, options, ...props }) => html`<select value=${value ?? ''} onChange=${(e) => onChange(e.target.value)} ...${props}>
  ${options.map(([id, label]) => html`<option key=${id} value=${id} selected=${id === (value ?? '')}>${label}</option>`)}</select>`;

/** Photos: the first one is the main. `max` 1 for a single photo. */
export function Photos({ value, onChange, folder, max = 8, size }) {
  const [busy, run] = useAction();
  const add = (e) => {
    const files = [...e.target.files].slice(0, max === 1 ? 1 : max - value.length);
    e.target.value = '';
    run(async () => {
      const added = [];
      for (const file of files) added.push(await uploadPhoto(file, folder, size));
      onChange(max === 1 ? added : [...value, ...added]);
    });
  };
  return html`<div class="photos">
    ${value.map((url, i) => html`<figure key=${url}><img src=${url} alt=${`Foto ${i + 1}`} />
      <div>${i > 0 && html`<button type="button" onClick=${() => onChange([url, ...value.filter((u) => u !== url)])}>Principal</button>`}
        ${(max > 1 || value.length > 0) && html`<button type="button" aria-label=${`Quitar foto ${i + 1}`} onClick=${() => onChange(value.filter((u) => u !== url))}>Quitar</button>`}</div></figure>`)}
    ${(max === 1 || value.length < max) && html`<label class="upload">${busy ? 'Subiendo…' : value.length && max === 1 ? 'Cambiar foto' : 'Subir foto'}
      <input type="file" accept="image/*" multiple=${max > 1} disabled=${busy} onChange=${add} /></label>`}
  </div>`;
}

// ---------- Page parts

export const Page = ({ title, actions, children }) => html`<div class="page-head"><h1>${title}</h1><div class="actions">${actions}</div></div>${children}`;

/** Shows the loading or error message until all the live data is ready */
export function pending(...entries) {
  const failed = entries.find((entry) => entry.error);
  if (failed) return html`<p class="empty error-text">${errorText(failed.error)}</p>`;
  return entries.some((entry) => !entry.data) ? html`<p class="empty">Cargando…</p>` : null;
}

export const Empty = ({ children }) => html`<p class="empty">${children}</p>`;
export const Thumb = ({ src }) => html`<span class="thumb">${src && html`<img src=${src} alt="" loading="lazy" onError=${(e) => { e.target.hidden = true; }} />`}</span>`;
export const Badge = ({ type, children }) => html`<span class=${`badge ${type}`}>${children}</span>`;
