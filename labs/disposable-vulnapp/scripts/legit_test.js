'use strict';
// Legitimate functionality baseline for the disposable lab. Must keep passing
// after remediation (regression test).
const http = require('http');
const { createServer } = require('../app/server');

function request(port, method, path, headers, body) {
  return new Promise((resolve, reject) => {
    const h = Object.assign({}, headers || {});
    if (body) { h['Content-Length'] = Buffer.byteLength(body); }
    const req = http.request({ host: '127.0.0.1', port, method, path, headers: h }, (res) => {
      let body = '';
      res.on('data', (c) => { body += c; });
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body }));
    });
    req.on('error', reject);
    req.end(body || '');
  });
}

(async () => {
  const server = createServer();
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  const port = server.address().port;
  const checks = [];
  const ok = (name, cond) => checks.push({ name, ok: Boolean(cond) });
  try {
    const s = await request(port, 'GET', '/api/products?q=Coffee');
    let rows = [];
    try { rows = JSON.parse(s.body).rows; } catch (e) {}
    ok('search_legit', s.status === 200 && rows.length === 1 && rows[0].name === 'Coffee Mug');

    const r = await request(port, 'GET', '/render?name=Luna');
    ok('render_legit', r.status === 200 && r.body.includes('Hello Luna') && !r.body.includes('<script'));

    const p = await request(port, 'GET', '/api/profile?id=1', { 'x-user-id': '1' });
    ok('profile_legit', p.status === 200 && p.body.includes('"name":"luna"'));

    const h = await request(port, 'GET', '/api/health');
    ok('health_legit', h.status === 200 && h.body.includes('"status":"ok"'));

    const l = await request(port, 'POST', '/login', { 'Content-Type': 'application/x-www-form-urlencoded' }, 'username=luna&password=lab');
    ok('login_legit', l.status === 200 && String(l.headers['set-cookie'] || '').includes('session='));

    const d = await request(port, 'GET', '/download?file=public.txt');
    ok('download_public_legit', d.status === 200 && d.body.includes('Welcome'));
  } catch (e) {
    ok('exception', false);
  } finally {
    await new Promise((r) => server.close(r));
  }
  const pass = checks.every((c) => c.ok);
  console.log(JSON.stringify({ legit_ok: pass, checks }));
})();
