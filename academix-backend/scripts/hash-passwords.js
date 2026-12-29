// À lancer une fois sur une base créée AVANT la sécurisation :
// remplace les mots de passe en clair par leur empreinte bcrypt. Relançable sans risque.
require('dotenv').config({ quiet: true });
const bcrypt = require('bcryptjs');
const pool = require('../src/db');

async function main() {
  const [users] = await pool.query('SELECT id, password_hash FROM users');
  let count = 0;
  for (const user of users) {
    if (/^\$2[aby]\$/.test(user.password_hash)) continue;
    const hash = await bcrypt.hash(user.password_hash, 10);
    await pool.query('UPDATE users SET password_hash = ? WHERE id = ?', [hash, user.id]);
    count += 1;
  }
  console.log(`${count} mot(s) de passe haché(s) sur ${users.length} compte(s).`);
}

main()
  .catch((err) => {
    console.error('Échec :', err.message);
    process.exitCode = 1;
  })
  .finally(() => pool.end());
