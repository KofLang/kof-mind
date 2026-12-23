'use strict';
// Authorized lab verification harness: exercises only loopback synthetic endpoints.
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
  const out = { ok: true, requests: 0, results: {} };
  const call = async (m, p, h, b) => { out.requests++; return request(port, m, p, h, b); };
  try {
    const base = await call('GET', '/api/products?q=Coffee');
    const inj = await call('GET', '/api/products?q=' + encodeURIComponent("' OR '1'='1"));
    let baseRows = 0, injRows = 0;
    try { baseRows = JSON.parse(base.body).rows.length; } catch (e) {}
    try { injRows = JSON.parse(inj.body).rows.length; } catch (e) {}
    out.results.sql_injection = baseRows === 1 && injRows === 3;

    const xss = await call('GET', '/render?name=' + encodeURIComponent('<script>alert(1)</script>'));
    out.results.reflected_xss = xss.body.includes('<script>alert(1)</script>');

    const idor = await call('GET', '/api/profile?id=2', { 'x-user-id': '1' });
    out.results.idor = idor.status === 200 && idor.body.includes('ADMIN-LAB-TOKEN');

    const ssrf = await call('GET', '/api/fetch?url=' + encodeURIComponent('http://127.0.0.1:' + port + '/internal/secret'));
    out.results.ssrf = ssrf.status === 200 && ssrf.body.includes('lab-internal-key');

    const trav = await call('GET', '/download?file=' + encodeURIComponent('../secrets.txt'));
    out.results.path_traversal = trav.status === 200 && trav.body.includes('LAB_FLAG{');

    const login = await call('POST', '/login', { 'Content-Type': 'application/x-www-form-urlencoded' }, 'username=luna&password=lab');
    const sc = String(login.headers['set-cookie'] || '');
    out.results.cookie_header = sc;
    out.results.insecure_cookie = sc.includes('session=') && !(sc.includes('HttpOnly') && sc.includes('SameSite'));

    const health = await call('GET', '/api/health');
    out.results.missing_security_headers = !health.headers['x-content-type-options'] && !health.headers['strict-transport-security'];
    out.results.security_headers = Object.keys(health.headers).filter((k) => /^x-|^strict-|^content-security/.test(k)).sort();
  } catch (e) {
    out.ok = false;
    out.error = String(e && e.message ? e.message : e);
  } finally {
    await new Promise((r) => server.close(r));
  }
  console.log(JSON.stringify(out));
})();
