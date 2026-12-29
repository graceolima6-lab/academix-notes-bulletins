const jwt = require('jsonwebtoken');
const pool = require('../db');
const { jwtSecret } = require('../config');
const { HttpError } = require('../utils/errors');

// Relit le compte en base : un compte supprimé ou dont le rôle change perd ses droits aussitôt.
async function loadUser(userId) {
  const [rows] = await pool.query(
    `SELECT u.id, u.name, u.email, u.role,
            (SELECT MIN(s.id) FROM students s WHERE s.user_id = u.id) AS student_id,
            (SELECT MIN(t.id) FROM teachers t WHERE t.user_id = u.id) AS teacher_id
     FROM users u WHERE u.id = ?`,
    [userId]
  );
  return rows[0] || null;
}

// Vérifie l'en-tête « Authorization: Bearer <jeton> » et place l'utilisateur dans req.user.
async function authenticate(req, res, next) {
  const [scheme, token] = (req.headers.authorization || '').split(' ');
  if (scheme !== 'Bearer' || !token) throw new HttpError(401, 'Connexion requise');

  let payload;
  try {
    payload = jwt.verify(token, jwtSecret, { algorithms: ['HS256'] });
  } catch {
    throw new HttpError(401, 'Session expirée ou invalide');
  }
  const user = await loadUser(payload.sub);
  if (!user) throw new HttpError(401, 'Session expirée ou invalide');
  req.user = user;
  next();
}

// Autorise uniquement les rôles indiqués, par exemple allow('admin').
const allow = (...roles) => (req, res, next) => {
  if (!roles.includes(req.user.role)) throw new HttpError(403, 'Action non autorisée pour votre rôle');
  next();
};

module.exports = { authenticate, allow, loadUser };
