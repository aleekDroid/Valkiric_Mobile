const pool = require('../db');

async function runDbWhiteBoxTests() {
  console.log('================================================================');
  console.log('FASE 4: PRUEBAS WHITE BOX DE LA BASE DE DATOS (POSTGRESQL)');
  console.log('================================================================\n');

  const results = [];
  const performanceLogs = [];

  try {
    // 1. DB-01: Inserción Válida (INSERT INTO users)
    console.log('[TEST DB-01] Inserción de un registro válido');
    const testEmail = `test.wb.${Date.now()}@valkiric.com`;
    const t0Insert = process.hrtime.bigint();
    const insertRes = await pool.query(
      `INSERT INTO users (name, email, password, role) VALUES ($1, $2, $3, $4) RETURNING id, email`,
      ['Usuario Prueba Whitebox', testEmail, 'secure123', 'client']
    );
    const t1Insert = process.hrtime.bigint();
    const insertMs = Number(t1Insert - t0Insert) / 1e6;
    const insertedUserId = insertRes.rows[0].id;

    console.log(` -> Usuario insertado ID #${insertedUserId}, Email: ${insertRes.rows[0].email} (${insertMs.toFixed(2)} ms)`);
    results.push({
      id: 'DB-01',
      name: 'Inserción de registro válido',
      status: insertRes.rows.length === 1 ? 'PASSED' : 'FAILED',
      evidence: `Insert ID: ${insertedUserId}, Time: ${insertMs.toFixed(2)} ms`
    });
    performanceLogs.push({ query: 'INSERT INTO users', durationMs: insertMs });

    // 2. DB-02: Integridad y Restricción UNIQUE (Inserción duplicada)
    console.log('\n[TEST DB-02] Integridad de datos - Inserción duplicada (UNIQUE constraint)');
    let uniqueConstraintCaught = false;
    try {
      await pool.query(
        `INSERT INTO users (name, email, password, role) VALUES ($1, $2, $3, $4)`,
        ['Usuario Duplicado', testEmail, 'pass123', 'client']
      );
    } catch (err) {
      if (err.code === '23505') { // Code 23505 es unique_violation en PostgreSQL
        uniqueConstraintCaught = true;
        console.log(` -> Restricción UNIQUE capturada correctamente: ${err.message}`);
      }
    }
    results.push({
      id: 'DB-02',
      name: 'Integridad de Datos (UNIQUE Constraint)',
      status: uniqueConstraintCaught ? 'PASSED' : 'FAILED',
      evidence: uniqueConstraintCaught ? 'Violación de UNIQUE interceptada por PG' : 'Falla: se duplicó email'
    });

    // 3. DB-03: Consulta por Identificador Existente
    console.log('\n[TEST DB-03] Consulta por ID existente (SELECT * FROM products WHERE id = $1)');
    const t0QueryExist = process.hrtime.bigint();
    const queryExistRes = await pool.query('SELECT * FROM products WHERE id = $1', ['CREATINA']);
    const t1QueryExist = process.hrtime.bigint();
    const queryExistMs = Number(t1QueryExist - t0QueryExist) / 1e6;

    console.log(` -> Producto encontrado: "${queryExistRes.rows[0]?.name}" (${queryExistMs.toFixed(2)} ms)`);
    results.push({
      id: 'DB-03',
      name: 'Consulta por ID Existente',
      status: queryExistRes.rows.length === 1 ? 'PASSED' : 'FAILED',
      evidence: `Found: ${queryExistRes.rows[0]?.id}, Time: ${queryExistMs.toFixed(2)} ms`
    });
    performanceLogs.push({ query: 'SELECT product BY ID', durationMs: queryExistMs });

    // 4. DB-04: Consulta por Identificador Inexistente
    console.log('\n[TEST DB-04] Consulta por ID inexistente');
    const queryNoExistRes = await pool.query('SELECT * FROM products WHERE id = $1', ['PRODUCTO_FANTASMA']);
    console.log(` -> Resultados devueltos: ${queryNoExistRes.rows.length} (esperado 0)`);
    results.push({
      id: 'DB-04',
      name: 'Consulta por ID Inexistente',
      status: queryNoExistRes.rows.length === 0 ? 'PASSED' : 'FAILED',
      evidence: `Rows returned: ${queryNoExistRes.rows.length}`
    });

    // 5. DB-05: Actualización de Registro y Verificación de Persistencia
    console.log('\n[TEST DB-05] Actualización de registro (UPDATE) y Persistencia');
    const updatedPrice = 670.00;
    await pool.query('UPDATE products SET price = $1 WHERE id = $2', [updatedPrice, 'CREATINA']);

    const verifyUpdateRes = await pool.query('SELECT price FROM products WHERE id = $1', ['CREATINA']);
    const actualPrice = parseFloat(verifyUpdateRes.rows[0].price);
    console.log(` -> Precio actualizado a: $${actualPrice} MXN (Esperado $${updatedPrice})`);

    // Restaurar precio original
    await pool.query('UPDATE products SET price = $1 WHERE id = $2', [650.00, 'CREATINA']);

    results.push({
      id: 'DB-05',
      name: 'Actualización y Persistencia de Registro',
      status: actualPrice === updatedPrice ? 'PASSED' : 'FAILED',
      evidence: `Updated price verified: $${actualPrice}`
    });

    // 6. DB-06: Eliminación de Registro
    console.log('\n[TEST DB-06] Eliminación de registro (DELETE FROM users)');
    const deleteRes = await pool.query('DELETE FROM users WHERE id = $1', [insertedUserId]);
    const verifyDeleteRes = await pool.query('SELECT * FROM users WHERE id = $1', [insertedUserId]);

    console.log(` -> Filas eliminadas: ${deleteRes.rowCount}, Filas restantes con ese ID: ${verifyDeleteRes.rows.length}`);
    results.push({
      id: 'DB-06',
      name: 'Eliminación y Verificación de Registro',
      status: deleteRes.rowCount === 1 && verifyDeleteRes.rows.length === 0 ? 'PASSED' : 'FAILED',
      evidence: `Deleted rows: ${deleteRes.rowCount}`
    });

    // 7. DB-CONCURRENCY: Prueba de Transacciones Concurrentes sobre la misma fila
    console.log('\n[TEST DB-CONCURRENCY] Concurrencia - Transacciones simultáneas con bloqueo (FOR UPDATE)');
    const client1 = await pool.connect();
    const client2 = await pool.connect();
    let concurrencyPassed = false;

    try {
      await client1.query('BEGIN');
      await client2.query('BEGIN');

      // Cliente 1 adquiere un bloqueo exclusivo sobre la fila CREATINA
      await client1.query('SELECT * FROM products WHERE id = $1 FOR UPDATE', ['CREATINA']);

      // Cliente 2 intenta actualizar la misma fila. Esto esperará hasta que Cliente 1 termine
      const t0Lock = process.hrtime.bigint();
      const client2Promise = client2.query('UPDATE products SET discount = 12 WHERE id = $1', ['CREATINA']);

      // Esperar 100ms y hacer COMMIT en Cliente 1 para liberar bloqueo
      await new Promise(r => setTimeout(r, 100));
      await client1.query('COMMIT');

      await client2Promise;
      const t1Lock = process.hrtime.bigint();
      await client2.query('COMMIT');

      const lockWaitMs = Number(t1Lock - t0Lock) / 1e6;
      console.log(` -> Transacción en Cliente 2 esperó la liberación del bloqueo (${lockWaitMs.toFixed(2)} ms)`);
      concurrencyPassed = lockWaitMs >= 90; // Confirmó que el bloqueo forzó aislamiento

      // Revertir descuento
      await pool.query('UPDATE products SET discount = 10 WHERE id = $1', ['CREATINA']);
    } catch (e) {
      console.error('Error en prueba de concurrencia:', e.message);
      await client1.query('ROLLBACK').catch(() => {});
      await client2.query('ROLLBACK').catch(() => {});
    } finally {
      client1.release();
      client2.release();
    }

    results.push({
      id: 'DB-07',
      name: 'Prueba de Concurrencia y Aislamiento de Transacciones',
      status: concurrencyPassed ? 'PASSED' : 'FAILED',
      evidence: `Transaction isolation lock verified`
    });

    // 8. EXPLAIN ANALYZE Plan de Ejecución
    console.log('\n[TEST DB-EXPLAIN] Medición de Planes de Ejecución (EXPLAIN ANALYZE)');
    const explain1 = await pool.query('EXPLAIN ANALYZE SELECT * FROM products WHERE id = $1', ['CREATINA']);
    console.log(' -> EXPLAIN ANALYZE (Consulta por Primary Key):');
    explain1.rows.forEach(r => console.log(`    ${r['QUERY PLAN']}`));

    const explain2 = await pool.query('EXPLAIN ANALYZE SELECT * FROM orders WHERE user_id = $1', [1]);
    console.log(' -> EXPLAIN ANALYZE (Consulta de Pedidos por User ID):');
    explain2.rows.forEach(r => console.log(`    ${r['QUERY PLAN']}`));

    console.log('\n================================================================');
    console.log('RESUMEN DE PRUEBAS BASE DE DATOS (FASE 4):');
    results.forEach(r => console.log(` [${r.status}] ${r.id}: ${r.name} -> ${r.evidence}`));
    console.log('================================================================\n');

  } catch (err) {
    console.error('Error durante la ejecución de pruebas DB:', err);
  } finally {
    await pool.end();
    process.exit(0);
  }
}

runDbWhiteBoxTests();
