// Connection with Firebase. In localhost it uses the local emulators, never the real store.
import { initializeApp } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-app.js';
import { connectAuthEmulator, getAuth } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-auth.js';
import { connectFirestoreEmulator, getFirestore, onSnapshot, writeBatch } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-firestore.js';
import { connectFunctionsEmulator, getFunctions, httpsCallable } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-functions.js';
import { connectStorageEmulator, getDownloadURL, getStorage, ref, uploadBytes } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-storage.js';
import { useEffect, useState } from '../vendor/preact-htm.js';

const local = ['localhost', '127.0.0.1'].includes(location.hostname);

// These values are public: the access is protected by the rules and the server
const app = initializeApp({
  apiKey: 'AIzaSyBRBzjU-VFBojV4Zwc1SSI1QJgMzkJnvWQ',
  appId: '1:846112485316:web:be7b4822443c94bcce7e91',
  projectId: local ? 'demo-copia' : 'flutter-backend-808a3',
  authDomain: 'flutter-backend-808a3.firebaseapp.com',
  storageBucket: local ? 'demo-copia.appspot.com' : 'flutter-backend-808a3.firebasestorage.app',
  messagingSenderId: '846112485316',
});

export const auth = getAuth(app);
export const db = getFirestore(app);
const functions = getFunctions(app, 'southamerica-west1');
const storage = getStorage(app);
auth.languageCode = 'es';

if (local) {
  connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
  connectFirestoreEmulator(db, '127.0.0.1', 8080);
  connectFunctionsEmulator(functions, '127.0.0.1', 5001);
  connectStorageEmulator(storage, '127.0.0.1', 9199);
}

/** Calls a function of the server (functions/index.js) */
export const callServer = async (name, data = {}) => (await httpsCallable(functions, name)(data)).data;

const live = new Map();

/**
 * Data that updates by itself when it changes in the database. Every page with the same
 * `key` shares one download. `data` is null while it loads.
 */
export function useLive(key, makeQuery) {
  const [, update] = useState(0);
  let entry = live.get(key);
  if (!entry) {
    entry = { data: null, error: null, listeners: new Set() };
    live.set(key, entry);
    const current = entry;
    const notify = () => current.listeners.forEach((listener) => listener());
    onSnapshot(makeQuery(), (snapshot) => {
      current.data = snapshot.docs.map((doc) => ({ ...doc.data(), id: doc.id, path: doc.ref.path }));
      notify();
    }, (error) => {
      current.error = error;
      live.delete(key);
      notify();
    });
  }
  useEffect(() => {
    const listener = () => update((n) => n + 1);
    entry.listeners.add(listener);
    listener();
    return () => entry.listeners.delete(listener);
  }, [entry]);
  return entry;
}

/** Runs many writes; Firestore accepts up to 500 in each batch */
export async function writeAll(writes) {
  for (let i = 0; i < writes.length; i += 400) {
    const batch = writeBatch(db);
    writes.slice(i, i + 400).forEach((write) => write(batch));
    await batch.commit();
  }
}

/** Reduces a photo to WebP, so the app loads fast, uploads it and returns its address */
export async function uploadPhoto(file, folder, maxSize = 1200) {
  const bitmap = await createImageBitmap(file).catch(() => { throw new Error('Ese archivo no es una foto válida.'); });
  const scale = Math.min(1, maxSize / Math.max(bitmap.width, bitmap.height));
  const canvas = document.createElement('canvas');
  canvas.width = Math.round(bitmap.width * scale);
  canvas.height = Math.round(bitmap.height * scale);
  canvas.getContext('2d').drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  // Safari can't create WebP and gives a PNG
  const blob = await new Promise((resolve) => canvas.toBlob(resolve, 'image/webp', 0.85));
  const extension = blob.type === 'image/webp' ? 'webp' : 'png';
  const target = ref(storage, `${folder}/${crypto.randomUUID()}.${extension}`);
  await uploadBytes(target, blob, { contentType: blob.type, cacheControl: 'public, max-age=31536000' });
  return getDownloadURL(target);
}

const MESSAGES = {
  'auth/invalid-credential': 'El correo o la contraseña no son correctos.',
  'auth/wrong-password': 'El correo o la contraseña no son correctos.',
  'auth/user-not-found': 'El correo o la contraseña no son correctos.',
  'auth/invalid-email': 'El correo no es válido.',
  'auth/user-disabled': 'Esta cuenta está desactivada.',
  'auth/too-many-requests': 'Demasiados intentos. Espera unos minutos.',
  'auth/network-request-failed': 'No hay conexión a internet.',
  'auth/popup-blocked': 'El navegador bloqueó la ventana de Google.',
  'auth/unauthorized-domain': 'Falta autorizar esta dirección en Firebase para entrar con Google.',
  'permission-denied': 'No tienes permiso para hacer esto.',
  unavailable: 'No hay conexión a internet.',
  'storage/unauthorized': 'No se pudo subir la foto. Máximo 5 MB.',
};

export function errorText(error) {
  console.error(error);
  if (MESSAGES[error.code]) return MESSAGES[error.code];
  if (error.code === 'functions/internal' || (error.code && !error.code.startsWith('functions/'))) return 'Algo salió mal. Inténtalo de nuevo.';
  return error.message;
}
