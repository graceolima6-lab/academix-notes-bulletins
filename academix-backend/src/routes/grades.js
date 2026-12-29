const express = require('express');
const pool = require('../db');
const { allow } = require('../middleware/auth');
const check = require('../utils/validation');
const { HttpError } = require('../utils/errors');
const { courseAverage } = require('../utils/grading');
const { findCourse, assertCanGrade } = require('./courses');

const router = express.Router();
router.use(allow('admin', 'teacher'));

// Crée la note, ou la remplace si l'étudiant en a déjà une dans ce cours.
router.post('/', async (req, res) => {
  const body = req.body || {};
  const studentId = check.id(body.student_id, 'Étudiant');
  const courseId = check.id(body.course_id, 'Cours');
  const cc = check.number(body.cc_score, 'Note CC', 0, 20);
  const exam = check.number(body.exam_score, 'Note examen', 0, 20);

  const course = await findCourse(courseId);
  assertCanGrade(req.user, course);

  const [students] = await pool.query('SELECT promotion FROM students WHERE id = ?', [studentId]);
  if (!students.length) throw new HttpError(404, 'Étudiant introuvable');
  if (students[0].promotion !== course.promotion) {
    throw new HttpError(400, "Cet étudiant n'appartient pas à la promotion du cours");
  }

  await pool.query(
    `INSERT INTO grades (student_id, course_id, cc_score, exam_score) VALUES (?, ?, ?, ?)
     ON DUPLICATE KEY UPDATE cc_score = VALUES(cc_score), exam_score = VALUES(exam_score)`,
    [studentId, courseId, cc, exam]
  );
  res.json({
    student_id: studentId,
    course_id: courseId,
    cc_score: cc,
    exam_score: exam,
    course_average: courseAverage(cc, exam, course.cc_weight, course.exam_weight),
  });
});

router.delete('/:id', async (req, res) => {
  const id = check.id(req.params.id);
  const [rows] = await pool.query('SELECT course_id FROM grades WHERE id = ?', [id]);
  if (!rows.length) throw new HttpError(404, 'Note introuvable');
  assertCanGrade(req.user, await findCourse(rows[0].course_id));
  await pool.query('DELETE FROM grades WHERE id = ?', [id]);
  res.json({ message: 'Note supprimée' });
});

module.exports = router;
