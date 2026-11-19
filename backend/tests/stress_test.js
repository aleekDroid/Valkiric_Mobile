const http = require('http');
const pool = require('../db');

function makeRequest(options, postData = null) {
  const start = process.hrtime.bigint();
  return new Promise((resolve, reject) => {
    const req = http.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => { data += chunk; });
      res.on('end', () => {
        const end = process.hrtime.bigint();
        const durationMs = Number(end - start) / 1e6;
        const sizeBytes = Buffer.byteLength(data, 'utf8');
        let json = null;
        try { json = JSON.parse(data); } catch (_) { json = data; }
        resolve({
          statusCode: res.statusCode,
          headers: res.headers,
          body: json,
          sizeBytes,
          durationMs
        });
      });
    });

    req.on('error', (err) => reject(err));

    if (postData) {
      req.write(typeof postData === 'string' ? postData : JSON.stringify(postData));
    }
    req.end();
  });
}

async function startServerIfNeeded() {
  return new Promise((resolve) => {
    const testReq = http.get('http://localhost:3000/api/health', () => {
      resolve(null);
    });
    testReq.on('error', () => {
      const server = require('../server.js');
      setTimeout(() => resolve(server), 500);
    });
  });
}

async function runStressBenchmark(endpointPath, method, payload, concurrencyLevels, totalRequestsPerLevel = 50) {
  console.log(`\n================================================================`);
  console.log(`PRUEBA DE ESTRÉS Y SATURACIÓN: [${method} ${endpointPath}] (${totalRequestsPerLevel} reqs/nivel)`);
  console.log(`================================================================`);

  const resultsTable = [];

  for (const concurrency of concurrencyLevels) {
    const reqsPerWorker = Math.ceil(totalRequestsPerLevel / concurrency);
    const workerPromises = [];
    const allDurations = [];
    const httpStatusCodes = {};
    let successCount = 0;
    let failCount = 0;

    const testStart = process.hrtime.bigint();

    for (let c = 0; c < concurrency; c++) {
      workerPromises.push((async () => {
        for (let i = 0; i < reqsPerWorker; i++) {
          try {
            const options = {
              hostname: 'localhost',
              port: 3000,
              path: endpointPath,
              method: method,
              headers: payload ? { 'Content-Type': 'application/json' } : {}
            };
            const res = await makeRequest(options, payload);
            allDurations.push(res.durationMs);

            httpStatusCodes[res.statusCode] = (httpStatusCodes[res.statusCode] || 0) + 1;

            if (res.statusCode >= 200 && res.statusCode < 300) {
              successCount++;
            } else {
              failCount++;
            }
          } catch (err) {
            failCount++;
            httpStatusCodes['ERROR_RED'] = (httpStatusCodes['ERROR_RED'] || 0) + 1;
          }
        }
      })());
    }

    await Promise.all(workerPromises);
    const testEnd = process.hrtime.bigint();
    const durationSec = Number(testEnd - testStart) / 1e9;

    allDurations.sort((a, b) => a - b);
    const avgLatency = allDurations.reduce((a, b) => a + b, 0) / (allDurations.length || 1);
    const p90Index = Math.floor(allDurations.length * 0.90);
    const p95Index = Math.floor(allDurations.length * 0.95);
    const p90 = allDurations[p90Index] || avgLatency;
    const p95 = allDurations[p95Index] || avgLatency;
    const max = allDurations[allDurations.length - 1] || avgLatency;
    const rps = totalRequestsPerLevel / durationSec;
    const errorPct = (failCount / totalRequestsPerLevel) * 100;

    console.log(`\n -> Nivel de Concurrencia: ${concurrency} Usuario(s) Virtuales (VUs)`);
    console.log(`    - RPS (Solicitudes/seg): ${rps.toFixed(2)} req/s`);
    console.log(`    - Latencia Promedio:     ${avgLatency.toFixed(2)} ms`);
    console.log(`    - Latencia P90:          ${p90.toFixed(2)} ms`);
    console.log(`    - Latencia P95:          ${p95.toFixed(2)} ms`);
    console.log(`    - Latencia Máxima:       ${max.toFixed(2)} ms`);
    console.log(`    - Porcentaje Errores:    ${errorPct.toFixed(1)}% (${failCount}/${totalRequestsPerLevel})`);
    console.log(`    - Códigos HTTP:          ${JSON.stringify(httpStatusCodes)}`);

    resultsTable.push({
      concurrency,
      rps: rps.toFixed(2),
      avgLatencyMs: avgLatency.toFixed(2),
      p90Ms: p90.toFixed(2),
      p95Ms: p95.toFixed(2),
      maxMs: max.toFixed(2),
      errorPct: errorPct.toFixed(1),
      codes: JSON.stringify(httpStatusCodes)
    });
  }

  return resultsTable;
}

async function runAllStressTests() {
  await startServerIfNeeded();

  console.log('================================================================');
  console.log('FASE 3: PRUEBAS DE ESTRÉS, SATURACIÓN Y LÍMITES DE ESCALABILIDAD');
  console.log('================================================================');

  const concurrencyLevels = [1, 10, 25, 50, 100];

  const readResults = await runStressBenchmark('/api/products', 'GET', null, concurrencyLevels, 50);
  const writeResults = await runStressBenchmark('/api/orders', 'POST', JSON.stringify({
    userId: 1,
    userEmail: 'admin@gmail.com',
    items: [{ productId: 'CREATINA', productName: 'Creatina', unitPrice: 585.00, quantity: 1 }]
  }), concurrencyLevels, 50);

  console.log('\n================================================================');
  console.log('TABLA RESUMEN DE PRUEBAS DE ESTRÉS Y RPS:');
  console.log('================================================================');
  console.log('\n[ENDPOINT LECTURA: GET /api/products]');
  console.table(readResults);

  console.log('\n[ENDPOINT ESCRITURA: POST /api/orders]');
  console.table(writeResults);

  await pool.end();
  process.exit(0);
}

runAllStressTests();
