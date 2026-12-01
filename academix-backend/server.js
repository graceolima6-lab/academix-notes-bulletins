require('dotenv').config();
const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');

const app = express();

app.use(cors());
app.use(express.json());

const pool = mysql.createPool({
  host: process.env.DB_HOST || '127.0.0.1',
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'academix_db',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
});

// Vérification de la connexion API / MySQL
app.get('/api/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ok', message: 'API AcadémiX connectée à MySQL' });
  } catch (err) {
    console.error('Erreur /api/health :', err);
    res.status(500).json({ status: 'error', error: err.message || 'Erreur MySQL' });
  }
});

// ================= ÉTUDIANTS =================

// Récupérer tous les étudiants
app.get('/api/students', async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT id, matricule, full_name, promotion FROM students ORDER BY id ASC'
    );
    res.json(rows);
  } catch (err) {
    console.error('Erreur GET /api/students :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération des étudiants' });
  }
});

// Récupérer un étudiant par ID
app.get('/api/students/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const [rows] = await pool.query(
      'SELECT id, matricule, full_name, promotion FROM students WHERE id = ?',
      [id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ error: 'Étudiant introuvable' });
    }
    res.json(rows[0]);
  } catch (err) {
    console.error('Erreur GET /api/students/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération de l\'étudiant' });
  }
});

// Créer un étudiant
app.post('/api/students', async (req, res) => {
  try {
    const { matricule, full_name, name, promotion } = req.body;
    const studentName = full_name || name;
    const studentPromotion =
      promotion && String(promotion).trim() !== '' ? String(promotion).trim() : 'L3 Informatique';

    const [result] = await pool.query(
      'INSERT INTO students (matricule, full_name, promotion) VALUES (?, ?, ?)',
      [matricule, studentName, studentPromotion]
    );

    res.status(201).json({
      id: result.insertId,
      matricule,
      full_name: studentName,
      promotion: studentPromotion,
    });
  } catch (err) {
    console.error('Erreur POST /api/students :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la création de l\'étudiant' });
  }
});

// Modifier un étudiant
app.put('/api/students/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { matricule, full_name, name, promotion } = req.body;
    const studentName = full_name || name;
    const studentPromotion =
      promotion && String(promotion).trim() !== '' ? String(promotion).trim() : 'L3 Informatique';

    const [result] = await pool.query(
      'UPDATE students SET matricule = ?, full_name = ?, promotion = ? WHERE id = ?',
      [matricule, studentName, studentPromotion, id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Étudiant introuvable' });
    }

    res.json({
      id: Number(id),
      matricule,
      full_name: studentName,
      promotion: studentPromotion,
      message: 'Étudiant mis à jour',
    });
  } catch (err) {
    console.error('Erreur PUT /api/students/:id :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la mise à jour de l\'étudiant' });
  }
});

// Supprimer un étudiant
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
    res.status(500).json({ error: err.message || 'Erreur lors de la suppression de l\'étudiant' });
  }
});

// ================= COURS =================

// Récupérer tous les cours
app.get('/api/courses', async (req, res) => {
  try {
    const [rows] = await pool.query(
      'SELECT id, code, title, promotion, credits, cc_weight, exam_weight, teacher_id, teacher_name FROM courses ORDER BY id ASC'
    );
    res.json(rows);
  } catch (err) {
    console.error('Erreur GET /api/courses :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la récupération des cours' });
  }
});

// Récupérer un cours par ID
app.get('/api/courses/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const [rows] = await pool.query(
      'SELECT id, code, title, promotion, credits, cc_weight, exam_weight, teacher_id, teacher_name FROM courses WHERE id = ?',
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

// Créer un cours
app.post('/api/courses', async (req, res) => {
  try {
    const { code, title, promotion, credits, cc_weight, exam_weight, teacher_id, teacher_name } = req.body;
    const coursePromotion =
      promotion && String(promotion).trim() !== '' ? String(promotion).trim() : 'L3 Informatique';
    const courseCredits = Number(credits) || 3;
    const courseCcWeight = cc_weight ?? 0.40;
    const courseExamWeight = exam_weight ?? 0.60;

    const [result] = await pool.query(
      'INSERT INTO courses (code, title, promotion, credits, cc_weight, exam_weight, teacher_id, teacher_name) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      [
        code,
        title,
        coursePromotion,
        courseCredits,
        courseCcWeight,
        courseExamWeight,
        teacher_id ?? null,
        teacher_name || null,
      ]
    );

    res.status(201).json({
      id: result.insertId,
      code,
      title,
      promotion: coursePromotion,
      credits: courseCredits,
      cc_weight: courseCcWeight,
      exam_weight: courseExamWeight,
      teacher_id: teacher_id ?? null,
      teacher_name: teacher_name || null,
    });
  } catch (err) {
    console.error('Erreur POST /api/courses :', err);
    res.status(500).json({ error: err.message || 'Erreur lors de la création du cours' });
  }
});

// Modifier un cours
app.put('/api/courses/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const { code, title, promotion, credits, cc_weight, exam_weight, teacher_id, teacher_name } = req.body;
    const coursePromotion =
      promotion && String(promotion).trim() !== '' ? String(promotion).trim() : 'L3 Informatique';
    const courseCredits = Number(credits) || 3;
    const courseCcWeight = cc_weight ?? 0.40;
    const courseExamWeight = exam_weight ?? 0.60;

    const [result] = await pool.query(
      'UPDATE courses SET code = ?, title = ?, promotion = ?, credits = ?, cc_weight = ?, exam_weight = ?, teacher_id = ?, teacher_name = ? WHERE id = ?',
      [
        code,
        title,
        coursePromotion,
        courseCredits,
        courseCcWeight,
        courseExamWeight,
        teacher_id ?? null,
        teacher_name || null,
        id,
      ]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ error: 'Cours introuvable' });
    }

    res.json({
      id: Number(id),
      code,
      title,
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

// Supprimer un cours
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

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Serveur API lancé sur http://localhost:${PORT}`);
});