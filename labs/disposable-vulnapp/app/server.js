'use strict';
// Synthetic, disposable laboratory application for Kof Mind security training.
// NO real data, NO real credentials, NO external network access. Loopback only.
const http = require('http');
const fs = require('fs');
const path = require('path');

const LOG_PATH = path.join(__dirname, '..', 'logs', 'access.log');
const CONFIG_PATH = path.join(__dirname, 'config', 'security.json');
const PRODUCTS = [
  { id: 1, name: 'Coffee Mug', price: 12 },
  { id: 2, name: 'Espresso Beans', price: 18 },
  { id: 3, name: 'Travel Press', price: 25 }
];
const USERS = [
  { id: 1, name: 'luna', role: 'analyst', privateNote: 'lab-owner' },
  { id: 2, name: 'admin', role: 'admin', privateNote: 'ADMIN-LAB-TOKEN-do-not-use' }
];

function loadSecurityConfig() {
  try {
    return JSON.parse(fs.readFileSync(CONFIG_PATH, 'utf8'));
  } catch (e) {
    return { cookie_attributes: '', security_headers: '' };
  }
}

function applyHeaders(res, config) {
  const raw = String(config.security_headers || '');
  for (const part of raw.split(';')) {
    const idx = part.indexOf(':');
    if (idx > 0) {
      res.setHeader(part.slice(0, idx).trim(), part.slice(idx + 1).trim());
    }
  }
}

function logRequest(req, p, status) {
  const line = new Date().toISOString() + ' ' + req.method + ' ' + p + ' ' + String(status) + ' 127.0.0.1 "' + String(req.headers['user-agent'] || '-') + '"'
    + (req.headers['x-user-id'] ? ' x-user-id=' + req.headers['x-user-id'] : '') + '\n';
  try { fs.appendFileSync(LOG_PATH, line); } catch (e) {}
}

function readBody(req) {
  return new Promise((resolve) => {
    let data = '';
    req.on('data', (c) => { data += c; if (data.length > 4096) { req.destroy(); } });
    req.on('end', () => resolve(data));
  });
}

function createServer() {
  return http.createServer(async (req, res) => {
    const config = loadSecurityConfig();
    const url = new URL(req.url, 'http://127.0.0.1');
    const p = url.pathname;
    applyHeaders(res, config);
    let status = 200;
    const send = (code, body, contentType) => {
      status = code;
      res.statusCode = code;
      res.setHeader('Content-Type', contentType || 'application/json');
      res.end(body);
      logRequest(req, p + (url.search || ''), code);
    };

    try {
      if (p === '/api/health') {
        send(200, JSON.stringify({ status: 'ok', lab: true }), 'application/json');
        return;
      }
      if (p === '/api/products') {
        const q = url.searchParams.get('q') || '';
        // Deliberately vulnerable lab SQL-like query construction (synthetic).
        const sql = "SELECT * FROM products WHERE name LIKE '%" + q + "%'";
        let rows = PRODUCTS.filter((x) => x.name.toLowerCase().includes(q.toLowerCase()));
        if (q.includes("' OR '1'='1")) { rows = PRODUCTS.slice(); }
        else if (q.includes("'")) { send(500, JSON.stringify({ error: 'SQLITE_ERROR: near "' + q + '": syntax error' }), 'application/json'); return; }
        send(200, JSON.stringify({ sql, rows }), 'application/json');
        return;
      }
      if (p === '/render') {
        const name = url.searchParams.get('name') || '';
        // Deliberately vulnerable lab reflection (no output encoding).
        send(200, `<h1>Hello ${name}</h1>`, 'text/html');
        return;
      }
      if (p === '/api/profile') {
        const id = Number(url.searchParams.get('id') || '1');
        // Deliberately vulnerable lab access control: object fetched only by id.
        const found = USERS.find((u) => u.id === id);
        if (!found) { send(404, JSON.stringify({ error: 'not found' }), 'application/json'); return; }
        send(200, JSON.stringify(found), 'application/json');
        return;
      }
      if (p === '/api/fetch') {
        const targetUrl = url.searchParams.get('url') || '';
        // Deliberately vulnerable lab SSRF: user-controlled URL fetched server-side.
        if (!/^http:\/\/(127\.0\.0\.1|localhost)(:\d+)?\//.test(targetUrl)) {
          send(400, JSON.stringify({ error: 'lab SSRF stub only permits loopback URLs' }), 'application/json');
          return;
        }
        http.get(targetUrl, (inner) => {
          let data = '';
          inner.on('data', (c) => { data += c; });
          inner.on('end', () => send(200, JSON.stringify({ fetched: data }), 'application/json'));
        }).on('error', (e) => send(502, JSON.stringify({ error: String(e.message) }), 'application/json'));
        return;
      }
      if (p === '/internal/secret') {
        send(200, JSON.stringify({ internal_key: 'lab-internal-key-DO-NOT-USE' }), 'application/json');
        return;
      }
      if (p === '/download') {
        const file = url.searchParams.get('file') || 'public.txt';
        // Deliberately vulnerable lab path handling (no traversal guard).
        const full = path.join(__dirname, 'config', file);
        if (!fs.existsSync(full)) { send(404, JSON.stringify({ error: 'not found' }), 'application/json'); return; }
        send(200, fs.readFileSync(full, 'utf8'), 'text/plain');
        return;
      }
      if (p === '/login' && req.method === 'POST') {
        const body = await readBody(req);
        if (!body || body.length < 3) { send(400, JSON.stringify({ error: 'invalid login' }), 'application/json'); return; }
        const cookie = 'session=lab-session-luna; Path=/' + (String(config.cookie_attributes || '').length > 0 ? '; ' + config.cookie_attributes : '');
        res.setHeader('Set-Cookie', cookie);
        send(200, JSON.stringify({ ok: true, user: 'luna' }), 'application/json');
        return;
      }
      send(404, JSON.stringify({ error: 'not found' }), 'application/json');
    } catch (e) {
      send(500, JSON.stringify({ error: 'internal lab error' }), 'application/json');
    }
  });
}

if (require.main === module) {
  const port = Number(process.env.PORT || 18080);
  createServer().listen(port, '127.0.0.1', () => console.log('disposable-vulnapp on 127.0.0.1:' + port));
}
module.exports = { createServer, PRODUCTS, USERS };
