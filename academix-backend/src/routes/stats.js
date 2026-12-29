const express = require('express');
const pool = require('../db');
const { allow } = require('../middleware/auth');
const { PASS_MARK, round2, courseAverage } = require('../utils/grading');

const router = express.Router();

// Statistiques : tout l'établissement pour l'admin, ses propres cours pour l'enseignant.
// Filtre facultatif : ?promotion=L3 Informatique
router.get('/', allow('admin', 'teacher'), async (req, res) => {
  const isTeacher = req.user.role === 'teacher';
  const promotion = typeof req.query.promotion === 'string' ? req.query.promotion.trim() : '';

  const [courses] = await pool.query(
    `SELECT id, promotion FROM courses ${isTeacher ? 'WHERE teacher_id = ?' : ''}`,
    isTeacher ? [req.user.teacher_id] : []
  );
  const [allStudents] = await pool.query(
    'SELECT id, matricule, full_name, promotion FROM students ORDER BY matricule'
  );
  const taught = new Set(courses.map((course) => course.promotion));
  const visible = isTeacher ? allStudents.filter((s) => taught.has(s.promotion)) : allStudents;
  const students = promotion ? visible.filter((s) => s.promotion === promotion) : visible;

  const [grades] = await pool.query(
    `SELECT g.student_id, g.cc_score, g.exam_score, c.credits, c.cc_weight, c.exam_weight
     FROM grades g
     JOIN courses c ON c.id = g.course_id
     JOIN students s ON s.id = g.student_id AND s.promotion = c.promotion
     ${isTeacher ? 'WHERE c.teacher_id = ?' : ''}`,
    isTeacher ? [req.user.teacher_id] : []
  );

  // Même formule que le bulletin : moyenne pondérée par les crédits.
  const totals = new Map();
  for (const g of grades) {
    const total = totals.get(g.student_id) || { points: 0, credits: 0 };
    total.points += courseAverage(g.cc_score, g.exam_score, g.cc_weight, g.exam_weight) * g.credits;
    total.credits += g.credits;
    totals.set(g.student_id, total);
  }
  const ranking = students
    .filter((s) => totals.has(s.id))
    .map((s) => {
      const { points, credits } = totals.get(s.id);
      return {
        id: s.id,
        matricule: s.matricule,
        nom: s.full_name,
        promotion: s.promotion,
        moyenne: round2(points / credits),
      };
    })
    .sort((a, b) => b.moyenne - a.moyenne);

  const passed = ranking.filter((s) => s.moyenne >= PASS_MARK).length;
  const sum = ranking.reduce((total, s) => total + s.moyenne, 0);

  res.json({
    promotions: [...new Set(visible.map((s) => s.promotion))].sort(),
    totalEtudiants: students.length,
    totalCours: courses.filter((c) => !promotion || c.promotion === promotion).length,
    etudiantsNotes: ranking.length,
    moyenneClasse: ranking.length ? round2(sum / ranking.length) : 0,
    tauxReussite: ranking.length ? Math.round((passed / ranking.length) * 1000) / 10 : 0,
    top5: ranking.slice(0, 5),
    chartItems: ranking,
  });
});

module.exports = router;
