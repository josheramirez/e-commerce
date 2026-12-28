// The data of the store used by more than one page.
import { Timestamp, collection, collectionGroup, orderBy, query, where } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-firestore.js';
import { db, useLive } from './firebase.js';

const useCollection = (name) => useLive(name, () => collection(db, name));

export const useProducts = () => useCollection('Products');
export const useCategories = () => useCollection('Categories');
export const useBrands = () => useCollection('Brands');
export const useBanners = () => useCollection('Banners');
export const useNews = () => useCollection('News');
export const useProductCategories = () => useCollection('ProductCategory');
export const useBrandCategories = () => useCollection('BrandCategory');
export const useStaff = () => useCollection('Staff');
export const useSettings = () => useCollection('Settings');
export const useStaffSettings = () => useCollection('StaffSettings');

/** The orders of all the customers of the last days, the newest first */
export function useOrders(days = 90) {
  return useLive(`orders ${days}`, () => {
    const from = new Date();
    from.setHours(0, 0, 0, 0);
    from.setDate(from.getDate() - days);
    return query(collectionGroup(db, 'Orders'), where('orderDate', '>=', Timestamp.fromDate(from)), orderBy('orderDate', 'desc'));
  });
}

export const STATUS = {
  pending: 'Pendiente', processing: 'En preparación', shipped: 'En camino', delivered: 'Entregado', cancelled: 'Cancelado',
};
export const PAYMENT = { waiting: 'Sin pagar', pending: 'Pago en revisión', paid: 'Pagado', rejected: 'Pago rechazado', expired: 'Sin pagar', refunded: 'Pago devuelto' };
/** State of the payment with Mercado Pago, or null if the order is paid in another way */
export const paymentOf = (order) => (order.paymentMethod === 'Mercado Pago' ? (PAYMENT[order.payment?.status] ? order.payment.status : 'waiting') : null);
export const statusOf = (order) => { const status = String(order.status).split('.')[1]; return STATUS[status] ? status : 'pending'; };

export const isVariable = (product) => product.productType === 'ProductType.variable';
export const stockOf = (product) => (isVariable(product)
  ? (product.productVariations ?? []).reduce((sum, v) => sum + (Number(v.stock) || 0), 0)
  : Number(product.stock) || 0);
