// Contrôle des données reçues. Chaque fonction renvoie une valeur propre ou lève une erreur 400.
const { HttpError } = require('./errors');

function text(value, label, max, { required = true } = {}) {
  if (value === undefined || value === null || (typeof value === 'string' && value.trim() === '')) {
    if (required) throw new HttpError(400, `${label} : champ requis`);
    return null;
  }
  if (typeof value !== 'string') throw new HttpError(400, `${label} : texte attendu`);
  const clean = value.trim();
  if (clean.length > max) throw new HttpError(400, `${label} : ${max} caractères maximum`);
  return clean;
}

function email(value, { required = false } = {}) {
  const clean = text(value, 'Email', 120, { required });
  if (clean !== null && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(clean)) {
    throw new HttpError(400, 'Email : adresse invalide');
  }
  return clean;
}

// 72 octets : au-delà, bcrypt ignore la fin du mot de passe.
function password(value, { required = true } = {}) {
  if (!required && (value === undefined || value === null || value === '')) return null;
  if (typeof value !== 'string' || value.length < 8 || Buffer.byteLength(value) > 72) {
    throw new HttpError(400, 'Mot de passe : entre 8 et 72 caractères');
  }
  return value;
}

function number(value, label, min, max) {
  // Number(null) et Number('') valent 0 : il faut donc refuser explicitement les valeurs vides.
  const isNumeric = typeof value === 'number' || (typeof value === 'string' && value.trim() !== '');
  const parsed = isNumeric ? Number(value) : NaN;
  if (!Number.isFinite(parsed) || parsed < min || parsed > max) {
    throw new HttpError(400, `${label} : nombre attendu entre ${min} et ${max}`);
  }
  return parsed;
}

function integer(value, label, min, max) {
  const parsed = number(value, label, min, max);
  if (!Number.isInteger(parsed)) throw new HttpError(400, `${label} : nombre entier attendu`);
  return parsed;
}

const id = (value, label = 'Identifiant') => integer(value, label, 1, 2147483647);

module.exports = { text, email, password, number, integer, id };
