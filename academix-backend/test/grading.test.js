const test = require('node:test');
const assert = require('node:assert/strict');
const { courseAverage, getMention, summarize } = require('../src/utils/grading');

test('la moyenne respecte les pondérations du cours', () => {
  assert.equal(courseAverage(16, 15, 0.4, 0.6), 15.4);
  assert.equal(courseAverage(10, 20, 0.5, 0.5), 15);
});

test('les mentions changent aux bons seuils', () => {
  assert.deepEqual([16, 14, 12, 10, 9.99].map(getMention), [
    'Grande Distinction',
    'Distinction',
    'Satisfaction',
    'Passable',
    'Ajourné',
  ]);
});

test('la moyenne générale est pondérée par les crédits', () => {
  const result = summarize([
    { credits: 6, course_average: 15.4 },
    { credits: 5, course_average: 14.9 },
  ]);
  assert.equal(result.general_average, 15.17);
  assert.equal(result.decision, 'Admis');
});

test('une note manquante rend le bulletin incomplet, sans compter 0', () => {
  const result = summarize([
    { credits: 6, course_average: 15 },
    { credits: 5, course_average: null },
  ]);
  assert.equal(result.general_average, 15);
  assert.equal(result.decision, 'Incomplet');
  assert.equal(result.mention, null);
});
