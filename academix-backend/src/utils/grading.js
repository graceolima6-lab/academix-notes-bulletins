// Règles de calcul uniques : l'application et le PDF affichent ce que l'API calcule ici.
const PASS_MARK = 10;

const round2 = (value) => Math.round((value + Number.EPSILON) * 100) / 100;

function courseAverage(cc, exam, ccWeight, examWeight) {
  return round2(cc * ccWeight + exam * examWeight);
}

function getMention(average) {
  if (average >= 16) return 'Grande Distinction';
  if (average >= 14) return 'Distinction';
  if (average >= 12) return 'Satisfaction';
  if (average >= PASS_MARK) return 'Passable';
  return 'Ajourné';
}

/**
 * Résume une liste de cours. Un cours sans note (course_average = null) ne compte pas comme 0 :
 * la moyenne est alors provisoire et la décision reste « Incomplet ».
 */
function summarize(courses) {
  const graded = courses.filter((course) => course.course_average !== null);
  const gradedCredits = graded.reduce((sum, course) => sum + course.credits, 0);
  const points = graded.reduce((sum, course) => sum + course.course_average * course.credits, 0);
  const average = gradedCredits > 0 ? round2(points / gradedCredits) : null;
  const complete = courses.length > 0 && graded.length === courses.length;

  return {
    total_courses: courses.length,
    graded_courses: graded.length,
    total_credits: courses.reduce((sum, course) => sum + course.credits, 0),
    general_average: average,
    complete,
    mention: complete ? getMention(average) : null,
    decision: complete ? (average >= PASS_MARK ? 'Admis' : 'Ajourné') : 'Incomplet',
  };
}

module.exports = { PASS_MARK, round2, courseAverage, getMention, summarize };
