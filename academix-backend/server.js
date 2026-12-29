require('dotenv').config({ quiet: true });
const app = require('./src/app');

const PORT = Number(process.env.PORT) || 3000;

// 0.0.0.0 : le serveur répond aussi aux téléphones du même réseau Wi-Fi.
app.listen(PORT, '0.0.0.0', () => {
  console.log(`Serveur API lancé sur le port ${PORT}`);
});
