// Erreur « prévue » : son message peut être montré à l'utilisateur.
class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function notFoundHandler(req, res) {
  res.status(404).json({ error: 'Route introuvable' });
}

// Point unique de gestion des erreurs. Les détails techniques restent dans les journaux du serveur.
// eslint-disable-next-line no-unused-vars
function errorHandler(err, req, res, next) {
  if (err instanceof HttpError) {
    return res.status(err.status).json({ error: err.message });
  }
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'JSON invalide' });
  }
  if (err.type === 'entity.too.large') {
    return res.status(413).json({ error: 'Requête trop volumineuse' });
  }
  if (err.code === 'ER_DUP_ENTRY') {
    return res.status(409).json({ error: 'Cette valeur existe déjà (matricule, code ou email déjà utilisé)' });
  }
  if (err.code === 'ER_NO_REFERENCED_ROW_2') {
    return res.status(400).json({ error: 'Un élément lié est introuvable' });
  }
  console.error(`Erreur ${req.method} ${req.path} :`, err);
  return res.status(500).json({ error: 'Erreur interne du serveur' });
}

module.exports = { HttpError, notFoundHandler, errorHandler };
