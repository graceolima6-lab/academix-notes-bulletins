const express = require('express');
const bcrypt = require('bcryptjs');
const pool = require('../db');
const { allow } = require('../middleware/auth');
const check = require('../utils/validation');
const { HttpError } = require('../utils/errors');

const router = express.Router();

// Fiche liée à un compte selon son rôle. Un administrateur n'en a pas.
const PROFILES = {
  student: { table: 'students', field: 'student_id', label: 'Étudiant' },
  teacher: { table: 'teachers', field: 'teacher_id', label: 'Enseignant' },
};

// Le mot de passe, même haché, n'est jamais renvoyé.
const SELECT = `
  SELECT u.id, u.name, u.email, u.role, u.created_at,
         (SELECT MIN(s.id) FROM students s WHERE s.user_id = u.id) AS student_id,
         (SELECT MIN(t.id) FROM teachers t WHERE t.user_id = u.id) AS teacher_id
  FROM users u`;

// Les comptes de connexion sont gérés uniquement par l'administrateur.
router.use(allow('admin'));

function readBody(body = {}, { passwordRequired }) {
  if (body.role !== 'admin' && !Object.hasOwn(PROFILES, body.role)) {
    throw new HttpError(400, 'Rôle invalide');
  }
  const profile = PROFILES[body.role];
  const profileId = profile && body[profile.field];
  return {
    name: check.text(body.name, 'Nom', 120),
    email: check.email(body.email, { required: true }).toLowerCase(),
    role: body.role,
    password: check.password(body.password, { required: passwordRequired }),
    profileId: profileId === undefined || profileId === null ? null : check.id(profileId, profile.label),
  };
}

async function findUser(id) {
  const [rows] = await pool.query(`${SELECT} WHERE u.id = ?`, [id]);
  if (!rows.length) throw new HttpError(404, 'Utilisateur introuvable');
  return rows[0];
}

// Exécute plusieurs requêtes en bloc : si l'une échoue, aucune n'est conservée.
async function transaction(work) {
  const connection = await pool.getConnection();
  try {
    await connection.beginTransaction();
    const result = await work(connection);
    await connection.commit();
    return result;
  } catch (err) {
    await connection.rollback();
    throw err;
  } finally {
    connection.release();
  }
}

// Relie le compte à sa fiche, sans jamais prendre celle d'un autre compte.
async function linkProfile(connection, userId, { role, profileId }) {
  await connection.query('UPDATE students SET user_id = NULL WHERE user_id = ?', [userId]);
  await connection.query('UPDATE teachers SET user_id = NULL WHERE user_id = ?', [userId]);
  if (profileId === null) return;
  const { table, label } = PROFILES[role];
  const [result] = await connection.query(
    `UPDATE ${table} SET user_id = ? WHERE id = ? AND user_id IS NULL`,
    [userId, profileId]
  );
  if (!result.affectedRows) {
    throw new HttpError(409, `${label} : fiche introuvable ou déjà liée à un autre compte`);
  }
}

router.get('/', async (req, res) => {
  const [rows] = await pool.query(`${SELECT} ORDER BY u.name`);
  res.json(rows);
});

router.post('/', async (req, res) => {
  const data = readBody(req.body, { passwordRequired: true });
  const hash = await bcrypt.hash(data.password, 10);
  const id = await transaction(async (connection) => {
    const [result] = await connection.query(
      'INSERT INTO users (name, email, password_hash, role) VALUES (?, ?, ?, ?)',
      [data.name, data.email, hash, data.role]
    );
    await linkProfile(connection, result.insertId, data);
    return result.insertId;
  });
  res.status(201).json(await findUser(id));
});

// Sans mot de passe dans la requête, l'ancien est conservé.
router.put('/:id', async (req, res) => {
  const id = check.id(req.params.id);
  const data = readBody(req.body, { passwordRequired: false });
  await findUser(id);
  if (id === req.user.id && data.role !== 'admin') {
    throw new HttpError(400, 'Vous ne pouvez pas retirer votre propre rôle d\'administrateur');
  }
  const hash = data.password && (await bcrypt.hash(data.password, 10));
  await transaction(async (connection) => {
    await connection.query('UPDATE users SET name = ?, email = ?, role = ? WHERE id = ?', [
      data.name,
      data.email,
      data.role,
      id,
    ]);
    if (hash) await connection.query('UPDATE users SET password_hash = ? WHERE id = ?', [hash, id]);
    await linkProfile(connection, id, data);
  });
  res.json(await findUser(id));
});

router.delete('/:id', async (req, res) => {
  const id = check.id(req.params.id);
  if (id === req.user.id) throw new HttpError(400, 'Vous ne pouvez pas supprimer votre propre compte');
  const [result] = await pool.query('DELETE FROM users WHERE id = ?', [id]);
  if (!result.affectedRows) throw new HttpError(404, 'Utilisateur introuvable');
  res.json({ message: 'Utilisateur supprimé' });
});

module.exports = router;
