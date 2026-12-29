const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { rateLimit } = require('express-rate-limit');
const pool = require('../db');
const { jwtSecret, jwtExpiresIn } = require('../config');
const { authenticate, loadUser } = require('../middleware/auth');
const { HttpError } = require('../utils/errors');

const router = express.Router();

// Freine les essais de mots de passe : 10 échecs maximum par quart d'heure et par adresse IP.
const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 10,
  skipSuccessfulRequests: true,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Trop de tentatives. Réessayez dans quelques minutes.' },
});

// Comparée quand l'identifiant est inconnu, pour que la durée de réponse ne révèle pas les comptes existants.
const DUMMY_HASH = bcrypt.hashSync('compte-inexistant', 10);

// L'identifiant est un email ou, pour un étudiant qui a un compte, son matricule.
async function findAccount(identifier) {
  const sql = identifier.includes('@')
    ? 'SELECT id, password_hash FROM users WHERE LOWER(email) = LOWER(?)'
    : `SELECT u.id, u.password_hash FROM users u
       JOIN students s ON s.user_id = u.id WHERE s.matricule = ?`;
  const [rows] = await pool.query(sql, [identifier]);
  return rows[0];
}

router.post('/login', loginLimiter, async (req, res) => {
  const { email, password } = req.body || {};
  if (typeof email !== 'string' || typeof password !== 'string' || !email.trim() || !password) {
    throw new HttpError(400, 'Identifiant et mot de passe requis');
  }

  const account = await findAccount(email.trim());
  const valid = await bcrypt.compare(password, account ? account.password_hash : DUMMY_HASH);
  if (!account || !valid) throw new HttpError(401, 'Identifiant ou mot de passe incorrect');

  const token = jwt.sign({}, jwtSecret, { subject: String(account.id), expiresIn: jwtExpiresIn });
  res.json({ token, user: await loadUser(account.id) });
});

router.get('/me', authenticate, (req, res) => res.json({ user: req.user }));

module.exports = router;
