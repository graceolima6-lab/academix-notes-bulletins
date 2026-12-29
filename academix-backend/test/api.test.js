// Tests de l'API avec chaque rôle. MySQL doit être démarré.
// Ils recréent leur propre base « academix_test » et ne touchent jamais à la base réelle.
require('dotenv').config({ quiet: true });
const TEST_DB = 'academix_test';
process.env.DB_NAME = TEST_DB;
process.env.JWT_SECRET = 'cle-reservee-aux-tests-automatiques-0123456789';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const bcrypt = require('bcryptjs');
const mysql = require('mysql2/promise');

let server;
let base;
const tokens = {};
const emails = {
  admin: 'admin@academix.edu',
  teacher: 'marc@academix.edu',
  student: 'claire@academix.edu',
};
const TEST_PASSWORD = 'mot-de-passe-de-test';

async function call(role, method, url, body) {
  const res = await fetch(base + url, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(role && { Authorization: `Bearer ${tokens[role]}` }),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  return { status: res.status, body: await res.json() };
}

test.before(async () => {
  const db = await mysql.createConnection({
    host: process.env.DB_HOST || 'localhost',
    port: Number(process.env.DB_PORT) || 3306,
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    multipleStatements: true,
  });
  const sql = fs
    .readFileSync(path.join(__dirname, '..', 'database.sql'), 'utf8')
    .replaceAll('academix_db', TEST_DB);
  await db.query(`DROP DATABASE IF EXISTS ${TEST_DB}`);
  await db.query(sql);
  await db.query(`UPDATE ${TEST_DB}.users SET password_hash = ?`, [await bcrypt.hash(TEST_PASSWORD, 4)]);
  // Un second enseignant, son cours, et un étudiant d'une autre promotion.
  await db.query(`USE ${TEST_DB};
    INSERT INTO teachers (full_name, specialty) VALUES ('Autre Prof', 'Gestion');
    INSERT INTO courses (code, title, promotion, teacher_id) VALUES ('GES-1', 'Gestion', 'L3 Gestion', 2);
    INSERT INTO students (matricule, full_name, promotion) VALUES ('ETU-G', 'Etudiant Gestion', 'L3 Gestion');`);
  await db.end();

  server = require('../src/app').listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  base = `http://127.0.0.1:${server.address().port}/api`;
  for (const [role, email] of Object.entries(emails)) {
    const res = await call(null, 'POST', '/auth/login', { email, password: TEST_PASSWORD });
    assert.equal(res.status, 200);
    assert.equal(res.body.user.role, role);
    assert.equal(res.body.user.password_hash, undefined);
    tokens[role] = res.body.token;
  }
});

test.after(async () => {
  server?.close();
  await require('../src/db').end();
});

test('sans jeton valide, tout est refusé', async () => {
  for (const url of ['/users', '/students', '/courses', '/teachers', '/stats', '/bulletins/1', '/courses/1/grades']) {
    assert.equal((await call(null, 'GET', url)).status, 401, url);
  }
  tokens.faux = `${tokens.admin}x`;
  assert.equal((await call('faux', 'GET', '/students')).status, 401);
  const bad = await call(null, 'POST', '/auth/login', { email: emails.admin, password: 'faux' });
  assert.equal(bad.status, 401);
  assert.equal((await call(null, 'POST', '/auth/login')).status, 400);
});

test('chaque rôle est limité à ses droits', async () => {
  const student = { matricule: 'X', full_name: 'X', promotion: 'X' };
  const forbidden = [
    ['teacher', 'POST', '/students', student],
    ['teacher', 'DELETE', '/students/1'],
    ['teacher', 'GET', '/teachers'],
    ['teacher', 'GET', '/users'],
    ['student', 'GET', '/users'],
    ['student', 'PUT', '/users/3', { name: 'X', email: 'x@x.cd', role: 'admin' }],
    ['teacher', 'POST', '/users', { name: 'X', email: 'x@x.cd', role: 'admin', password: TEST_PASSWORD }],
    ['teacher', 'DELETE', '/users/3'],
    ['teacher', 'DELETE', '/courses/1'],
    ['teacher', 'GET', '/bulletins/1'],
    ['teacher', 'GET', '/courses/3/grades'],
    ['teacher', 'POST', '/grades', { student_id: 3, course_id: 3, cc_score: 10, exam_score: 10 }],
    ['student', 'GET', '/students'],
    ['student', 'GET', '/teachers'],
    ['student', 'GET', '/stats'],
    ['student', 'GET', '/bulletins/2'],
    ['student', 'POST', '/grades', { student_id: 1, course_id: 1, cc_score: 20, exam_score: 20 }],
    ['student', 'DELETE', '/grades/1'],
  ];
  for (const [role, method, url, body] of forbidden) {
    assert.equal((await call(role, method, url, body)).status, 403, `${role} ${method} ${url}`);
  }
});

test('chaque rôle ne voit que ses données', async () => {
  assert.equal((await call('admin', 'GET', '/courses')).body.length, 3);
  assert.equal((await call('teacher', 'GET', '/courses')).body.length, 2);
  assert.equal((await call('student', 'GET', '/courses')).body.length, 2);
  assert.equal((await call('admin', 'GET', '/students')).body.length, 3);
  assert.equal((await call('teacher', 'GET', '/students')).body.length, 2);
  const own = await call('student', 'GET', '/bulletins/1');
  assert.equal(own.body.summary.general_average, 15.17);
  assert.equal(own.body.summary.mention, 'Distinction');
});

test('étudiants : cycle complet, recherche et lien du compte conservé', async () => {
  const data = { matricule: 'T-1', full_name: 'Test Un', promotion: 'L1', email: 't@ex.cd' };
  const created = await call('admin', 'POST', '/students', data);
  assert.equal(created.status, 201);
  assert.equal((await call('admin', 'POST', '/students', data)).status, 409);
  assert.equal((await call('admin', 'GET', '/students?search=Test%20Un')).body.length, 1);
  assert.equal((await call('admin', 'GET', '/students?promotion=L1')).body.length, 1);
  assert.equal((await call('admin', 'DELETE', `/students/${created.body.id}`)).status, 200);
  assert.equal((await call('admin', 'GET', `/students/${created.body.id}`)).status, 404);

  const claire = { matricule: 'ETU-2026-001', full_name: 'Claire Mukendi', promotion: 'L3 Informatique' };
  assert.equal((await call('admin', 'PUT', '/students/1', claire)).body.user_id, 3);
});

test('connexion par matricule, seulement pour un étudiant qui a un compte', async () => {
  const login = (email) => call(null, 'POST', '/auth/login', { email, password: TEST_PASSWORD });
  assert.equal((await login(' etu-2026-001 ')).body.user.email, emails.student);
  assert.equal((await login('ETU-2026-002')).status, 401);
});

test('utilisateurs : cycle complet, mot de passe haché et fiche liée', async () => {
  const data = { name: 'David', email: 'David@Ex.cd', role: 'student', password: 'premier-mdp', student_id: 2 };
  const login = (email, password) => call(null, 'POST', '/auth/login', { email, password });

  const created = await call('admin', 'POST', '/users', data);
  assert.equal(created.status, 201);
  assert.equal(created.body.email, 'david@ex.cd');
  assert.equal(created.body.student_id, 2);
  assert.equal((await login('ETU-2026-002', 'premier-mdp')).body.user.student_id, 2);

  const rows = (await call('admin', 'GET', '/users')).body;
  const [hashes] = await require('../src/db').query('SELECT password_hash FROM users WHERE id = ?', [
    created.body.id,
  ]);
  assert.match(hashes[0].password_hash, /^\$2[aby]\$/);
  assert.ok(rows.length === 4 && rows.every((row) => row.password_hash === undefined));

  // Email déjà pris, puis fiche déjà liée : rien ne doit rester en base.
  assert.equal((await call('admin', 'POST', '/users', data)).status, 409);
  assert.equal((await call('admin', 'POST', '/users', { ...data, email: 'autre@ex.cd' })).status, 409);
  assert.equal((await call('admin', 'GET', '/users')).body.length, 4);

  const url = `/users/${created.body.id}`;
  const { password, ...withoutPassword } = data;
  assert.equal((await call('admin', 'PUT', url, { ...withoutPassword, name: 'David K' })).body.name, 'David K');
  assert.equal((await login(data.email, password)).status, 200);
  await call('admin', 'PUT', url, { ...data, password: 'second-mdp' });
  assert.equal((await login(data.email, password)).status, 401);
  assert.equal((await login(data.email, 'second-mdp')).status, 200);

  assert.equal((await call('admin', 'DELETE', url)).status, 200);
  assert.equal((await call('admin', 'GET', '/students/2')).body.user_id, null);
});

test('utilisateurs : saisies refusées et administrateur protégé', async () => {
  const valid = { name: 'A', email: 'a@ex.cd', role: 'teacher', password: TEST_PASSWORD };
  for (const change of [{ role: 'root' }, { role: 'constructor' }, { password: 'court' }, { password: null }, { email: 'non' }, { name: '' }]) {
    assert.equal((await call('admin', 'POST', '/users', { ...valid, ...change })).status, 400, JSON.stringify(change));
  }
  assert.equal((await call('admin', 'DELETE', '/users/1')).status, 400);
  assert.equal((await call('admin', 'PUT', '/users/1', { ...valid, email: emails.admin })).status, 400);
  assert.equal((await call('admin', 'DELETE', '/users/999')).status, 404);
});

test('enseignants et cours : cycle complet', async () => {
  const teacher = await call('admin', 'POST', '/teachers', { full_name: 'Prof', specialty: 'Maths' });
  assert.equal(teacher.status, 201);
  const course = { code: 'C-1', title: 'Cours', promotion: 'L1', credits: 3, teacher_id: teacher.body.id };
  const created = await call('admin', 'POST', '/courses', course);
  assert.equal(created.body.teacher_name, 'Prof');
  const updated = await call('admin', 'PUT', `/courses/${created.body.id}`, { ...course, title: 'Nouveau' });
  assert.equal(updated.body.title, 'Nouveau');
  assert.equal((await call('admin', 'DELETE', `/teachers/${teacher.body.id}`)).status, 200);
  assert.equal((await call('admin', 'GET', `/courses/${created.body.id}`)).body.teacher_id, null);
  assert.equal((await call('admin', 'DELETE', `/courses/${created.body.id}`)).status, 200);
});

test('les saisies incorrectes sont refusées sans détail technique', async () => {
  const course = { code: 'C-2', title: 'C', promotion: 'L1' };
  const invalid = [
    ['/students', { matricule: 123, full_name: 'A', promotion: 'B' }],
    ['/students', { matricule: 'A', full_name: 'A', promotion: 'B', email: 'pas-un-email' }],
    ['/courses', { ...course, credits: -5 }],
    ['/courses', { ...course, cc_weight: 0.9, exam_weight: 0.9 }],
    ['/courses', { ...course, teacher_id: 999 }],
    ['/grades', { student_id: 1, course_id: 1, cc_score: null, exam_score: 12 }],
    ['/grades', { student_id: 1, course_id: 1, cc_score: 21, exam_score: 12 }],
    ['/grades', { student_id: 3, course_id: 1, cc_score: 10, exam_score: 12 }],
  ];
  for (const [url, body] of invalid) {
    const res = await call('admin', 'POST', url, body);
    assert.equal(res.status, 400, JSON.stringify(body));
    assert.doesNotMatch(res.body.error, /academix|constraint|column|function/i);
  }
});

test('notes : saisie, bulletin incomplet après suppression, statistiques', async () => {
  const saved = await call('teacher', 'POST', '/grades', {
    student_id: 2, course_id: 1, cc_score: 8, exam_score: 9.5,
  });
  assert.equal(saved.body.course_average, 8.9);

  const sheet = await call('teacher', 'GET', '/courses/1/grades');
  const david = sheet.body.students_grades.find((row) => row.student_id === 2);
  assert.equal(david.cc_score, 8);

  const stats = (await call('teacher', 'GET', '/stats')).body;
  assert.equal(stats.totalEtudiants, 2);
  assert.equal(stats.tauxReussite, 50);
  assert.equal(stats.top5[0].moyenne, 15.17);
  assert.equal((await call('admin', 'GET', '/stats?promotion=L3%20Gestion')).body.etudiantsNotes, 0);

  assert.equal((await call('teacher', 'DELETE', `/grades/${david.grade_id}`)).status, 200);
  const bulletin = (await call('admin', 'GET', '/bulletins/2')).body;
  assert.equal(bulletin.summary.decision, 'Incomplet');
  assert.equal(bulletin.courses[0].course_average, null);
});

test('la connexion est bloquée après trop d\'échecs', async () => {
  let status;
  for (let i = 0; i < 12; i += 1) {
    status = (await call(null, 'POST', '/auth/login', { email: 'x@x.cd', password: 'x' })).status;
  }
  assert.equal(status, 429);
});
