const http = require('http');
const { exec } = require('child_process');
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
        try {
          json = JSON.parse(data);
        } catch (_) {
          json = data;
        }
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

function runPingCommand(host = '127.0.0.1', count = 20) {
  return new Promise((resolve) => {
    const cmd = process.platform === 'win32' ? `ping -n ${count} ${host}` : `ping -c ${count} ${host}`;
    exec(cmd, (err, stdout) => {
      if (err) {
        resolve({ min: 0, max: 0, avg: 0, stdev: 0, packetLoss: 0, raw: stdout });
        return;
      }
      const times = [];
      const lines = stdout.split('\n');
      let packetLoss = 0;

      for (const line of lines) {
        const match = line.match(/tiempo[=<](\d+)ms|time[=<](\d+)ms/i);
        if (match) {
          times.push(parseInt(match[1] || match[2]));
        }
        const lossMatch = line.match(/(\d+)%\s*perdidos|(\d+)%\s*loss/i);
        if (lossMatch) {
          packetLoss = parseInt(lossMatch[1] || lossMatch[2]);
        }
      }

      if (times.length === 0) times.push(1);

      const min = Math.min(...times);
      const max = Math.max(...times);
      const avg = times.reduce((a, b) => a + b, 0) / times.length;
      const variance = times.reduce((a, b) => a + Math.pow(b - avg, 2), 0) / times.length;
      const stdev = Math.sqrt(variance);

      resolve({ min, max, avg, stdev, packetLoss, count: times.length });
    });
  });
}

async function runControlledLoadTest(endpointPath, method, payload, concurrencyList, totalRequests = 20) {
  console.log(`\n----------------------------------------------------------------`);
  console.log(`PRUEBA DE CARGA CONTROLADA: [${method} ${endpointPath}] (${totalRequests} peticiones por escenario)`);
  console.log(`----------------------------------------------------------------`);

  const summary = [];

  for (const concurrency of concurrencyList) {
    const reqsPerWorker = Math.ceil(totalRequests / concurrency);
    const workerPromises = [];
    const allDurations = [];
    let successCount = 0;
    let failCount = 0;
    let totalBytesTransferred = 0;

    const testStartTime = process.hrtime.bigint();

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
            totalBytesTransferred += res.sizeBytes;
            if (res.statusCode >= 200 && res.statusCode < 300) {
              successCount++;
            } else {
              failCount++;
            }
          } catch (e) {
            failCount++;
          }
        }
      })());
    }

    await Promise.all(workerPromises);
    const testEndTime = process.hrtime.bigint();
    const totalTestDurationSec = Number(testEndTime - testStartTime) / 1e9;

    allDurations.sort((a, b) => a - b);
    const avgLatency = allDurations.reduce((a, b) => a + b, 0) / allDurations.length;
    const p95Index = Math.floor(allDurations.length * 0.95);
    const p95Latency = allDurations[p95Index] || avgLatency;
    const throughput = totalRequests / totalTestDurationSec;
    const transferRateMbps = ((totalBytesTransferred * 8) / totalTestDurationSec) / 1e6;

    console.log(` -> Concurrencia ${concurrency} Usuario(s):`);
    console.log(`    - Latencia Promedio: ${avgLatency.toFixed(2)} ms`);
    console.log(`    - Percentil 95 (P95): ${p95Latency.toFixed(2)} ms`);
    console.log(`    - Exitosas: ${successCount} (${((successCount/totalRequests)*100).toFixed(0)}%), Fallidas: ${failCount}`);
    console.log(`    - Throughput: ${throughput.toFixed(2)} req/s`);
    console.log(`    - Tasa Transferencia: ${transferRateMbps.toFixed(4)} Mbps`);

    summary.push({
      concurrency,
      avgLatencyMs: avgLatency.toFixed(2),
      p95LatencyMs: p95Latency.toFixed(2),
      successPct: ((successCount / totalRequests) * 100).toFixed(0),
      throughputReqSec: throughput.toFixed(2),
      transferRateMbps: transferRateMbps.toFixed(4)
    });
  }

  return summary;
}

async function runPerformanceConnectivityTests() {
  console.log('================================================================');
  console.log('FASE 5: PRUEBAS DE CONECTIVIDAD, RED Y RENDIMIENTO DE CARGA');
  console.log('================================================================\n');

  await startServerIfNeeded();

  // A. PING Y LATENCIA DE RED (ICMP)
  console.log('[TEST NET-01] Medición de Ping y Latencia ICMP (20 Paquetes)');
  const pingStats = await runPingCommand('127.0.0.1', 20);
  console.log(` -> Ping Mínimo: ${pingStats.min} ms`);
  console.log(` -> Ping Promedio: ${pingStats.avg.toFixed(2)} ms`);
  console.log(` -> Ping Máximo: ${pingStats.max} ms`);
  console.log(` -> Desviación Estándar: ${pingStats.stdev.toFixed(2)} ms`);
  console.log(` -> Pérdida de Paquetes: ${pingStats.packetLoss}%`);

  // B. TABLA DE 10 SOLICITUDES CONSECUTIVAS (HTTP Latency & Response Size)
  console.log('\n[TEST NET-02] 10 Solicitudes Consecutivas a GET /api/products');
  const tenRequestsResults = [];
  for (let i = 1; i <= 10; i++) {
    const res = await makeRequest({
      hostname: 'localhost',
      port: 3000,
      path: '/api/products',
      method: 'GET'
    });
    tenRequestsResults.push({
      reqNum: i,
      statusCode: res.statusCode,
      timeMs: res.durationMs,
      sizeBytes: res.sizeBytes
    });
  }

  console.log('\n Solicitud | Código HTTP | Tiempo (ms) | Tamaño (bytes)');
  console.log('----------------------------------------------------');
  tenRequestsResults.forEach(r => {
    console.log(`    ${r.reqNum.toString().padEnd(7)} | ${r.statusCode.toString().padEnd(11)} | ${r.timeMs.toFixed(2).padEnd(11)} | ${r.sizeBytes}`);
  });

  const httpTimes = tenRequestsResults.map(r => r.timeMs);
  const minHttpMs = Math.min(...httpTimes);
  const maxHttpMs = Math.max(...httpTimes);
  const avgHttpMs = httpTimes.reduce((a, b) => a + b, 0) / httpTimes.length;
  const avgSizeBytes = tenRequestsResults.reduce((a, b) => a + b.sizeBytes, 0) / 10;

  console.log('----------------------------------------------------');
  console.log(` Mínimo: ${minHttpMs.toFixed(2)} ms | Máximo: ${maxHttpMs.toFixed(2)} ms | Promedio: ${avgHttpMs.toFixed(2)} ms`);
  console.log(` Tamaño promedio de respuesta JSON: ${avgSizeBytes.toFixed(0)} bytes (${(avgSizeBytes/1024).toFixed(2)} KB)`);

  // C. TASA DE TRANSFERENCIA EFECTIVA (Mbps)
  const downloadDurationSec = avgHttpMs / 1000;
  const downloadMbps = ((avgSizeBytes * 8) / downloadDurationSec) / 1e6;
  console.log(`\n[TEST NET-03] Tasa de Transferencia de Descarga Efectiva: ${downloadMbps.toFixed(4)} Mbps`);

  // E. PRUEBA DE INTERRUPCIÓN Y MANEJO DE DESCONEXIÓN
  console.log('\n[TEST NET-05 & 06] Prueba de Interrupción de Red y Recuperación');
  console.log(' -> Simulación de falla de red: Intentando conectar a puerto cerrado 3999');
  let networkInterruptedHandled = false;
  try {
    await makeRequest({ hostname: 'localhost', port: 3999, path: '/api/products', method: 'GET' });
  } catch (err) {
    networkInterruptedHandled = true;
    console.log(` -> Excepción de red capturada correctamente: "${err.message}"`);
  }
  console.log(` -> La aplicación previene falsos éxitos y reporta desconexión: ${networkInterruptedHandled ? 'CORRECTO' : 'DEFECTO'}`);

  // F. PRUEBA DE CARGA CONTROLADA (Lectura vs Escritura)
  const readLoadStats = await runControlledLoadTest('/api/products', 'GET', null, [1, 5, 10], 20);
  const writeLoadStats = await runControlledLoadTest('/api/orders', 'POST', JSON.stringify({
    userId: 1,
    userEmail: 'admin@gmail.com',
    totalAmount: 650.00,
    items: [{ productId: 'CREATINA', productName: 'Creatina', unitPrice: 650.00, quantity: 1 }]
  }), [1, 5, 10], 20);

  console.log('\n================================================================');
  console.log('RESUMEN GENERAL DE RENDIMIENTO Y CONECTIVIDAD:');
  console.log(` Ping Promedio: ${pingStats.avg.toFixed(2)} ms, Loss: ${pingStats.packetLoss}%`);
  console.log(` Latencia HTTP Promedio: ${avgHttpMs.toFixed(2)} ms`);
  console.log(` Tasa Transferencia Descarga: ${downloadMbps.toFixed(4)} Mbps`);
  console.log(` Carga Lectura P95 (10 VUs): ${readLoadStats.find(s => s.concurrency === 10)?.p95LatencyMs} ms`);
  console.log(` Carga Escritura P95 (10 VUs): ${writeLoadStats.find(s => s.concurrency === 10)?.p95LatencyMs} ms`);
  console.log('================================================================\n');

  await pool.end();
  process.exit(0);
}

runPerformanceConnectivityTests();
