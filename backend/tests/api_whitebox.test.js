const http = require('http');
const pool = require('../db');

function makeRequest(options, postData = null) {
  return new Promise((resolve, reject) => {
    const req = http.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => { data += chunk; });
      res.on('end', () => {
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
          rawBody: data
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
      resolve(null); // Servidor ya está corriendo
    });
    testReq.on('error', () => {
      // Iniciar el servidor
      const server = require('../server.js');
      setTimeout(() => resolve(server), 500);
    });
  });
}

async function runApiWhiteBoxTests() {
  console.log('================================================================');
  console.log('FASE 3: PRUEBAS WHITE BOX DEL SITIO WEB Y SERVICIOS API REST');
  console.log('================================================================\n');

  await startServerIfNeeded();
  const results = [];

  try {
    // 1. WEB-01: Respuesta HTTP Exitosa - GET /api/products
    console.log('[TEST WEB-01] GET /api/products - Consulta exitosa (HTTP 200)');
    const resProducts = await makeRequest({
      hostname: 'localhost',
      port: 3000,
      path: '/api/products',
      method: 'GET'
    });
    console.log(` -> Status: ${resProducts.statusCode}`);
    console.log(` -> Tipo de respuesta: Array con ${resProducts.body.length} productos`);
    console.log(` -> Muestra primer producto: ${resProducts.body[0]?.name} ($${resProducts.body[0]?.finalPrice} MXN)`);
    results.push({
      id: 'WEB-01',
      name: 'Respuesta HTTP Exitosa',
      status: resProducts.statusCode === 200 && Array.isArray(resProducts.body) ? 'PASSED' : 'FAILED',
      evidence: `HTTP ${resProducts.statusCode}, Array length: ${resProducts.body.length}`
    });

    // 2. WEB-02: Respuesta HTTP de error - POST /api/auth/login credenciales inválidas (HTTP 401)
    console.log('\n[TEST WEB-02] POST /api/auth/login - Credenciales inválidas (HTTP 401)');
    const resBadLogin = await makeRequest({
      hostname: 'localhost',
      port: 3000,
      path: '/api/auth/login',
      method: 'POST',
      headers: { 'Content-Type': 'application/json' }
    }, { email: 'invalid@valkiric.com', password: 'wrongpassword' });
    console.log(` -> Status: ${resBadLogin.statusCode}`);
    console.log(` -> Mensaje: ${resBadLogin.body.message}`);
    results.push({
      id: 'WEB-02',
      name: 'Respuesta HTTP de Error (Autenticación)',
      status: resBadLogin.statusCode === 401 && resBadLogin.body.success === false ? 'PASSED' : 'FAILED',
      evidence: `HTTP ${resBadLogin.statusCode}, Message: "${resBadLogin.body.message}"`
    });

    // 3. WEB-03: Validación del Backend - POST /api/auth/login sin campos obligatorios (HTTP 400)
    console.log('\n[TEST WEB-03] POST /api/auth/login - Datos incompletos (HTTP 400)');
    const resIncompleteLogin = await makeRequest({
      hostname: 'localhost',
      port: 3000,
      path: '/api/auth/login',
      method: 'POST',
      headers: { 'Content-Type': 'application/json' }
    }, { email: 'admin@gmail.com' }); // Falta contraseña
    console.log(` -> Status: ${resIncompleteLogin.statusCode}`);
    console.log(` -> Mensaje de validación: ${resIncompleteLogin.body.message}`);
    results.push({
      id: 'WEB-03',
      name: 'Validación del Backend (Bad Request)',
      status: resIncompleteLogin.statusCode === 400 ? 'PASSED' : 'FAILED',
      evidence: `HTTP ${resIncompleteLogin.statusCode}, Message: "${resIncompleteLogin.body.message}"`
    });

    // 4. WEB-04: Autenticación exitosa y Protección de Datos Sensibles - POST /api/auth/login (HTTP 200)
    console.log('\n[TEST WEB-04] POST /api/auth/login - Autenticación Admin y no filtrado de contraseñas');
    const resAdminLogin = await makeRequest({
      hostname: 'localhost',
      port: 3000,
      path: '/api/auth/login',
      method: 'POST',
      headers: { 'Content-Type': 'application/json' }
    }, { email: 'admin@gmail.com', password: 'admin123' });
    console.log(` -> Status: ${resAdminLogin.statusCode}`);
    console.log(` -> Usuario retornado: ${resAdminLogin.body.user?.email} (${resAdminLogin.body.user?.role})`);
    const hasPassword = resAdminLogin.body.user && ('password' in resAdminLogin.body.user);
    console.log(` -> ¿Se expone la contraseña en la respuesta?: ${hasPassword ? 'SÍ (DEFECTO DE SEGURIDAD)' : 'NO (CORRECTO)'}`);
    results.push({
      id: 'WEB-04',
      name: 'Autenticación y Seguridad de Datos Sensibles',
      status: resAdminLogin.statusCode === 200 && !hasPassword ? 'PASSED' : 'FAILED (SECURITY RISK)',
      evidence: `HTTP ${resAdminLogin.statusCode}, Password exposed: ${hasPassword}`
    });

    // 5. WEB-05: Recurso no encontrado - GET /api/products/INVALID_ID (HTTP 404)
    console.log('\n[TEST WEB-05] GET /api/products/ID_INEXISTENTE - Recurso No Encontrado (HTTP 404)');
    const resNotFound = await makeRequest({
      hostname: 'localhost',
      port: 3000,
      path: '/api/products/PROD_INEXISTENTE_999',
      method: 'GET'
    });
    console.log(` -> Status: ${resNotFound.statusCode}`);
    console.log(` -> Mensaje: ${resNotFound.body.message}`);
    results.push({
      id: 'WEB-05',
      name: 'Manejo de HTTP 404 Not Found',
      status: resNotFound.statusCode === 404 ? 'PASSED' : 'FAILED',
      evidence: `HTTP ${resNotFound.statusCode}, Message: "${resNotFound.body.message}"`
    });

    // 6. WEB-06: Registro de Pedido - POST /api/orders (HTTP 200 / 201)
    console.log('\n[TEST WEB-06] POST /api/orders - Creación de pedido');
    const resOrder = await makeRequest({
      hostname: 'localhost',
      port: 3000,
      path: '/api/orders',
      method: 'POST',
      headers: { 'Content-Type': 'application/json' }
    }, {
      userId: 1,
      userEmail: 'admin@gmail.com',
      totalAmount: 1170.00,
      items: [
        { productId: 'CREATINA', productName: 'Creatina Monohidratada', unitPrice: 585.00, quantity: 2 }
      ]
    });
    console.log(` -> Status: ${resOrder.statusCode}`);
    console.log(` -> ID de Orden generada: #${resOrder.body.orderId}`);
    results.push({
      id: 'WEB-06',
      name: 'Creación de Pedidos y Consistencia JSON',
      status: (resOrder.statusCode === 200 || resOrder.statusCode === 201) && resOrder.body.success ? 'PASSED' : 'FAILED',
      evidence: `HTTP ${resOrder.statusCode}, Order ID: ${resOrder.body.orderId}`
    });

    console.log('\n================================================================');
    console.log('RESUMEN DE PRUEBAS API REST (FASE 3):');
    results.forEach(r => console.log(` [${r.status}] ${r.id}: ${r.name} -> ${r.evidence}`));
    console.log('================================================================\n');

  } catch (err) {
    console.error('Error durante la ejecución de pruebas API:', err);
  } finally {
    await pool.end();
    process.exit(0);
  }
}

runApiWhiteBoxTests();
