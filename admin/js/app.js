// Login, menu and navigation.
import { GoogleAuthProvider, onIdTokenChanged, sendPasswordResetEmail, signInWithEmailAndPassword, signInWithPopup, signOut } from 'https://www.gstatic.com/firebasejs/12.6.0/firebase-auth.js';
import { auth, callServer, errorText } from './firebase.js';
import { Icon, html, render, toast, useAction, useEffect, useState } from './ui.js';
import { statusOf, useOrders } from './data.js';
import { Home } from './pages/home.js';
import { Orders } from './pages/orders.js';
import { Products } from './pages/products.js';
import { Banners, Brands, Categories, News } from './pages/content.js';
import { Users } from './pages/users.js';
import { Settings, Staff } from './pages/owner.js';

const PAGES = [
  ['inicio', 'Inicio', 'home', Home],
  ['pedidos', 'Pedidos', 'orders', Orders],
  ['productos', 'Productos', 'products', Products],
  ['categorias', 'Categorías', 'categories', Categories],
  ['marcas', 'Marcas', 'brands', Brands],
  ['banners', 'Banners', 'banners', Banners],
  ['noticias', 'Noticias', 'news', News],
  ['clientes', 'Clientes', 'users', Users],
  ['equipo', 'Equipo', 'staff', Staff, 'owner'],
  ['ajustes', 'Ajustes', 'settings', Settings, 'owner'],
];

let leaving = false;
const exit = async () => {
  leaving = true;
  await signOut(auth);
  location.reload(); // Also clears the data in memory
};

function Login() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, run] = useAction();
  return html`<main class="login"><form onSubmit=${(e) => { e.preventDefault(); run(() => signInWithEmailAndPassword(auth, email.trim(), password)); }}>
    <div class="brand"><img src="logo.webp" alt="" /><strong>La Copiachina</strong></div>
    <h1>Panel de la tienda</h1>
    <label class="field"><span>Correo</span><input type="email" autocomplete="username" required value=${email} onInput=${(e) => setEmail(e.target.value)} /></label>
    <label class="field"><span>Contraseña</span><input type="password" autocomplete="current-password" required value=${password} onInput=${(e) => setPassword(e.target.value)} /></label>
    <button class="primary" disabled=${busy}>${busy ? 'Entrando…' : 'Entrar'}</button>
    <button type="button" disabled=${busy} onClick=${() => run(() => signInWithPopup(auth, new GoogleAuthProvider()).catch((e) => {
      if (!['auth/popup-closed-by-user', 'auth/cancelled-popup-request'].includes(e.code)) throw e;
    }))}>Entrar con Google</button>
    <button type="button" class="plain" disabled=${busy} onClick=${() => (email.trim()
      ? run(() => sendPasswordResetEmail(auth, email.trim()), 'Si la cuenta existe, te llegará un correo para crear tu contraseña.')
      : toast('Escribe tu correo primero.', 'error'))}>Olvidé mi contraseña</button>
  </form></main>`;
}

function Shell({ role, email }) {
  const [route, setRoute] = useState(location.hash.slice(2));
  useEffect(() => {
    const change = () => { setRoute(location.hash.slice(2)); scrollTo(0, 0); };
    addEventListener('hashchange', change);
    return () => removeEventListener('hashchange', change);
  }, []);
  const orders = useOrders();
  const waiting = orders.data?.filter((order) => statusOf(order) === 'pending').length ?? 0;
  const pages = PAGES.filter(([, , , , only]) => !only || only === role);
  const [current, , , Component] = pages.find(([id]) => id === route) ?? pages[0];
  useEffect(() => { document.title = `${waiting ? `(${waiting}) ` : ''}Panel · La Copiachina`; }, [waiting]);
  return html`<div class="shell">
    <aside>
      <div class="brand"><img src="logo.webp" alt="" /><strong>La Copiachina</strong></div>
      <nav aria-label="Secciones">${pages.map(([id, label, icon]) => html`<a key=${id} href=${`#/${id}`} aria-current=${id === current ? 'page' : null}>
        <${Icon} name=${icon} />${label}${id === 'pedidos' && waiting > 0 && html`<b class="count" title="Pedidos pendientes">${waiting}</b>`}</a>`)}</nav>
      <div class="me"><small title=${email}>${email}</small><small>${role === 'owner' ? 'Dueño' : 'Trabajador'}</small>
        <button class="plain" onClick=${exit}><${Icon} name="logout" />Salir</button></div>
    </aside>
    <main><${Component} role=${role} key=${current} /></main>
  </div>`;
}

function App() {
  const [session, setSession] = useState({ state: 'loading' });
  useEffect(() => {
    let opened = null;
    return onIdTokenChanged(auth, async (user) => {
      if (leaving) return;
      if (!user) { opened = null; setSession({ state: 'login' }); return; }
      if (opened === user.uid) return; // Only the token was renewed
      opened = user.uid;
      setSession({ state: 'loading' });
      try {
        await user.getIdToken(true); // The role may be newer than the saved token
        const { role } = await callServer('adminSession');
        if (role) await user.getIdToken(true);
        setSession({ state: role ? 'open' : 'denied', role, email: user.email });
      } catch (error) {
        opened = null;
        setSession({ state: 'error', message: errorText(error) });
      }
    });
  }, []);
  if (session.state === 'open') return html`<${Shell} ...${session} />`;
  if (session.state === 'login') return html`<${Login} />`;
  if (session.state === 'loading') return html`<p class="center muted">Cargando…</p>`;
  return html`<main class="login"><form onSubmit=${(e) => e.preventDefault()}>
    <h1>${session.state === 'denied' ? 'No tienes acceso al panel' : 'No se pudo entrar'}</h1>
    <p>${session.state === 'denied' ? `La cuenta ${session.email} no es parte del equipo. Pide al dueño que la agregue en Equipo.` : session.message}</p>
    ${session.state === 'error' && html`<button type="button" class="primary" onClick=${() => location.reload()}>Reintentar</button>`}
    <button type="button" onClick=${exit}>Usar otra cuenta</button></form></main>`;
}

const root = document.getElementById('app');
root.textContent = '';
render(html`<${App} />`, root);
