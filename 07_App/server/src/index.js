import express from 'express';
import path from 'node:path';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';
import { config } from './config.js';
import { api } from './rutas.js';

const app = express();
app.use(express.json());
app.use('/api', api);

// En la demostración el servidor también entrega la app de React ya compilada.
const dist = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../client/dist');
if (fs.existsSync(dist)) {
  app.use(express.static(dist));
  app.get('*', (req, res) => res.sendFile(path.join(dist, 'index.html')));
}

app.listen(config.puerto, () => {
  console.log(`Clínica Oncológica Nacional en http://localhost:${config.puerto}`);
  if (!fs.existsSync(dist)) console.log('Aviso: la app de React no está compilada (npm run build).');
});
