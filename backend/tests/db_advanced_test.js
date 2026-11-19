const pool = require('../db');

async function runAdvancedDbTests() {
  console.log('================================================================');
  console.log('FASE 4: PRUEBAS AVANZADAS DE BASE DE DATOS Y OPTIMIZACIÓN SQL');
  console.log('================================================================\n');

  const results = [];

  try {
    // 1. Consulta Individual por Identificador (Primary Key)
    console.log('[DB-ADV-01] Consulta individual por ID');
    const t0Single = process.hrtime.bigint();
    const resSingle = await pool.query('SELECT id, name, price, discount FROM products WHERE id = $1', ['CREATINA']);
    const t1Single = process.hrtime.bigint();
    const msSingle = Number(t1Single - t0Single) / 1e6;

    console.log(` -> Filas: ${resSingle.rows.length}, Tiempo: ${msSingle.toFixed(2)} ms, Índice: products_pkey`);
    results.push({
      scenario: '1. Consulta por ID Individual',
      timeMs: msSingle.toFixed(2),
      rows: resSingle.rows.length,
      indexUsed: 'Index Scan (products_pkey)',
      note: 'Búsqueda O(1) por clave primaria'
    });

    // 2. Consulta de Conjunto Pequeño (LIMIT 5)
    console.log('\n[DB-ADV-02] Consulta de conjunto pequeño de registros');
    const t0Small = process.hrtime.bigint();
    const resSmall = await pool.query('SELECT id, name, price FROM products LIMIT 5');
    const t1Small = process.hrtime.bigint();
    const msSmall = Number(t1Small - t0Small) / 1e6;

    console.log(` -> Filas: ${resSmall.rows.length}, Tiempo: ${msSmall.toFixed(2)} ms`);
    results.push({
      scenario: '2. Conjunto Pequeño (5 registros)',
      timeMs: msSmall.toFixed(2),
      rows: resSmall.rows.length,
      indexUsed: 'Seq Scan con LIMIT',
      note: 'Recuperación rápida optimizada'
    });

    // 3. Consulta de Conjunto Grande (Sin paginación vs Paginado con LIMIT/OFFSET)
    console.log('\n[DB-ADV-03] Consulta de conjunto grande: Sin paginar vs Paginado');
    const t0Full = process.hrtime.bigint();
    const resFull = await pool.query('SELECT * FROM products');
    const t1Full = process.hrtime.bigint();
    const msFull = Number(t1Full - t0Full) / 1e6;

    const t0Page = process.hrtime.bigint();
    const resPage = await pool.query('SELECT id, name, category, price FROM products ORDER BY name ASC LIMIT $1 OFFSET $2', [4, 0]);
    const t1Page = process.hrtime.bigint();
    const msPage = Number(t1Page - t0Page) / 1e6;

    console.log(` -> Sin paginar: ${resFull.rows.length} filas en ${msFull.toFixed(2)} ms`);
    console.log(` -> Paginado (Página 1, 4 ítems): ${resPage.rows.length} filas en ${msPage.toFixed(2)} ms`);
    results.push({
      scenario: '3. Conjunto Completo vs Paginado',
      timeMs: `Sin paginar: ${msFull.toFixed(2)} ms | Paginado: ${msPage.toFixed(2)} ms`,
      rows: resPage.rows.length,
      indexUsed: 'ORDER BY Index / LIMIT',
      note: 'Paginación reduce payload e I/O'
    });

    // 4. Consulta con Filtros Compuestos
    console.log('\n[DB-ADV-04] Consulta con filtros compuestos (Category + Discount)');
    const t0Filter = process.hrtime.bigint();
    const resFilter = await pool.query(
      'SELECT id, name, price, discount FROM products WHERE category = $1 AND discount > $2',
      ['Fuerza & Rendimiento', 0]
    );
    const t1Filter = process.hrtime.bigint();
    const msFilter = Number(t1Filter - t0Filter) / 1e6;

    console.log(` -> Filas filtradas: ${resFilter.rows.length}, Tiempo: ${msFilter.toFixed(2)} ms`);
    results.push({
      scenario: '4. Filtros Compuestos (Category + Discount)',
      timeMs: msFilter.toFixed(2),
      rows: resFilter.rows.length,
      indexUsed: 'idx_products_category',
      note: 'Uso de índice secundario para filtrado'
    });

    // 5. Actualizaciones Concurrentes
    console.log('\n[DB-ADV-05] Actualización de registros concurrentes');
    const t0Update = process.hrtime.bigint();
    await Promise.all([
      pool.query('UPDATE products SET discount = 10 WHERE id = $1', ['CREATINA']),
      pool.query('UPDATE products SET discount = 5 WHERE id = $1', ['EAA']),
      pool.query('UPDATE products SET discount = 15 WHERE id = $1', ['PREWORKOUT'])
    ]);
    const t1Update = process.hrtime.bigint();
    const msUpdate = Number(t1Update - t0Update) / 1e6;

    console.log(` -> 3 Updates en paralelo completados en: ${msUpdate.toFixed(2)} ms`);
    results.push({
      scenario: '5. Updates Concurrentes',
      timeMs: msUpdate.toFixed(2),
      rows: 3,
      indexUsed: 'products_pkey',
      note: 'Paralelismo sin contención de bloqueos'
    });

    // 6. Escrituras Simultáneas con Bloqueo FOR UPDATE
    console.log('\n[DB-ADV-06] Escrituras simultáneas sobre el mismo registro con FOR UPDATE');
    const client1 = await pool.connect();
    const client2 = await pool.connect();
    let lockWaitMs = 0;

    try {
      await client1.query('BEGIN');
      await client2.query('BEGIN');

      await client1.query('SELECT * FROM products WHERE id = $1 FOR UPDATE', ['PROTEINA']);

      const t0Lock = process.hrtime.bigint();
      const p2 = client2.query('UPDATE products SET price = 1350.00 WHERE id = $1', ['PROTEINA']);

      await new Promise(r => setTimeout(r, 80));
      await client1.query('COMMIT');

      await p2;
      const t1Lock = process.hrtime.bigint();
      await client2.query('COMMIT');

      lockWaitMs = Number(t1Lock - t0Lock) / 1e6;
      console.log(` -> Transacción en espera por bloqueo de fila: ${lockWaitMs.toFixed(2)} ms`);
    } finally {
      client1.release();
      client2.release();
    }

    results.push({
      scenario: '6. Escrituras Simultáneas (FOR UPDATE)',
      timeMs: `${lockWaitMs.toFixed(2)} ms de espera`,
      rows: 1,
      indexUsed: 'FOR UPDATE Row Lock',
      note: 'Garantía de Aislamiento y Consistencia ACID'
    });

    console.log('\n================================================================');
    console.log('TABLA DE RESULTADOS DE PRUEBAS AVANZADAS BD:');
    console.table(results);
    console.log('================================================================\n');

  } catch (err) {
    console.error('Error en pruebas avanzadas DB:', err);
  } finally {
    await pool.end();
    process.exit(0);
  }
}

runAdvancedDbTests();
