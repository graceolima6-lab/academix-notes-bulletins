const express = require('express');
const pool = require('../db');
const { allow } = require('../middleware/auth');
const check = require('../utils/validation');
const { HttpError } = require('../utils/errors');

const router = express.Router();
const FIELDS = 'id, user_id, full_name, specialty, phone';

// Toute la gestion des enseignants est réservée à l'administrateur.
router.use(allow('admin'));

function readBody(body = {}) {
  return {
    full_name: check.text(body.full_name, 'Nom complet', 120),
    specialty: check.text(body.specialty, 'Spécialité', 120),
    phone: check.text(body.phone, 'Téléphone', 40, { required: false }),
  };
}

async function findTeacher(id) {
  const [rows] = await pool.query(`SELECT ${FIELDS} FROM teachers WHERE id = ?`, [id]);
  if (!rows.length) throw new HttpError(404, 'Enseignant introuvable');
  return rows[0];
}

router.get('/', async (req, res) => {
  const [rows] = await pool.query(`SELECT ${FIELDS} FROM teachers ORDER BY full_name`);
  res.json(rows);
});

router.get('/:id', async (req, res) => res.json(await findTeacher(check.id(req.params.id))));

router.post('/', async (req, res) => {
  const data = readBody(req.body);
  const [result] = await pool.query(
    'INSERT INTO teachers (full_name, specialty, phone) VALUES (?, ?, ?)',
    [data.full_name, data.specialty, data.phone]
  );
  res.status(201).json(await findTeacher(result.insertId));
});

router.put('/:id', async (req, res) => {
  const id = check.id(req.params.id);
  const data = readBody(req.body);
  await findTeacher(id);
  await pool.query('UPDATE teachers SET full_name = ?, specialty = ?, phone = ? WHERE id = ?', [
    data.full_name,
    data.specialty,
    data.phone,
    id,
  ]);
  res.json(await findTeacher(id));
});

router.delete('/:id', async (req, res) => {
  const [result] = await pool.query('DELETE FROM teachers WHERE id = ?', [check.id(req.params.id)]);
  if (!result.affectedRows) throw new HttpError(404, 'Enseignant introuvable');
  res.json({ message: 'Enseignant supprimé' });
});

module.exports = router;
