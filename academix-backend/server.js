require('dotenv').config();
const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');

const app = express();
app.use(cors());
app.use(express.json());

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'academix_db',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
});

// ==================== SANTÉ API ====================

app.get('/api/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'OK', database: process.env.DB_NAME || 'academix_db' });
  } catch (err) {
    console.error('Erreur GET /api/health :', err);
    res.status(500).json({ status: 'ERROR', error: err.message });
  }
});

// ==================== ÉTUDIANTS ====================

app.get('/api/students', async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT id, user_id, matricule, full_name, promotion, email FROM students ORDER BY id DESC'
    );
    res.json(rows);
  } catch (err) {
    console.error('Erreur GET /api/students :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération des étudiants' });
  }
});

app.get('/api/students/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const [rows] = await pool.query(
      'SELECT id, user_id, matricule, full_name, promotion, email FROM students WHERE id = ?',
      [id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ error: 'Étudiant introuvable' });
    }
    res.json(rows[0]);
  } catch (err) {
    console.error('Erreur GET /api/students/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération de l’étudiant' });
  }
});

app.post('/api/students', async (req, res) => {
  try {
    const { matricule, full_name, promotion, email, user_id } = req.body;
    if (!matricule || !full_name || !promotion) {
      return res.status(400).json({ error: 'Matricule, nom complet et promotion sont requis' });
    }

    const [result] = await pool.query(
      'INSERT INTO students (user_id, matricule, full_name, promotion, email) VALUES (?, ?, ?, ?, ?)',
      [user_id ?? null, matricule.trim(), full_name.trim(), promotion.trim(), email ? email.trim() : null]
    );

    res.status(201).json({
      id: result.insertId,
      user_id: user_id ?? null,
      matricule: matricule.trim(),
      full_name: full_name.trim(),
      promotion: promotion.trim(),
      email: email ? email.trim() : null,
      message: 'Étudiant ajouté',
    });
  } catch (err) {
    console.error('Erreur POST /api/students :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la création de l’étudiant' });
  }
});

app.put('/api/students/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { matricule, full_name, promotion, email, user_id } = req.body;
    if (!matricule || !full_name || !promotion) {
      return res.status(400).json({ error: 'Matricule, nom complet et promotion sont requis' });
    }

    const [result] = await pool.query(
      'UPDATE students SET user_id = ?, matricule = ?, full_name = ?, promotion = ?, email = ? WHERE id = ?',
      [user_id ?? null, matricule.trim(), full_name.trim(), promotion.trim(), email ? email.trim() : null, id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Étudiant introuvable' });
    }

    res.json({
      id: Number(id),
      user_id: user_id ?? null,
      matricule: matricule.trim(),
      full_name: full_name.trim(),
      promotion: promotion.trim(),
      email: email ? email.trim() : null,
      message: 'Étudiant mis à jour',
    });
  } catch (err) {
    console.error('Erreur PUT /api/students/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la mise à jour de l’étudiant' });
  }
});

app.delete('/api/students/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const [result] = await pool.query('DELETE FROM students WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Étudiant introuvable' });
    }
    res.json({ message: 'Étudiant supprimé' });
  } catch (err) {
    console.error('Erreur DELETE /api/students/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la suppression de l’étudiant' });
  }
});

// ==================== COURS ====================

app.get('/api/courses', async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT c.id, c.code, c.title, c.promotion, c.credits, c.cc_weight, c.exam_weight,
              c.teacher_id, t.full_name AS teacher_name
       FROM courses c
       LEFT JOIN teachers t ON c.teacher_id = t.id
       ORDER BY c.id DESC`
    );
    res.json(rows);
  } catch (err) {
    console.error('Erreur GET /api/courses :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération des cours' });
  }
});

app.get('/api/courses/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const [rows] = await pool.query(
      `SELECT c.id, c.code, c.title, c.promotion, c.credits, c.cc_weight, c.exam_weight,
              c.teacher_id, t.full_name AS teacher_name
       FROM courses c
       LEFT JOIN teachers t ON c.teacher_id = t.id
       WHERE c.id = ?`,
      [id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ error: 'Cours introuvable' });
    }
    res.json(rows[0]);
  } catch (err) {
    console.error('Erreur GET /api/courses/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération du cours' });
  }
});

app.post('/api/courses', async (req, res) => {
  try {
    const { code, title, promotion, credits, cc_weight, exam_weight, teacher_id } = req.body;
    if (!code || !title || !promotion) {
      return res.status(400).json({ error: 'Code, intitulé et promotion sont requis' });
    }

    const courseCredits = credits !== undefined ? Number(credits) : 4;
    const courseCcWeight = cc_weight !== undefined ? Number(cc_weight) : 0.4;
    const courseExamWeight = exam_weight !== undefined ? Number(exam_weight) : 0.6;

    const [result] = await pool.query(
      `INSERT INTO courses (code, title, promotion, credits, cc_weight, exam_weight, teacher_id)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        code.trim(),
        title.trim(),
        promotion.trim(),
        courseCredits,
        courseCcWeight,
        courseExamWeight,
        teacher_id ?? null,
      ]
    );

    res.status(201).json({
      id: result.insertId,
      code: code.trim(),
      title: title.trim(),
      promotion: promotion.trim(),
      credits: courseCredits,
      cc_weight: courseCcWeight,
      exam_weight: courseExamWeight,
      teacher_id: teacher_id ?? null,
      message: 'Cours ajouté',
    });
  } catch (err) {
    console.error('Erreur POST /api/courses :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la création du cours' });
  }
});

app.put('/api/courses/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { code, title, promotion, credits, cc_weight, exam_weight, teacher_id, teacher_name } = req.body;
    if (!code || !title || !promotion) {
      return res.status(400).json({ error: 'Code, intitulé et promotion sont requis' });
    }

    const coursePromotion = promotion.trim();
    const courseCredits = credits !== undefined ? Number(credits) : 4;
    const courseCcWeight = cc_weight !== undefined ? Number(cc_weight) : 0.4;
    const courseExamWeight = exam_weight !== undefined ? Number(exam_weight) : 0.6;

    const [result] = await pool.query(
      `UPDATE courses
       SET code = ?, title = ?, promotion = ?, credits = ?, cc_weight = ?, exam_weight = ?, teacher_id = ?
       WHERE id = ?`,
      [
        code.trim(),
        title.trim(),
        coursePromotion,
        courseCredits,
        courseCcWeight,
        courseExamWeight,
        teacher_id ?? null,
        id,
      ]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Cours introuvable' });
    }

    res.json({
      id: Number(id),
      code: code.trim(),
      title: title.trim(),
      promotion: coursePromotion,
      credits: courseCredits,
      cc_weight: courseCcWeight,
      exam_weight: courseExamWeight,
      teacher_id: teacher_id ?? null,
      teacher_name: teacher_name || null,
      message: 'Cours mis à jour',
    });
  } catch (err) {
    console.error('Erreur PUT /api/courses/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la mise à jour du cours' });
  }
});

app.delete('/api/courses/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const [result] = await pool.query('DELETE FROM courses WHERE id = ?', [id]);

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Cours introuvable' });
    }

    res.json({ message: 'Cours supprimé' });
  } catch (err) {
    console.error('Erreur DELETE /api/courses/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la suppression du cours' });
  }
});

// ==================== ENSEIGNANTS ====================

app.get('/api/teachers', async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT id, user_id, full_name, specialty, phone FROM teachers ORDER BY id DESC'
    );
    res.json(rows);
  } catch (err) {
    console.error('Erreur GET /api/teachers :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération des enseignants' });
  }
});

app.post('/api/teachers', async (req, res) => {
  try {
    const { full_name, specialty, phone, user_id } = req.body;
    if (!full_name || !specialty) {
      return res.status(400).json({ error: 'Le nom complet et la spécialité sont requis' });
    }

    const [result] = await pool.query(
      'INSERT INTO teachers (user_id, full_name, specialty, phone) VALUES (?, ?, ?, ?)',
      [user_id ?? null, full_name.trim(), specialty.trim(), phone ? phone.trim() : null]
    );

    res.status(201).json({
      id: result.insertId,
      user_id: user_id ?? null,
      full_name: full_name.trim(),
      specialty: specialty.trim(),
      phone: phone ? phone.trim() : null,
      message: 'Enseignant ajouté',
    });
  } catch (err) {
    console.error('Erreur POST /api/teachers :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la création de l’enseignant' });
  }
});

app.put('/api/teachers/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { full_name, specialty, phone, user_id } = req.body;
    if (!full_name || !specialty) {
      return res.status(400).json({ error: 'Le nom complet et la spécialité sont requis' });
    }

    const [result] = await pool.query(
      'UPDATE teachers SET user_id = ?, full_name = ?, specialty = ?, phone = ? WHERE id = ?',
      [user_id ?? null, full_name.trim(), specialty.trim(), phone ? phone.trim() : null, id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Enseignant introuvable' });
    }

    res.json({
      id: Number(id),
      user_id: user_id ?? null,
      full_name: full_name.trim(),
      specialty: specialty.trim(),
      phone: phone ? phone.trim() : null,
      message: 'Enseignant mis à jour',
    });
  } catch (err) {
    console.error('Erreur PUT /api/teachers/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la mise à jour de l’enseignant' });
  }
});

app.delete('/api/teachers/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const [result] = await pool.query('DELETE FROM teachers WHERE id = ?', [id]);
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Enseignant introuvable' });
    }
    res.json({ message: 'Enseignant supprimé' });
  } catch (err) {
    console.error('Erreur DELETE /api/teachers/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la suppression de l’enseignant' });
  }
});

// ==================== SAISIE DES NOTES PAR ENSEIGNANT ====================

app.get('/api/courses/:courseId/grades', async (req, res) => {
  try {
    const { courseId } = req.params;
    const [courses] = await pool.query(
      `SELECT c.id, c.code, c.title, c.promotion, c.credits, c.cc_weight, c.exam_weight, c.teacher_id,
              t.full_name AS teacher_name
       FROM courses c
       LEFT JOIN teachers t ON c.teacher_id = t.id
       WHERE c.id = ?`,
      [courseId]
    );

    if (courses.length === 0) {
      return res.status(404).json({ error: 'Cours introuvable' });
    }

    const course = courses[0];
    const [rows] = await pool.query(
      `SELECT s.id AS student_id, s.matricule, s.full_name, s.promotion,
              g.id AS grade_id, g.cc_score, g.exam_score,
              ROUND((COALESCE(g.cc_score, 0) * ?) + (COALESCE(g.exam_score, 0) * ?), 2) AS course_average
       FROM students s
       LEFT JOIN grades g ON g.student_id = s.id AND g.course_id = ?
       WHERE s.promotion = ?
       ORDER BY s.full_name ASC`,
      [course.cc_weight, course.exam_weight, courseId, course.promotion]
    );

    res.json({ course, students_grades: rows });
  } catch (err) {
    console.error('Erreur GET /api/courses/:courseId/grades :', err);
    res.status(500).json({ error: err.message || 'Erreur lors du chargement des notes du cours' });
  }
});

app.post('/api/grades', async (req, res) => {
  try {
    const { student_id, course_id, teacher_id, cc_score, exam_score } = req.body;
    const cc = Number(cc_score);
    const exam = Number(exam_score);

    if (!student_id || !course_id) {
      return res.status(400).json({ error: 'student_id et course_id sont requis' });
    }
    if (Number.isNaN(cc) || cc < 0 || cc > 20 || Number.isNaN(exam) || exam < 0 || exam > 20) {
      return res.status(400).json({ error: 'Les notes CC et Examen doivent être comprises entre 0 et 20' });
    }

    const [courses] = await pool.query(
      'SELECT id, teacher_id, cc_weight, exam_weight FROM courses WHERE id = ?',
      [course_id]
    );
    if (courses.length === 0) {
      return res.status(404).json({ error: 'Cours introuvable' });
    }

    const course = courses[0];
    if (teacher_id && course.teacher_id && Number(teacher_id) !== Number(course.teacher_id)) {
      return res.status(403).json({ error: 'Cet enseignant n’est pas affecté à ce cours' });
    }

    await pool.query(
      `INSERT INTO grades (student_id, course_id, cc_score, exam_score)
       VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
         cc_score = VALUES(cc_score),
         exam_score = VALUES(exam_score)`,
      [student_id, course_id, cc, exam]
    );

    const courseAverage = Number(((cc * Number(course.cc_weight)) + (exam * Number(course.exam_weight))).toFixed(2));

    res.json({
      student_id: Number(student_id),
      course_id: Number(course_id),
      cc_score: cc,
      exam_score: exam,
      course_average: courseAverage,
      message: 'Note enregistrée avec succès',
    });
  } catch (err) {
    console.error('Erreur POST /api/grades :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de l’enregistrement de la note' });
  }
});

// ==================== CALCUL DES MOYENNES & ÉDITION DES BULLETINS ====================

function getMention(average) {
  if (average >= 16) return 'Grande Distinction';
  if (average >= 14) return 'Distinction';
  if (average >= 12) return 'Satisfaction';
  if (average >= 10) return 'Passable';
  return 'Ajourné';
}

app.get('/api/bulletins/:studentId', async (req, res) => {
  try {
    const { studentId } = req.params;

    const [students] = await pool.query(
      'SELECT id, matricule, full_name, promotion, email FROM students WHERE id = ?',
      [studentId]
    );
    if (students.length === 0) {
      return res.status(404).json({ error: 'Étudiant introuvable' });
    }
    const student = students[0];

    const [rows] = await pool.query(
      `SELECT c.id AS course_id, c.code, c.title, c.credits, c.cc_weight, c.exam_weight,
              t.full_name AS teacher_name,
              g.cc_score, g.exam_score,
              ROUND((COALESCE(g.cc_score, 0) * c.cc_weight) + (COALESCE(g.exam_score, 0) * c.exam_weight), 2) AS course_average
       FROM courses c
       LEFT JOIN teachers t ON c.teacher_id = t.id
       LEFT JOIN grades g ON g.course_id = c.id AND g.student_id = ?
       WHERE c.promotion = ?
       ORDER BY c.code ASC`,
      [studentId, student.promotion]
    );

    let totalCredits = 0;
    let weightedSum = 0;

    const items = rows.map((row) => {
      const credits = Number(row.credits) || 0;
      const ccScore = row.cc_score !== null ? Number(row.cc_score) : null;
      const examScore = row.exam_score !== null ? Number(row.exam_score) : null;
      const courseAverage = Number(row.course_average) || 0;

      totalCredits += credits;
      weightedSum += courseAverage * credits;

      return {
        course_id: row.course_id,
        code: row.code,
        title: row.title,
        credits,
        cc_weight: Number(row.cc_weight),
        exam_weight: Number(row.exam_weight),
        teacher_name: row.teacher_name || 'Non assigné',
        cc_score: ccScore,
        exam_score: examScore,
        course_average: courseAverage,
        weighted_points: Number((courseAverage * credits).toFixed(2)),
        status: courseAverage >= 10 ? 'Validé' : 'Échec',
      };
    });

    const generalAverage = totalCredits > 0 ? Number((weightedSum / totalCredits).toFixed(2)) : 0;

    res.json({
      student,
      generated_at: new Date().toISOString(),
      courses: items,
      summary: {
        total_courses: items.length,
        total_credits: totalCredits,
        weighted_points_sum: Number(weightedSum.toFixed(2)),
        general_average: generalAverage,
        mention: getMention(generalAverage),
        decision: generalAverage >= 10 ? 'Admis' : 'Ajourné',
      },
    });
  } catch (err) {
    console.error('Erreur GET /api/bulletins/:studentId :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la génération du bulletin' });
  }
});
app.get('/api/grades', async (req, res) => {
  try {
    const [rows] = await pool.query(
      `SELECT g.id, g.student_id, g.course_id, g.cc_score, g.exam_score,
              s.matricule, s.full_name AS student_name, s.promotion AS student_promotion,
              c.code, c.title, c.promotion AS course_promotion, c.credits, c.cc_weight, c.exam_weight,
              ROUND((COALESCE(g.cc_score, 0) * c.cc_weight) + (COALESCE(g.exam_score, 0) * c.exam_weight), 2) AS average_score
       FROM grades g
       LEFT JOIN students s ON g.student_id = s.id
       LEFT JOIN courses c ON g.course_id = c.id
       ORDER BY g.id ASC`
    );
    res.json(rows);
  } catch (err) {
    console.error('Erreur GET /api/grades :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération des notes' });
  }
});

// ==================== UTILISATEURS ====================

app.get('/api/users', async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT id, name, email, role, created_at FROM users ORDER BY id ASC'
    );
    res.json(rows);
  } catch (err) {
    console.error('Erreur GET /api/users :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération des utilisateurs' });
  }
});

app.post('/api/users', async (req, res) => {
  try {
    const { name, email, password, role } = req.body;
    if (!name || !email || !password) {
      return res.status(400).json({ error: 'Nom, email et mot de passe sont requis.' });
    }
    if (!['admin', 'teacher', 'student'].includes(role)) {
      return res.status(400).json({ error: 'Rôle invalide.' });
    }
    const [result] = await pool.query(
      'INSERT INTO users (name, email, password_hash, role) VALUES (?, ?, ?, ?)',
      [name.trim(), email.trim().toLowerCase(), password, role]
    );
    res.status(201).json({
      id: result.insertId,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      role,
    });
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ error: 'Cet email est déjà utilisé.' });
    }
    console.error('Erreur POST /api/users :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la création de l’utilisateur' });
  }
});

app.put('/api/users/:id', async (req, res) => {
  try {
    const { name, email, password, role } = req.body;
    if (!name || !email || !['admin', 'teacher', 'student'].includes(role)) {
      return res.status(400).json({ error: 'Nom, email et rôle valide sont requis.' });
    }
    const normalizedEmail = email.trim().toLowerCase();
    const params = [name.trim(), normalizedEmail, role, req.params.id];
    let sql =
      'UPDATE users SET name = ?, email = ?, role = ?';
    if (password) {
      sql += ', password_hash = ?';
      params.splice(3, 0, password);
      params[params.length - 1] = req.params.id;
    }
    sql += ' WHERE id = ?';
    const [result] = await pool.query(sql, params);
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Utilisateur introuvable.' });
    }
    res.json({ id: Number(req.params.id), name: name.trim(), email: normalizedEmail, role });
  } catch (err) {
    if (err.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ error: 'Cet email est déjà utilisé.' });
    }
    console.error('Erreur PUT /api/users/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la mise à jour de l’utilisateur' });
  }
});

app.delete('/api/users/:id', async (req, res) => {
  try {
    const [result] = await pool.query('DELETE FROM users WHERE id = ?', [req.params.id]);
    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Utilisateur introuvable.' });
    }
    res.json({ message: 'Utilisateur supprimé.' });
  } catch (err) {
    console.error('Erreur DELETE /api/users/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la suppression de l’utilisateur' });
  }
});

// ==================== AUTHENTIFICATION ====================

app.post('/api/auth/login', async (req, res) => {
  try {
    let email = (req.body?.email || '').trim().toLowerCase();
    const password = req.body?.password || '';

    if (!email || !password) {
      return res.status(400).json({ error: 'Email et mot de passe requis.' });
    }

    if (!email.includes('@')) {
      const [studentMatches] = await pool.query(
        `SELECT u.email
         FROM students s
         JOIN users u ON u.id = s.user_id
            OR (s.email IS NOT NULL AND LOWER(u.email) = LOWER(s.email))
         WHERE LOWER(TRIM(s.matricule)) = ?
         LIMIT 1`,
        [email]
      );
      if (studentMatches.length) {
        email = String(studentMatches[0].email).trim().toLowerCase();
      }
    }

    const [rows] = await pool.query(
      `SELECT u.id, u.name, u.email, u.password_hash, u.role, u.created_at,
              (SELECT s.id FROM students s WHERE s.user_id = u.id LIMIT 1) AS student_id
       FROM users u
       WHERE LOWER(u.email) = ?
       LIMIT 1`,
      [email]
    );

    if (!rows.length) {
      return res.status(401).json({ error: 'Email ou mot de passe incorrect.' });
    }

    const account = rows[0];
    if (account.password_hash !== password) {
      return res.status(401).json({ error: 'Email ou mot de passe incorrect.' });
    }

    const user = {
      id: account.id,
      name: account.name,
      email: account.email,
      role: account.role,
      student_id: account.student_id,
      created_at: account.created_at,
    };

    return res.json({ user });
  } catch (err) {
    console.error('Erreur POST /api/auth/login :', err);
    return res.status(500).json({ error: err.message || 'Erreur lors de la connexion.' });
  }
});

app.get('/api/stats', async (req, res) => {
  try {
    const rawPromotion = (req.query.promotion || '').trim();
    const hasPromotionFilter =
      rawPromotion !== '' && rawPromotion.toLowerCase() !== 'toutes les promotions';

    const params = [];
    let whereClause = 'WHERE g.cc_score IS NOT NULL AND g.exam_score IS NOT NULL';

    if (hasPromotionFilter) {
      whereClause += ' AND LOWER(TRIM(s.promotion)) = LOWER(TRIM(?))';
      params.push(rawPromotion);
    }

    const [promotionsRows] = await pool.query(`
      SELECT DISTINCT TRIM(promotion) AS promotion
      FROM students
      WHERE promotion IS NOT NULL AND TRIM(promotion) <> ''
      ORDER BY promotion ASC
    `);

    const [summaryRows] = await pool.query(
      `
      SELECT
        AVG(
          (g.cc_score * COALESCE(c.cc_weight, 0.4)) +
          (g.exam_score * COALESCE(c.exam_weight, 0.6))
        ) AS moyenneClasse,
        AVG(
          CASE
            WHEN ((g.cc_score * COALESCE(c.cc_weight, 0.4)) + (g.exam_score * COALESCE(c.exam_weight, 0.6))) >= 10
            THEN 100
            ELSE 0
          END
        ) AS tauxReussite
      FROM grades g
      JOIN courses c ON c.id = g.course_id
      JOIN students s ON s.id = g.student_id
      ${whereClause}
      `,
      params
    );

    const [studentsAvgRows] = await pool.query(
      `
      SELECT
        s.id,
        s.matricule,
        s.full_name,
        s.promotion,
        AVG(
          (g.cc_score * COALESCE(c.cc_weight, 0.4)) +
          (g.exam_score * COALESCE(c.exam_weight, 0.6))
        ) AS moyenne
      FROM students s
      JOIN grades g ON g.student_id = s.id
      JOIN courses c ON c.id = g.course_id
      ${whereClause}
      GROUP BY s.id, s.matricule, s.full_name, s.promotion
      ORDER BY moyenne DESC, s.matricule ASC
      `,
      params
    );

    const summary = summaryRows[0] || {};
    const top5Rows = studentsAvgRows.slice(0, 5);

    res.json({
      promotion: hasPromotionFilter ? rawPromotion : 'Toutes les promotions',
      promotions: promotionsRows.map((r) => r.promotion),
      moyenneClasse: Number(Number(summary.moyenneClasse || 0).toFixed(2)),
      tauxReussite: Number(Number(summary.tauxReussite || 0).toFixed(1)),
      top5: top5Rows.map((row) => ({
        id: row.id,
        matricule: row.matricule,
        nom: row.full_name,
        prenom: '',
        promotion: row.promotion,
        moyenne: Number(Number(row.moyenne || 0).toFixed(2)),
      })),
      chartItems: studentsAvgRows.map((row) => ({
        id: row.id,
        matricule: row.matricule,
        nom: row.full_name,
        moyenne: Number(Number(row.moyenne || 0).toFixed(2)),
      })),
    });
  } catch (error) {
    console.error('Erreur /api/stats :', error);
    res.status(500).json({ message: 'Erreur lors du calcul des statistiques.' });
  }
});


const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Serveur API lancé sur http://localhost:${PORT}`);
});