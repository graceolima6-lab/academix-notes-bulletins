const express = require('express');
const pool = require('../db');
const { allow } = require('../middleware/auth');
const check = require('../utils/validation');
const { HttpError } = require('../utils/errors');
const { courseAverage } = require('../utils/grading');

const router = express.Router();
const SELECT_COURSE = `
  SELECT c.id, c.code, c.title, c.promotion, c.credits, c.cc_weight, c.exam_weight,
         c.teacher_id, t.full_name AS teacher_name
  FROM courses c
  LEFT JOIN teachers t ON c.teacher_id = t.id`;

function readBody(body = {}) {
  const data = {
    code: check.text(body.code, 'Code', 30),
    title: check.text(body.title, 'Intitulé', 150),
    promotion: check.text(body.promotion, 'Promotion', 80),
    credits: check.integer(body.credits ?? 4, 'Crédits', 1, 60),
    cc_weight: check.number(body.cc_weight ?? 0.4, 'Pondération CC', 0, 1),
    exam_weight: check.number(body.exam_weight ?? 0.6, 'Pondération examen', 0, 1),
    teacher_id: body.teacher_id == null ? null : check.id(body.teacher_id, 'Enseignant'),
  };
  if (Math.abs(data.cc_weight + data.exam_weight - 1) > 0.001) {
    throw new HttpError(400, 'Les pondérations CC et examen doivent totaliser 100 %');
  }
  return data;
}

async function findCourse(id) {
  const [rows] = await pool.query(`${SELECT_COURSE} WHERE c.id = ?`, [id]);
  if (!rows.length) throw new HttpError(404, 'Cours introuvable');
  return rows[0];
}

// Un enseignant n'accède qu'aux cours qui lui sont affectés.
function assertCanGrade(user, course) {
  if (user.role === 'admin') return;
  if (user.role === 'teacher' && user.teacher_id && user.teacher_id === course.teacher_id) return;
  throw new HttpError(403, 'Ce cours ne vous est pas affecté');
}

// Chaque rôle reçoit sa liste : tous les cours, les siens, ou ceux de sa promotion.
router.get('/', async (req, res) => {
  const { role, teacher_id: teacherId, student_id: studentId } = req.user;
  let where = '';
  let params = [];
  if (role === 'teacher') {
    where = 'WHERE c.teacher_id = ?';
    params = [teacherId];
  } else if (role === 'student') {
    where = 'WHERE c.promotion = (SELECT promotion FROM students WHERE id = ?)';
    params = [studentId];
  }
  const [rows] = await pool.query(`${SELECT_COURSE} ${where} ORDER BY c.code`, params);
  res.json(rows);
});

router.get('/:id', allow('admin', 'teacher'), async (req, res) => {
  const course = await findCourse(check.id(req.params.id));
  assertCanGrade(req.user, course);
  res.json(course);
});

router.post('/', allow('admin'), async (req, res) => {
  const d = readBody(req.body);
  const [result] = await pool.query(
    `INSERT INTO courses (code, title, promotion, credits, cc_weight, exam_weight, teacher_id)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
    [d.code, d.title, d.promotion, d.credits, d.cc_weight, d.exam_weight, d.teacher_id]
  );
  res.status(201).json(await findCourse(result.insertId));
});

router.put('/:id', allow('admin'), async (req, res) => {
  const id = check.id(req.params.id);
  const d = readBody(req.body);
  await findCourse(id);
  await pool.query(
    `UPDATE courses SET code = ?, title = ?, promotion = ?, credits = ?, cc_weight = ?,
            exam_weight = ?, teacher_id = ? WHERE id = ?`,
    [d.code, d.title, d.promotion, d.credits, d.cc_weight, d.exam_weight, d.teacher_id, id]
  );
  res.json(await findCourse(id));
});

router.delete('/:id', allow('admin'), async (req, res) => {
  const [result] = await pool.query('DELETE FROM courses WHERE id = ?', [check.id(req.params.id)]);
  if (!result.affectedRows) throw new HttpError(404, 'Cours introuvable');
  res.json({ message: 'Cours supprimé' });
});

// Feuille de notes : tous les étudiants de la promotion, avec ou sans note.
router.get('/:id/grades', allow('admin', 'teacher'), async (req, res) => {
  const course = await findCourse(check.id(req.params.id));
  assertCanGrade(req.user, course);
  const [rows] = await pool.query(
    `SELECT s.id AS student_id, s.matricule, s.full_name, g.id AS grade_id, g.cc_score, g.exam_score
     FROM students s
     LEFT JOIN grades g ON g.student_id = s.id AND g.course_id = ?
     WHERE s.promotion = ?
     ORDER BY s.full_name`,
    [course.id, course.promotion]
  );
  res.json({
    course,
    students_grades: rows.map((row) => ({
      ...row,
      course_average:
        row.grade_id === null
          ? null
          : courseAverage(row.cc_score, row.exam_score, course.cc_weight, course.exam_weight),
    })),
  });
});

module.exports = { router, findCourse, assertCanGrade };
