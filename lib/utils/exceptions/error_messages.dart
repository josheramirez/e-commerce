/// Messages for the customer by error code. The rest of the codes are technical and show a general message.
String errorMessage(String code) => _messages[code] ?? 'Algo salió mal. Inténtalo de nuevo.';

const _wrongLogin = 'El correo o la contraseña no son correctos.';
const _emailInUse = 'Ese correo ya está registrado.';
const _signInAgain = 'Por seguridad, inicia sesión de nuevo.';
const _noInternet = 'No hay conexión a internet.';
const _invalidLink = 'El enlace o código no es válido o venció. Pide uno nuevo.';

const _messages = {
  'email-already-in-use': _emailInUse,
  'email-already-exists': _emailInUse,
  'invalid-email': 'El correo no es válido.',
  'weak-password': 'La contraseña es muy débil.',
  'user-disabled': 'Esta cuenta está desactivada.',
  'user-not-found': _wrongLogin,
  'wrong-password': _wrongLogin,
  'invalid-password': _wrongLogin,
  'invalid-credential': _wrongLogin,
  'user-mismatch': _wrongLogin,
  'INVALID_LOGIN_CREDENTIALS': _wrongLogin,
  'account-exists-with-different-credential': 'Ya tienes una cuenta con ese correo. Entra con el método que usaste antes.',
  'credential-already-in-use': 'Esos datos ya pertenecen a otra cuenta.',
  'provider-already-linked': 'Tu cuenta ya está vinculada.',
  'requires-recent-login': _signInAgain,
  'user-token-expired': _signInAgain,
  'user-token-revoked': _signInAgain,
  'session-cookie-expired': _signInAgain,
  'unauthenticated': _signInAgain,
  'permission-denied': 'No tienes permiso para hacer esto. Inicia sesión de nuevo.',
  'expired-action-code': _invalidLink,
  'invalid-action-code': _invalidLink,
  'invalid-verification-code': _invalidLink,
  'invalid-verification-id': _invalidLink,
  'too-many-requests': 'Demasiados intentos. Espera unos minutos.',
  'quota-exceeded': 'Demasiados intentos. Espera unos minutos.',
  'network-request-failed': _noInternet,
  'unavailable': _noInternet,
  'invalid-phone-number': 'El teléfono no es válido.',
  'operation-not-allowed': 'Este método no está disponible.',
  'web-storage-unsupported': 'Tu navegador bloquea el almacenamiento. Actívalo para iniciar sesión.',
};
