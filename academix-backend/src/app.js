// Assemble l'application Express : sécurité, routes, puis gestion des erreurs.
const express = require('express');
const cors = require('cors');
const pool = require('./db');
const { corsOrigins } = require('./config');
const { authenticate } = require('./middleware/auth');
const { notFoundHandler, errorHandler } = require('./utils/errors');

const app = express();
app.disable('x-powered-by');
app.use(cors({ origin: corsOrigins }));
app.use(express.json({ limit: '100kb' }));

// Routes publiques
app.get('/api/health', async (req, res) => {
  await pool.query('SELECT 1');
  res.json({ status: 'OK' });
});
app.use('/api/auth', require('./routes/auth'));

// Tout ce qui suit exige un jeton valide.
app.use('/api', authenticate);
app.use('/api/users', require('./routes/users'));
app.use('/api/students', require('./routes/students'));
app.use('/api/teachers', require('./routes/teachers'));
app.use('/api/courses', require('./routes/courses').router);
app.use('/api/grades', require('./routes/grades'));
app.use('/api/bulletins', require('./routes/bulletins'));
app.use('/api/stats', require('./routes/stats'));

app.use(notFoundHandler);
app.use(errorHandler);

module.exports = app;
