// Categories, brands, banners and news: the same list and form, with different fields.
import { collection, doc } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-firestore.js';
import { db, writeAll } from '../firebase.js';
import { Amount, Badge, Check, Dialog, Empty, Field, Icon, Page, Photos, Select, Text, Thumb, confirmDialog, html, pending, useAction, useState } from '../ui.js';
import { useBanners, useBrandCategories, useBrands, useCategories, useNews, useProductCategories, useProducts } from '../data.js';

const byOrder = (a, b) => (a.order ?? 0) - (b.order ?? 0);
const byText = (key) => (a, b) => String(a[key]).localeCompare(String(b[key]), 'es');

/**
 * fields: [key, label, type, { required, hint, folder, options, initial }]
 * related(item, isNew, form): more writes to do when saving. problem(item): why it can't be deleted.
 */
function ListPage({ title, add, singular, name, items, fields, columns, related = () => [], removed = () => [], problem = () => null, extra = {} }) {
  const [editing, setEditing] = useState(null);
  return html`<${Page} title=${title} actions=${html`<button class="primary" onClick=${() => setEditing({})}><${Icon} name="plus" />${add}</button>`}>
    ${items.length === 0 ? html`<${Empty}>Todavía no hay nada aquí. Usa el botón "${add}".<//>` : html`<div class="table"><table>
      <thead><tr>${columns.map(([label]) => html`<th key=${label}>${label}</th>`)}</tr></thead>
      <tbody>${items.map((item) => html`<tr key=${item.id}>${columns.map(([label, cell], i) => html`<td key=${label}>
        ${i === 0 ? html`<div class="product">${cell(item, () => setEditing(item))}</div>` : cell(item)}</td>`)}</tr>`)}</tbody></table></div>`}
    ${editing && html`<${ItemDialog} key=${editing.id} ...${{ item: editing, singular, name, fields, related, removed, problem, extra }} onClose=${() => setEditing(null)} />`}
  <//>`;
}

function ItemDialog({ item, singular, name, fields, related, removed, problem, extra, onClose }) {
  const isNew = !item.id;
  const [initial] = useState(() => ({
    ...Object.fromEntries(fields.map(([key, , , o = {}]) => [key, item[key] ?? o.initial ?? ''])),
    ...(extra.read?.(item) ?? {}),
  }));
  const [form, setForm] = useState(initial);
  const [busy, run] = useAction();
  const set = (key) => (value) => setForm((f) => ({ ...f, [key]: value }));

  const save = async (e) => {
    e.preventDefault();
    const done = await run(async () => {
      const data = Object.fromEntries(fields.map(([key]) => [key, typeof form[key] === 'string' ? form[key].trim() : form[key]]));
      const missing = fields.find(([key, , , o = {}]) => o.required && !data[key]);
      if (missing) throw new Error(`Falta completar: ${missing[1]}.`);
      const id = item.id ?? doc(collection(db, name)).id;
      if (extra.id) data.id = id;
      await writeAll([(batch) => batch.set(doc(db, name, id), data, { merge: true }), ...related({ ...item, ...data, id }, form)]);
    }, 'Guardado');
    if (done) onClose();
  };
  const remove = async () => {
    const reason = problem(item);
    if (reason) { await run(() => { throw new Error(reason); }); return; }
    if (!await confirmDialog(`Eliminar ${singular}`, 'Dejará de aparecer en la app.', 'Eliminar')) return;
    if (await run(() => writeAll([(batch) => batch.delete(doc(db, name, item.id)), ...removed(item)]), 'Eliminado')) onClose();
  };

  const input = ([key, , type, o = {}]) => {
    const props = { value: form[key], onChange: set(key) };
    if (type === 'number') return html`<${Amount} ...${props} />`;
    if (type === 'select') return html`<${Select} ...${props} options=${o.options.filter(([id]) => !id || id !== item.id)} />`;
    return html`<${Text} ...${props} maxlength=${o.max ?? 80} />`;
  };
  return html`<${Dialog} title=${`${isNew ? 'Agregar' : 'Editar'} ${singular}`} onClose=${onClose} dirty=${JSON.stringify(form) !== JSON.stringify(initial)}>
    <form onSubmit=${save}><div class="body grid">
      ${fields.map((field) => {
        const [key, label, type, o = {}] = field;
        if (type === 'check') return html`<div class="full" key=${key}><${Check} label=${label} value=${form[key]} onChange=${set(key)} /></div>`;
        if (type === 'photo') return html`<div class="field full" key=${key}><span>${label}</span><${Photos} max=${1} size=${o.size} folder=${o.folder} value=${form[key] ? [form[key]] : []} onChange=${([url]) => set(key)(url ?? '')} />${o.hint && html`<small>${o.hint}</small>`}</div>`;
        return html`<${Field} key=${key} label=${label} hint=${o.hint} full=${type !== 'number'}>${input(field)}<//>`;
      })}
      ${extra.view?.(form, set)}
    </div><footer>${!isNew && html`<button type="button" class="danger" disabled=${busy} onClick=${remove}>Eliminar</button>`}
      <button class="primary" disabled=${busy}>${busy ? 'Guardando…' : 'Guardar'}</button></footer></form><//>`;
}

const open = (label, onOpen) => html`<button class="link" onClick=${onOpen}>${label}</button>`;
const visible = (on) => html`<${Badge} type=${on ? 'delivered' : 'cancelled'}>${on ? 'Visible' : 'Oculto'}<//>`;
const POSITION = ['order', 'Posición', 'number', { initial: 0, hint: 'Los números menores van primero' }];
const ACTIVE = ['active', 'Mostrar en la app', 'check', { initial: true }];

export function Categories() {
  const [categories, products, links, brandLinks] = [useCategories(), useProducts(), useProductCategories(), useBrandCategories()];
  const wait = pending(categories, products, links, brandLinks);
  if (wait) return html`<${Page} title="Categorías">${wait}<//>`;
  const nameOf = (id) => categories.data.find((c) => c.id === id)?.Name ?? '—';
  const count = (id) => products.data.filter((p) => p.categoryId === id || links.data.some((l) => l.categoryId === id && l.productId === p.id)).length;
  return html`<${ListPage} title="Categorías" add="Agregar categoría" singular="categoría" name="Categories" items=${[...categories.data].sort(byOrder)}
    fields=${[['Name', 'Nombre', 'text', { required: true }], ['Image', 'Imagen', 'photo', { required: true, folder: 'Categories', size: 500 }],
      ['ParentId', 'Dentro de', 'select', { options: [['', 'Ninguna (categoría principal)'], ...categories.data.filter((c) => !c.ParentId).sort(byText('Name')).map((c) => [c.id, c.Name])] }],
      ['banner', 'Banner de la categoría', 'photo', { folder: 'Banners', hint: 'Opcional' }], ['IsFeatured', 'Destacada', 'check', { initial: false }],
      POSITION]}
    columns=${[['Categoría', (c, edit) => html`<${Thumb} src=${c.Image} />${open(c.Name, edit)}`], ['Dentro de', (c) => (c.ParentId ? nameOf(c.ParentId) : '—')],
      ['Productos', (c) => count(c.id)], ['Destacada', (c) => (c.IsFeatured ? 'Sí' : 'No')], ['Posición', (c) => c.order ?? 0]]}
    problem=${(c) => (count(c.id) ? `Tiene ${count(c.id)} productos. Cámbialos de categoría primero.` : categories.data.some((x) => x.ParentId === c.id) ? 'Tiene otras categorías adentro. Muévelas primero.' : null)}
    removed=${(c) => brandLinks.data.filter((l) => l.categoryId === c.id).map((l) => (batch) => batch.delete(doc(db, l.path)))} />`;
}

export function Brands() {
  const [brands, products, categories, links] = [useBrands(), useProducts(), useCategories(), useBrandCategories()];
  const wait = pending(brands, products, categories, links);
  if (wait) return html`<${Page} title="Marcas">${wait}<//>`;
  const productsOf = (id) => products.data.filter((p) => p.brand?.id === id);
  const related = (brand, form) => {
    const old = links.data.filter((l) => l.brandId === brand.id);
    const productsCount = productsOf(brand.id).length;
    // Each product keeps a copy of its brand
    const copy = { id: brand.id, name: brand.name, image: brand.image, isFeatured: brand.isFeatured, productsCount };
    return [
      (batch) => batch.set(doc(db, 'Brands', brand.id), { productsCount }, { merge: true }),
      ...productsOf(brand.id).map((p) => (batch) => batch.update(doc(db, 'Products', p.id), { brand: copy })),
      ...old.filter((l) => !form.categories.includes(l.categoryId)).map((l) => (batch) => batch.delete(doc(db, l.path))),
      ...form.categories.filter((c) => !old.some((l) => l.categoryId === c))
        .map((c) => (batch) => batch.set(doc(db, 'BrandCategory', `${c}_${brand.id}`), { brandId: brand.id, categoryId: c })),
    ];
  };
  const extra = {
    id: true,
    read: (brand) => ({ categories: links.data.filter((l) => l.brandId === brand.id).map((l) => l.categoryId) }),
    view: (form, set) => html`<details class="full"><summary>Categorías donde se muestra (${form.categories.length})</summary><div class="checks">
      ${[...categories.data].sort(byText('Name')).map((c) => html`<${Check} key=${c.id} label=${c.Name} value=${form.categories.includes(c.id)}
        onChange=${(on) => set('categories')(on ? [...form.categories, c.id] : form.categories.filter((id) => id !== c.id))} />`)}</div></details>`,
  };
  return html`<${ListPage} title="Marcas" add="Agregar marca" singular="marca" name="Brands" items=${[...brands.data].sort(byText('name'))}
    fields=${[['name', 'Nombre', 'text', { required: true }], ['image', 'Logo', 'photo', { required: true, folder: 'Brands', size: 500 }], ['isFeatured', 'Destacada', 'check', { initial: false }]]}
    columns=${[['Marca', (b, edit) => html`<${Thumb} src=${b.image} />${open(b.name, edit)}`], ['Productos', (b) => productsOf(b.id).length], ['Destacada', (b) => (b.isFeatured ? 'Sí' : 'No')]]}
    ...${{ related, extra }} problem=${(b) => (productsOf(b.id).length ? `Tiene ${productsOf(b.id).length} productos. Cámbialos de marca primero.` : null)}
    removed=${(b) => links.data.filter((l) => l.brandId === b.id).map((l) => (batch) => batch.delete(doc(db, l.path)))} />`;
}

// The screens of the app that can be opened from a banner (lib/routes/app_routes.dart)
const SCREENS = [['', 'Nada'], ['/store', 'Tienda'], ['/wishlist', 'Favoritos'], ['/cart', 'Carro'], ['/order', 'Mis Pedidos'], ['/user-address', 'Mis Direcciones'], ['/profile', 'Perfil']];

export function Banners() {
  const banners = useBanners();
  const wait = pending(banners);
  if (wait) return html`<${Page} title="Banners">${wait}<//>`;
  const screen = (id) => SCREENS.find(([value]) => value === (id ?? ''))?.[1] ?? id;
  const other = banners.data.map((b) => b.targetScreen).filter((t) => t && !SCREENS.some(([id]) => id === t)).map((t) => [t, t]);
  return html`<${ListPage} title="Banners" add="Agregar banner" singular="banner" name="Banners" items=${[...banners.data].sort(byOrder)}
    fields=${[['imageUrl', 'Imagen', 'photo', { required: true, folder: 'Banners', hint: 'Usa las mismas proporciones de los otros banners' }],
      ['targetScreen', 'Al tocarlo abre', 'select', { options: [...SCREENS, ...other] }], ACTIVE, POSITION]}
    columns=${[['Banner', (b, edit) => html`<button class="link banner" onClick=${edit} aria-label="Editar banner"><img src=${b.imageUrl} alt="" loading="lazy" /></button>`],
      ['Abre', (b) => screen(b.targetScreen)], ['Estado', (b) => visible(b.active)], ['Posición', (b) => b.order ?? 0]]} />`;
}

export function News() {
  const news = useNews();
  const wait = pending(news);
  if (wait) return html`<${Page} title="Noticias">${wait}<//>`;
  return html`<${ListPage} title="Noticias" add="Agregar noticia" singular="noticia" name="News" items=${[...news.data].sort(byOrder)}
    fields=${[['text', 'Texto', 'text', { required: true, max: 140, hint: 'Pasa por la barra de noticias de Inicio. Máximo 140 letras.' }], ACTIVE, POSITION]}
    columns=${[['Texto', (n, edit) => open(n.text, edit)], ['Estado', (n) => visible(n.active)], ['Posición', (n) => n.order ?? 0]]} />`;
}
