// Crée le fichier .env avec une clé JWT aléatoire. N'écrase jamais un .env existant.
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const target = path.join(__dirname, '..', '.env');
if (fs.existsSync(target)) {
  const content = fs.readFileSync(target, 'utf8');
  if (/^JWT_SECRET=.{32,}$/m.test(content)) {
    console.log('.env existe déjà : rien à faire.');
  } else {
    console.log('.env existe déjà, mais il lui manque une ligne JWT_SECRET. Ajoutez par exemple :');
    console.log(`JWT_SECRET=${crypto.randomBytes(32).toString('hex')}`);
  }
} else {
  const template = fs.readFileSync(path.join(__dirname, '..', '.env.example'), 'utf8');
  const secret = crypto.randomBytes(32).toString('hex');
  fs.writeFileSync(target, template.replace(/^JWT_SECRET=.*$/m, `JWT_SECRET=${secret}`));
  console.log('.env créé. Vérifiez les accès MySQL.');
}
