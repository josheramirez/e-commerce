// Shipping cost of an order. The app has the same calculation in lib/features/shop/models/shipping_rates.dart
import { readFileSync } from 'node:fs';

/** Region -> communes. The app (lib/utils/constants/chile.dart) and the panel (admin/js/chile.js) have the same list. */
export const CHILE = JSON.parse(readFileSync(new URL('./chile.json', import.meta.url), 'utf8'));
// Until the owner sets them in the panel
export const DEFAULT_SHIPPING_COST = 5000;
export const DEFAULT_WEIGHT = 300; // Grams

const isPrice = (value) => typeof value === 'number' && Number.isFinite(value) && value >= 0;

const isPositive = (value) => isPrice(value) && value > 0;

/** Prices by weight, from the lightest. The settings saved before have only one price, for any weight. */
function tiersOf(settings) {
  const tiers = Array.isArray(settings?.shippingTiers) ? settings.shippingTiers.filter((t) => isPositive(t?.upTo) && isPrice(t.cost)) : [];
  if (tiers.length) return tiers.sort((a, b) => a.upTo - b.upTo);
  const cost = isPrice(settings?.shippingCost) ? settings.shippingCost : DEFAULT_SHIPPING_COST;
  return [{ upTo: 1e9, cost, regions: settings?.shippingRegions, communes: settings?.shippingCommunes }];
}

/** Grams of the lines ({ weight, quantity }). The products without weight use the one of the settings. */
export function orderWeight(settings, lines) {
  const normal = isPositive(settings?.defaultWeight) ? settings.defaultWeight : DEFAULT_WEIGHT;
  return lines.reduce((sum, { weight, quantity }) => sum + Math.round(isPositive(weight) ? weight : normal) * quantity, 0);
}

/**
 * The price of the commune, or of its region, or the general one, for that weight in grams.
 * An order heavier than the last tier is charged as several packages.
 * Null if the address doesn't have a region and commune of the list.
 */
export function shippingCost(settings, address, subtotal, weight) {
  const { State: region, City: commune } = address ?? {};
  if (!Object.hasOwn(CHILE, region ?? '') || !CHILE[region].includes(commune)) return null;
  if (settings?.freeShippingFrom > 0 && subtotal >= settings.freeShippingFrom) return 0;
  const tiers = tiersOf(settings);
  const last = tiers.at(-1);
  const price = (tier) => [tier.communes?.[commune], tier.regions?.[region], tier.cost].find(isPrice);
  const fullPackages = Math.max(0, Math.ceil(weight / last.upTo) - 1);
  const rest = weight - fullPackages * last.upTo;
  return fullPackages * price(last) + price(tiers.find((tier) => rest <= tier.upTo));
}
