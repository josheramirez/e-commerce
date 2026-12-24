// Rules of the admin panel, without Firebase, so they can be tested alone.

export const ROLES = ['owner', 'worker'];
export const STATUSES = ['pending', 'processing', 'shipped', 'delivered', 'cancelled'];

/** The owner of the project always has access, even if nobody has given them a role yet */
export function roleOf(token, ownerEmail) {
  const owner = ownerEmail.trim().toLowerCase();
  if (owner && token?.email_verified === true && token.email?.toLowerCase() === owner) return 'owner';
  return ROLES.includes(token?.role) ? token.role : null;
}

/** New stock of each product (Map of id -> fields) when an order is cancelled */
export function restock(items, products) {
  const changes = new Map();
  for (const { productId, variationId, quantity } of items ?? []) {
    const product = products.get(productId);
    if (!product) continue; // It was deleted from the store
    if (product.productType === 'ProductType.variable') {
      const variations = (changes.get(productId)?.productVariations ?? product.productVariations ?? [])
        .map((v) => (v.id === variationId ? { ...v, stock: (Number(v.stock) || 0) + quantity } : v));
      changes.set(productId, { productVariations: variations, stock: totalStock(variations) });
    } else {
      changes.set(productId, { stock: (changes.get(productId)?.stock ?? (Number(product.stock) || 0)) + quantity });
    }
  }
  return changes;
}

export const totalStock = (variations) => variations.reduce((sum, v) => sum + (Number(v.stock) || 0), 0);
