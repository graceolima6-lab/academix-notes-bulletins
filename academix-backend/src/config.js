// Réglages sensibles : ils viennent du fichier .env, jamais du code.
const jwtSecret = process.env.JWT_SECRET || '';

if (jwtSecret.length < 32) {
  throw new Error(
    'JWT_SECRET est absent ou trop court (32 caractères minimum). ' +
      'Lancez « npm run setup » pour créer le fichier .env.'
  );
}

module.exports = {
  jwtSecret,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '8h',
  // Sites web autorisés, séparés par des virgules. L'application mobile n'est pas concernée par CORS.
  corsOrigins: (process.env.CORS_ORIGINS || '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
};
