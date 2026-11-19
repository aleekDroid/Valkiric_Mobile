const { Pool } = require('pg');
const path = require('path');
require('dotenv').config({ path: path.join(__dirname, '.env') });

const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: parseInt(process.env.DB_PORT || '5432'),
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'admin123',
  database: process.env.DB_NAME || 'valkiric_db',
});

pool.on('connect', () => {
  console.log('[PostgreSQL] Conexión establecida a la base de datos:', process.env.DB_NAME || 'valkiric_db');
});

pool.on('error', (err) => {
  console.error('[PostgreSQL Error Unexpected]', err);
});

module.exports = pool;
