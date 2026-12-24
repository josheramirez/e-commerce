// Shipping cost of an order. The app has the same calculation in lib/features/shop/models/shipping_rates.dart
import { readFileSync } from 'node:fs';

/** Region -> communes. The app (lib/utils/constants/chile.dart) and the panel (admin/js/chile.js) have the same list. */
export const CHILE = JSON.parse(readFileSync(new URL('./chile.json', import.meta.url), 'utf8'));
export const DEFAULT_SHIPPING_COST = 5000; // Until the owner sets it in the panel

const isPrice = (value) => typeof value === 'number' && Number.isFinite(value) && value >= 0;

/**
 * The price of the commune, or of its region, or the general one. Null if the address
 * doesn't have a region and commune of the list.
 */
export function shippingCost(settings, address, subtotal) {
  const { State: region, City: commune } = address ?? {};
  if (!Object.hasOwn(CHILE, region ?? '') || !CHILE[region].includes(commune)) return null;
  if (settings?.freeShippingFrom > 0 && subtotal >= settings.freeShippingFrom) return 0;
  return [settings?.shippingCommunes?.[commune], settings?.shippingRegions?.[region], settings?.shippingCost, DEFAULT_SHIPPING_COST].find(isPrice);
}
