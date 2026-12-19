// Serveur statique pour tester le portfolio en local (npm start). En production, Nginx sert public/ directement.
const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = Number(process.env.PORT) || 3007;
const ROOT = path.resolve(process.env.ROOT || path.join(__dirname, '..', 'public'));

// Page servie pour un dossier (directive index de Nginx)
const INDEX = 'portfolio.html';

const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.ico': 'image/x-icon',
  '.pdf': 'application/pdf',
  '.mp4': 'video/mp4',
  '.woff2': 'font/woff2',
  '.txt': 'text/plain; charset=utf-8',
  '.xml': 'application/xml; charset=utf-8'
};

function send(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'text/plain; charset=utf-8' });
  res.end(body);
}

function isFile(file) {
  try {
    return fs.statSync(file).isFile();
  } catch {
    return false;
  }
}

// Même ordre que Nginx (try_files $uri $uri.html $uri/) : /competence-c1 sert competence-c1.html
function resolveFile(pathname) {
  const file = path.join(ROOT, pathname);
  const candidates = pathname.endsWith('/') ? [path.join(file, INDEX)] : [file, `${file}.html`];
  return candidates.find(isFile);
}

http.createServer((req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    return send(res, 405, 'Method Not Allowed');
  }

  let pathname;
  try {
    pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname);
  } catch {
    return send(res, 400, 'Bad Request');
  }

  if (!path.join(ROOT, pathname).startsWith(ROOT + path.sep)) {
    return send(res, 403, 'Forbidden');
  }

  // Adresse inconnue : 404.html, comme error_page dans Nginx
  const found = resolveFile(pathname);
  const file = found || path.join(ROOT, '404.html');

  res.writeHead(found ? 200 : 404, {
    'Content-Type': TYPES[path.extname(file).toLowerCase()] || 'application/octet-stream',
    'Content-Length': fs.statSync(file).size
  });
  if (req.method === 'HEAD') {
    return res.end();
  }
  fs.createReadStream(file).pipe(res);
}).listen(PORT, '127.0.0.1', () => {
  console.log(`Portfolio servi depuis ${ROOT} sur http://127.0.0.1:${PORT}`);
});
