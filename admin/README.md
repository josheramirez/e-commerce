# Panel de la tienda

Web para que el dueño y los trabajadores manejen pedidos, productos, contenido y clientes. No necesita compilarse.

- `js/pages/`: una página por sección. `js/ui.js`: piezas comunes. `js/firebase.js`: conexión.
- El acceso lo dan las reglas (`firestore.rules`, `storage.rules`) y el servidor (`functions/index.js`), no esta página.
- El correo del dueño va en `functions/.env.flutter-backend-808a3` (no está en git): `OWNER_EMAIL=correo`

## Probar en el computador

Usa una copia local de Firebase, nunca la tienda real. Necesita `functions/.env.demo-copia` con `OWNER_EMAIL`.

    firebase emulators:start --project demo-copia

Panel: http://127.0.0.1:5050. Las cuentas se crean en http://127.0.0.1:4000/auth

## Publicar

    firebase deploy --only hosting:lacopiachina-admin,functions,firestore,storage --project flutter-backend-808a3
