const express = require('express');
const pool = require('../db');
const { allow } = require('../middleware/auth');
const check = require('../utils/validation');
const { HttpError } = require('../utils/errors');
const { PASS_MARK, courseAverage, summarize } = require('../utils/grading');

const router = express.Router();

// L'administrateur consulte tous les bulletins ; l'étudiant, uniquement le sien.
router.get('/:studentId', allow('admin', 'student'), async (req, res) => {
  const studentId = check.id(req.params.studentId);
  if (req.user.role === 'student' && req.user.student_id !== studentId) {
    throw new HttpError(403, 'Vous ne pouvez consulter que votre propre bulletin');
  }

  const [students] = await pool.query(
    'SELECT id, matricule, full_name, promotion, email FROM students WHERE id = ?',
    [studentId]
  );
  if (!students.length) throw new HttpError(404, 'Étudiant introuvable');

  const [rows] = await pool.query(
    `SELECT c.id AS course_id, c.code, c.title, c.credits, c.cc_weight, c.exam_weight,
            t.full_name AS teacher_name, g.cc_score, g.exam_score
     FROM courses c
     LEFT JOIN teachers t ON c.teacher_id = t.id
     LEFT JOIN grades g ON g.course_id = c.id AND g.student_id = ?
     WHERE c.promotion = ?
     ORDER BY c.code`,
    [studentId, students[0].promotion]
  );

  const courses = rows.map((row) => {
    const average =
      row.cc_score === null
        ? null
        : courseAverage(row.cc_score, row.exam_score, row.cc_weight, row.exam_weight);
    return {
      ...row,
      course_average: average,
      status: average === null ? 'En attente' : average >= PASS_MARK ? 'Validé' : 'Échec',
    };
  });

  res.json({
    student: students[0],
    generated_at: new Date().toISOString(),
    courses,
    summary: summarize(courses),
  });
});

module.exports = router;
