const { Pool } = require('pg');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });

const poolConfig = process.env.DATABASE_URL
  ? {
      connectionString: process.env.DATABASE_URL,
      ssl: { rejectUnauthorized: false }
    }
  : {
      host: process.env.DB_HOST || 'localhost',
      port: parseInt(process.env.DB_PORT || '5432'),
      user: process.env.DB_USER || 'postgres',
      password: process.env.DB_PASSWORD || 'admin123',
      database: process.env.DB_NAME || 'valkiric_db',
      ...(process.env.DB_SSL === 'true' ? { ssl: { rejectUnauthorized: false } } : {})
    };

const pool = new Pool(poolConfig);

pool.on('connect', () => {
  console.log('[PostgreSQL] Conexión establecida exitosamente a la base de datos.');
});

pool.on('error', (err) => {
  console.error('[PostgreSQL Error Unexpected]', err);
});

module.exports = pool;
