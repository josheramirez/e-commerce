import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { setGlobalOptions } from 'firebase-functions/v2';

initializeApp();
export const db = getFirestore();

// Same region as the database. The low limit of instances avoids surprises in the bill.
setGlobalOptions({ region: 'southamerica-west1', maxInstances: 5 });
