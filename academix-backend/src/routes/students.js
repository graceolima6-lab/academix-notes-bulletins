const express = require('express');
const pool = require('../db');
const { allow } = require('../middleware/auth');
const check = require('../utils/validation');
const { HttpError } = require('../utils/errors');

const router = express.Router();
const FIELDS = 's.id, s.user_id, s.matricule, s.full_name, s.promotion, s.email';

function readBody(body = {}) {
  return {
    matricule: check.text(body.matricule, 'Matricule', 50),
    full_name: check.text(body.full_name, 'Nom complet', 120),
    promotion: check.text(body.promotion, 'Promotion', 80),
    email: check.email(body.email),
  };
}

async function findStudent(id) {
  const [rows] = await pool.query(`SELECT ${FIELDS} FROM students s WHERE s.id = ?`, [id]);
  if (!rows.length) throw new HttpError(404, 'Étudiant introuvable');
  return rows[0];
}

// L'enseignant ne voit que les étudiants des promotions où il donne cours.
// Filtres facultatifs : ?search=...&promotion=...
router.get('/', allow('admin', 'teacher'), async (req, res) => {
  const where = [];
  const params = [];
  if (req.user.role === 'teacher') {
    where.push('s.promotion IN (SELECT promotion FROM courses WHERE teacher_id = ?)');
    params.push(req.user.teacher_id);
  }
  if (typeof req.query.promotion === 'string' && req.query.promotion.trim()) {
    where.push('s.promotion = ?');
    params.push(req.query.promotion.trim());
  }
  if (typeof req.query.search === 'string' && req.query.search.trim()) {
    const like = `%${req.query.search.trim()}%`;
    where.push('(s.matricule LIKE ? OR s.full_name LIKE ? OR s.email LIKE ?)');
    params.push(like, like, like);
  }
  const [rows] = await pool.query(
    `SELECT ${FIELDS} FROM students s
     ${where.length ? `WHERE ${where.join(' AND ')}` : ''}
     ORDER BY s.full_name`,
    params
  );
  res.json(rows);
});

router.get('/:id', allow('admin'), async (req, res) => {
  res.json(await findStudent(check.id(req.params.id)));
});

router.post('/', allow('admin'), async (req, res) => {
  const data = readBody(req.body);
  const [result] = await pool.query(
    'INSERT INTO students (matricule, full_name, promotion, email) VALUES (?, ?, ?, ?)',
    [data.matricule, data.full_name, data.promotion, data.email]
  );
  res.status(201).json(await findStudent(result.insertId));
});

// user_id n'est jamais modifié ici : le lien avec le compte de connexion est conservé.
router.put('/:id', allow('admin'), async (req, res) => {
  const id = check.id(req.params.id);
  const data = readBody(req.body);
  await findStudent(id);
  await pool.query(
    'UPDATE students SET matricule = ?, full_name = ?, promotion = ?, email = ? WHERE id = ?',
    [data.matricule, data.full_name, data.promotion, data.email, id]
  );
  res.json(await findStudent(id));
});

router.delete('/:id', allow('admin'), async (req, res) => {
  const [result] = await pool.query('DELETE FROM students WHERE id = ?', [check.id(req.params.id)]);
  if (!result.affectedRows) throw new HttpError(404, 'Étudiant introuvable');
  res.json({ message: 'Étudiant supprimé' });
});

module.exports = router;
