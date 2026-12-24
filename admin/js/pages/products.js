import { collection, doc, increment, runTransaction, serverTimestamp } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-firestore.js';
import { db } from '../firebase.js';
import { Amount, Badge, Check, Dialog, Empty, Field, Icon, Page, Photos, Select, Text, Thumb, confirmDialog, html, matches, money, pending, useAction, useEffect, useState } from '../ui.js';
import { isVariable, stockOf, useBrands, useCategories, useProductCategories, useProducts } from '../data.js';

const SINGLE = 'ProductType.single';
const VARIABLE = 'ProductType.variable';
const byName = (key) => (a, b) => String(a[key]).localeCompare(String(b[key]), 'es');
const stockState = (p) => JSON.stringify([p.stock ?? 0, (p.productVariations ?? []).map((v) => [v.id, v.stock])]);

/**
 * Changes a product. If its stock changed since `original` was opened (somebody bought it),
 * nothing is saved, because the new stock would be wrong.
 */
const updateProduct = (original, changes, more = () => {}) => runTransaction(db, async (transaction) => {
  const ref = doc(db, 'Products', original.id);
  const current = await transaction.get(ref);
  if (!current.exists()) throw new Error('El producto ya no existe.');
  if (stockState(current.data()) !== stockState(original)) throw new Error('El stock cambió mientras editabas, quizás por una venta. Vuelve a abrir el producto.');
  transaction.update(ref, changes);
  more(transaction);
});

export function Products() {
  const [products, categories, brands, links] = [useProducts(), useCategories(), useBrands(), useProductCategories()];
  const [search, setSearch] = useState('');
  const [category, setCategory] = useState('');
  const [brand, setBrand] = useState('');
  const [stock, setStock] = useState('');
  const [editing, setEditing] = useState(null);
  const [limit, setLimit] = useState(50);
  useEffect(() => setLimit(50), [search, category, brand, stock]);
  const wait = pending(products, categories, brands, links);
  if (wait) return html`<${Page} title="Productos">${wait}<//>`;

  const linked = new Set(links.data.filter((l) => l.categoryId === category).map((l) => l.productId));
  const shown = products.data.filter((p) => matches(search, p.title, p.brand?.name, p.sku)
    && (!category || p.categoryId === category || linked.has(p.id))
    && (!brand || p.brand?.id === brand)
    && (!stock || (stock === 'out' ? stockOf(p) === 0 : Number(p.salePrice) > 0 || (p.productVariations ?? []).some((v) => v.salePrice > 0))))
    .sort((a, b) => (b.date?.toMillis?.() ?? 0) - (a.date?.toMillis?.() ?? 0));
  const names = (list, key) => [...list].sort(byName(key)).map((item) => [item.id, item[key]]);

  return html`<${Page} title="Productos" actions=${html`<button class="primary" onClick=${() => setEditing({})}><${Icon} name="plus" />Agregar producto</button>`}>
    <div class="filters"><input type="search" placeholder="Buscar por nombre, marca o SKU" aria-label="Buscar productos" value=${search} onInput=${(e) => setSearch(e.target.value)} />
      <${Select} aria-label="Categoría" value=${category} onChange=${setCategory} options=${[['', 'Todas las categorías'], ...names(categories.data, 'Name')]} />
      <${Select} aria-label="Marca" value=${brand} onChange=${setBrand} options=${[['', 'Todas las marcas'], ...names(brands.data, 'name')]} />
      <${Select} aria-label="Mostrar" value=${stock} onChange=${setStock} options=${[['', 'Todos'], ['out', 'Agotados'], ['sale', 'En oferta']]} /></div>
    <p class="muted">${shown.length} de ${products.data.length} productos. Los cambios de precio y stock en la tabla se guardan al salir de la casilla.</p>
    ${shown.length === 0 ? html`<${Empty}>Ningún producto coincide con la búsqueda.<//>` : html`<div class="table"><table>
      <thead><tr><th>Producto</th><th class="num">Precio</th><th class="num">Oferta</th><th class="num">Stock</th></tr></thead>
      <tbody>${shown.slice(0, limit).map((p) => html`<${Row} key=${p.id} product=${p} onOpen=${() => setEditing(p)} />`)}</tbody></table></div>`}
    ${shown.length > limit && html`<p class="more"><button onClick=${() => setLimit(limit + 50)}>Mostrar más</button></p>`}
    ${editing && html`<${ProductDialog} key=${editing.id} product=${editing} categories=${names(categories.data, 'Name')} brands=${brands.data} links=${links.data} onClose=${() => setEditing(null)} />`}
  <//>`;
}

function Row({ product: p, onOpen }) {
  const variable = isVariable(p);
  const prices = (p.productVariations ?? []).map((v) => (v.salePrice > 0 ? v.salePrice : v.price));
  const range = prices.length ? [...new Set([Math.min(...prices), Math.max(...prices)])].map(money).join(' – ') : '—';
  return html`<tr>
    <td><div class="product"><${Thumb} src=${p.thumbnail} /><span><button class="link" onClick=${onOpen}>${p.title}</button>
      <small>${p.brand?.name}${p.isFeatured ? ' · Popular' : ''}</small></span></div></td>
    ${variable ? html`<td class="num" colspan="2">${range}<small>${prices.length} variantes</small></td>
      <td class="num">${stockOf(p) || html`<${Badge} type="cancelled">Agotado<//>`}</td>`
    : ['price', 'salePrice', 'stock'].map((field) => html`<td class="num" key=${field}><${QuickAmount} product=${p} field=${field} /></td>`)}</tr>`;
}

const LABELS = { price: 'Precio', salePrice: 'Oferta', stock: 'Stock' };

function QuickAmount({ product, field }) {
  const saved = Math.round(Number(product[field]) || 0);
  const [value, setValue] = useState(saved);
  const [original, setOriginal] = useState(product); // As it was when the person started to type
  const [busy, run] = useAction();
  useEffect(() => setValue(saved), [saved]);
  const save = async () => {
    if (value === saved && original[field] === product[field]) return;
    const next = { ...product, [field]: value };
    const done = await run(async () => {
      if (next.price < 1) throw new Error('El precio debe ser mayor que 0.');
      if (next.salePrice >= next.price) throw new Error('La oferta debe ser menor que el precio.');
      await updateProduct(field === 'stock' ? original : product, { [field]: value });
    }, `${LABELS[field]} guardado`);
    if (!done) setValue(saved);
  };
  return html`<${Amount} class="quick" aria-label=${`${LABELS[field]} de ${product.title}`} value=${value} disabled=${busy} onChange=${setValue}
    onFocus=${(e) => { setOriginal(product); e.target.select(); }} onBlur=${save}
    onKeyDown=${(e) => { if (e.key === 'Enter') e.target.blur(); if (e.key === 'Escape') setValue(saved); }} />`;
}

// ---------- Form

function toForm(product, links) {
  return {
    title: product.title ?? '', description: product.description ?? '', sku: product.sku ?? '',
    brandId: product.brand?.id ?? '', categoryId: product.categoryId ?? '', isFeatured: product.isFeatured ?? false,
    price: Math.round(Number(product.price) || 0), salePrice: Math.round(Number(product.salePrice) || 0), stock: Number(product.stock) || 0, weight: Math.round(Number(product.weight) || 0),
    variable: isVariable(product),
    photos: [...new Set([product.thumbnail, ...(product.images ?? [])].filter(Boolean))],
    more: links.filter((l) => l.productId === product.id).map((l) => l.categoryId),
    attributes: (product.productAttributes ?? []).map((a) => ({ name: a.name ?? '', values: (a.values ?? []).join(', ') })),
    variations: (product.productVariations ?? []).map((v) => ({ ...v, price: Math.round(Number(v.price) || 0), salePrice: Math.round(Number(v.salePrice) || 0), stock: Number(v.stock) || 0 })),
  };
}

const readAttributes = (attributes) => attributes
  .map((a) => ({ name: a.name.trim(), values: [...new Set(a.values.split(',').map((v) => v.trim()).filter(Boolean))] }))
  .filter((a) => a.name && a.values.length);

const sameOptions = (a, b) => Object.keys(a).length === Object.keys(b).length && Object.entries(a).every(([k, v]) => b[k] === v);

/** One variation for each combination, keeping the ones that already exist */
function combine(attributes, variations, base) {
  const combinations = attributes.reduce((list, a) => list.flatMap((c) => a.values.map((v) => ({ ...c, [a.name]: v }))), [{}]);
  let next = Math.max(0, ...variations.map((v) => Number(v.id) || 0));
  return combinations.map((attributeValues) => variations.find((v) => sameOptions(v.attributeValues ?? {}, attributeValues))
    ?? { id: String(++next), sku: '', image: '', description: '', price: base.price, salePrice: base.salePrice, stock: 0, attributeValues });
}

function check(form) {
  const prices = form.variable ? form.variations : [form];
  if (!form.title.trim()) return 'Escribe el nombre del producto.';
  if (!form.brandId) return 'Elige una marca.';
  if (!form.categoryId) return 'Elige una categoría.';
  if (!form.photos.length) return 'Sube al menos una foto.';
  if (form.variable && !form.variations.length) return 'Crea las variantes, o desmarca "Tiene variantes".';
  if (form.variable && !sameVariations(form)) return 'Cambiaste las opciones: pulsa "Crear variantes" para actualizarlas.';
  if (prices.some((p) => p.price < 1)) return 'El precio debe ser mayor que 0.';
  if (prices.some((p) => p.salePrice >= p.price)) return 'La oferta debe ser menor que el precio.';
  return null;
}

function sameVariations(form) {
  const wanted = combine(readAttributes(form.attributes), form.variations, form);
  return wanted.length === form.variations.length && wanted.every((v) => form.variations.includes(v));
}

function ProductDialog({ product, categories, brands, links, onClose }) {
  const isNew = !product.id;
  const [original] = useState(product); // The live data can change while this is open
  const [initial] = useState(() => toForm(product, links));
  const [form, setForm] = useState(initial);
  const [busy, run] = useAction();
  const set = (key) => (value) => setForm((f) => ({ ...f, [key]: value }));
  const setVariation = (id, key) => (value) => setForm((f) => ({ ...f, variations: f.variations.map((v) => (v.id === id ? { ...v, [key]: value } : v)) }));
  const setAttribute = (i, key) => (value) => setForm((f) => ({ ...f, attributes: f.attributes.map((a, j) => (j === i ? { ...a, [key]: value } : a)) }));

  const save = async (e) => {
    e.preventDefault();
    const done = await run(async () => {
      const problem = check(form);
      if (problem) throw new Error(problem);
      const brand = brands.find((b) => b.id === form.brandId);
      if (!brand) throw new Error('Esa marca ya no existe.');
      // The app shows the photo of every variation, so none can be empty
      const variations = form.variable ? form.variations.map((v) => ({ ...v, image: v.image || form.photos[0] })) : [];
      const cheapest = form.variable ? [...variations].sort((a, b) => a.price - b.price)[0] : form;
      const data = {
        title: form.title.trim(), description: form.description.trim(), sku: form.sku.trim(),
        brand: { id: brand.id, name: brand.name ?? '', image: brand.image ?? '', isFeatured: brand.isFeatured ?? false, productsCount: brand.productsCount ?? 0 },
        categoryId: form.categoryId, isFeatured: form.isFeatured, weight: form.weight, thumbnail: form.photos[0], images: form.photos.slice(1),
        price: cheapest.price, salePrice: cheapest.salePrice,
        stock: form.variable ? variations.reduce((sum, v) => sum + v.stock, 0) : form.stock,
        productType: form.variable ? VARIABLE : SINGLE,
        productAttributes: form.variable ? readAttributes(form.attributes) : [], productVariations: variations,
      };
      const id = original.id ?? doc(collection(db, 'Products')).id;
      const more = form.more.filter((c) => c !== form.categoryId);
      const oldLinks = links.filter((l) => l.productId === id);
      const saveLinks = (transaction) => {
        oldLinks.filter((l) => !more.includes(l.categoryId)).forEach((l) => transaction.delete(doc(db, l.path)));
        more.filter((c) => !oldLinks.some((l) => l.categoryId === c))
          .forEach((c) => transaction.set(doc(db, 'ProductCategory', `${c}_${id}`), { productId: id, categoryId: c }));
        if (original.brand?.id !== brand.id) {
          transaction.update(doc(db, 'Brands', brand.id), { productsCount: increment(1) });
          if (brands.some((b) => b.id === original.brand?.id)) transaction.update(doc(db, 'Brands', original.brand.id), { productsCount: increment(-1) });
        }
      };
      if (isNew) {
        await runTransaction(db, async (transaction) => {
          transaction.set(doc(db, 'Products', id), { ...data, date: serverTimestamp() });
          saveLinks(transaction);
        });
      } else {
        await updateProduct(original, data, saveLinks);
      }
    }, isNew ? 'Producto agregado' : 'Producto guardado');
    if (done) onClose();
  };

  const remove = async () => {
    if (!await confirmDialog('Eliminar producto', `"${original.title}" dejará de aparecer en la app. Los pedidos anteriores no cambian.`, 'Eliminar')) return;
    const done = await run(() => runTransaction(db, async (transaction) => {
      transaction.delete(doc(db, 'Products', original.id));
      links.filter((l) => l.productId === original.id).forEach((l) => transaction.delete(doc(db, l.path)));
      if (brands.some((b) => b.id === original.brand?.id)) transaction.update(doc(db, 'Brands', original.brand.id), { productsCount: increment(-1) });
    }), 'Producto eliminado');
    if (done) onClose();
  };

  return html`<${Dialog} title=${isNew ? 'Agregar producto' : 'Editar producto'} onClose=${onClose} dirty=${JSON.stringify(form) !== JSON.stringify(initial)} wide>
    <form onSubmit=${save}><div class="body grid">
      <div class="field full"><span>Fotos</span><${Photos} value=${form.photos} onChange=${set('photos')} folder="Products" /><small>La primera es la principal. Se ven mejor cuadradas.</small></div>
      <${Field} label="Nombre" full><${Text} value=${form.title} onChange=${set('title')} maxlength="150" /><//>
      <${Field} label="Descripción" full><textarea rows="4" value=${form.description} onInput=${(e) => set('description')(e.target.value)}></textarea><//>
      <${Field} label="Marca"><${Select} value=${form.brandId} onChange=${set('brandId')} options=${[['', 'Elige una marca'], ...[...brands].sort(byName('name')).map((b) => [b.id, b.name])]} /><//>
      <${Field} label="Categoría"><${Select} value=${form.categoryId} onChange=${set('categoryId')} options=${[['', 'Elige una categoría'], ...categories]} /><//>
      <details class="full"><summary>Mostrar también en otras categorías (${form.more.filter((c) => c !== form.categoryId).length})</summary>
        <div class="checks">${categories.filter(([id]) => id !== form.categoryId).map(([id, name]) => html`<${Check} key=${id} label=${name} value=${form.more.includes(id)}
          onChange=${(on) => set('more')(on ? [...form.more, id] : form.more.filter((c) => c !== id))} />`)}</div></details>
      <${Field} label="SKU" hint="Código interno, opcional"><${Text} value=${form.sku} onChange=${set('sku')} /><//>
      <${Field} label="Peso en gramos" hint="Con su embalaje. 0 para usar el peso normal de Ajustes"><${Amount} value=${form.weight} onChange=${set('weight')} /><//>
      <div class="full checks"><${Check} label="Mostrar en Productos Populares" value=${form.isFeatured} onChange=${set('isFeatured')} />
        <${Check} label="Tiene variantes (talla, color…)" value=${form.variable} onChange=${(on) => setForm((f) => ({ ...f, variable: on, attributes: on && !f.attributes.length ? [{ name: '', values: '' }] : f.attributes }))} /></div>
      ${!form.variable ? html`<${Field} label="Precio"><${Amount} value=${form.price} onChange=${set('price')} /><//>
        <${Field} label="Precio de oferta" hint="0 si no está en oferta"><${Amount} value=${form.salePrice} onChange=${set('salePrice')} /><//>
        <${Field} label="Stock"><${Amount} value=${form.stock} onChange=${set('stock')} /><//>` : html`<section class="full"><h3>Opciones</h3>
        ${form.attributes.map((a, i) => html`<div class="option" key=${i}><${Field} label="Opción"><${Text} value=${a.name} onChange=${setAttribute(i, 'name')} placeholder="Talla" /><//>
          <${Field} label="Valores, separados por coma"><${Text} value=${a.values} onChange=${setAttribute(i, 'values')} placeholder="S, M, L" /><//>
          <button type="button" class="plain" aria-label="Quitar opción" onClick=${() => set('attributes')(form.attributes.filter((_, j) => j !== i))}><${Icon} name="trash" /></button></div>`)}
        <div class="actions"><button type="button" onClick=${() => set('attributes')([...form.attributes, { name: '', values: '' }])}>Agregar opción</button>
          <button type="button" onClick=${() => { const list = readAttributes(form.attributes); set('variations')(list.length ? combine(list, form.variations, form) : []); }}>Crear variantes</button></div>
        ${form.variations.length > 0 && html`<div class="table"><table><thead><tr><th>Variante</th><th>Foto</th><th class="num">Precio</th><th class="num">Oferta</th><th class="num">Stock</th></tr></thead>
          <tbody>${form.variations.map((v) => { const name = Object.values(v.attributeValues ?? {}).join(' / '); return html`<tr key=${v.id}><td>${name}</td>
            <td><${Select} aria-label=${`Foto de ${name}`} value=${v.image} onChange=${setVariation(v.id, 'image')} options=${[['', 'Principal'], ...form.photos.map((url, i) => [url, `Foto ${i + 1}`]), ...(v.image && !form.photos.includes(v.image) ? [[v.image, 'Actual']] : [])]} /></td>
            ${['price', 'salePrice', 'stock'].map((key) => html`<td class="num" key=${key}><${Amount} class="quick" aria-label=${`${LABELS[key]} de ${name}`} value=${v[key]} onChange=${setVariation(v.id, key)} /></td>`)}</tr>`; })}</tbody></table></div>`}
      </section>`}
    </div><footer>${!isNew && html`<button type="button" class="danger" disabled=${busy} onClick=${remove}>Eliminar</button>`}
      <button class="primary" disabled=${busy}>${busy ? 'Guardando…' : 'Guardar'}</button></footer></form><//>`;
}
