// List of products that Meta reads for the catalog of WhatsApp, without Firebase, so it can be tested alone.

const STORE = 'https://lacopiachina.web.app';
const COLUMNS = ['id', 'title', 'description', 'availability', 'condition', 'price', 'sale_price', 'link', 'image_link',
  'additional_image_link', 'brand', 'item_group_id', 'color', 'additional_variant_attribute'];
const MAX_PHOTOS = 10;
const MAX_ID = 100;

const clean = (text, max) => String(text ?? '').replace(/\s+/g, ' ').trim().slice(0, max);

/** Id in the catalog. The orders of WhatsApp come with it, and it says which product and variation they are. */
export const catalogId = (productId, variationId = '') => (variationId ? `${productId}:${variationId}` : productId);

/** The same photo as JPG: Meta doesn't read WebP. Empty if it isn't a photo of the store. */
export function jpgUrl(url) {
  try {
    const { hostname, pathname } = new URL(url);
    const file = hostname === 'firebasestorage.googleapis.com' && pathname.match(/^\/v0\/b\/[^/]+\/o\/([^/]+)$/)?.[1];
    if (!file) return '';
    return `${STORE}/photos/jpg/${decodeURIComponent(file).split('/').map(encodeURIComponent).join('/')}.jpg`;
  } catch {
    return ''; // Without photo, or badly written address
  }
}

/** File of Storage that an address of jpgUrl asks for, written like the ones of photoPath. Null if it is another address. */
export const jpgSource = (path) => {
  const file = path.match(/^\/photos\/jpg\/(.+)\.jpg$/)?.[1];
  return file ? `/photos/${file}` : null;
};

/** Rows of a product: one, or one for each variation. The price is the same that priceOrder (order.js) charges. */
function rows(id, product) {
  const isVariable = product.productType === 'ProductType.variable';
  const variations = product.productVariations ?? [];
  return (isVariable ? variations : [null]).flatMap((variation) => {
    // With a repeated id the store always sells the first one (priceOrder)
    if (variation && variations.find((v) => v.id === variation.id) !== variation) return [];
    const source = variation ?? product;
    const normal = Number(source.price) || 0;
    const sale = Number(source.salePrice) || 0;
    const price = sale > 0 ? Math.max(sale, normal) : normal;
    const photos = [...new Set([variation?.image, product.thumbnail, ...(product.images ?? [])].map(jpgUrl).filter(Boolean))];
    const itemId = catalogId(id, variation?.id);
    const title = clean(product.title, 200);
    // Meta rejects the products without these. Without its id, a variation could not be ordered
    if (!title || !(price > 0) || !photos.length || itemId.length > MAX_ID || (variation && !variation.id)) return [];

    const options = Object.entries(variation?.attributeValues ?? {}).filter(([, value]) => value);
    const values = options.map(([, value]) => value).join(', ');
    const others = options.filter(([name]) => name.toLowerCase() !== 'color');
    return [{
      id: itemId,
      title: values ? clean(`${title} - ${values}`, 200) : title,
      description: clean(variation?.description || product.description || title, 9999),
      availability: Number(source.stock) > 0 ? 'in stock' : 'out of stock',
      condition: 'new',
      price: `${Math.round(price)} CLP`,
      sale_price: sale > 0 && sale < price ? `${Math.round(sale)} CLP` : '',
      link: `${STORE}/?product=${encodeURIComponent(id)}`,
      image_link: photos[0],
      additional_image_link: photos.slice(1, MAX_PHOTOS).join(','),
      brand: clean(product.brand?.name, 100),
      item_group_id: variation ? id : '',
      color: clean(options.find(([name]) => name.toLowerCase() === 'color')?.[1], 200),
      // Commas and colons separate the attributes
      additional_variant_attribute: others.slice(0, 3)
        .map((option) => option.map((text) => clean(String(text).replace(/[,:]/g, ' '), 100)).join(':')).join(','),
    }];
  });
}

const cell = (value) => (/[",\n]/.test(value) ? `"${value.replaceAll('"', '""')}"` : value);

/** The file for Meta, from a list of [id, data] */
export const catalogCsv = (products) =>
  [COLUMNS, ...products.flatMap(([id, product]) => rows(id, product)).map((row) => COLUMNS.map((column) => cell(row[column])))]
    .map((line) => `${line.join(',')}\n`).join('');
