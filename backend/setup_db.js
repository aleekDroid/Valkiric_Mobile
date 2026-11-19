const fs = require('fs');
const path = require('path');
const { Client } = require('pg');
require('dotenv').config();

const passwordsToTry = [
  process.env.DB_PASSWORD,
  'postgres',
  'admin',
  'root',
  '123456',
  '1234',
  'password'
].filter(Boolean);

async function findWorkingClient(databaseName = 'postgres') {
  for (const pwd of passwordsToTry) {
    const client = new Client({
      host: process.env.DB_HOST || 'localhost',
      port: parseInt(process.env.DB_PORT || '5432'),
      user: process.env.DB_USER || 'postgres',
      password: pwd,
      database: databaseName,
    });

    try {
      await client.connect();
      console.log(`[setup_db] Conectado exitosamente con la contraseña de PostgreSQL: "${pwd}"`);
      // Si la contraseña funcionó y no era la que estaba en .env, actualizamos .env
      if (pwd !== process.env.DB_PASSWORD) {
        process.env.DB_PASSWORD = pwd;
        updateEnvPassword(pwd);
      }
      return client;
    } catch (err) {
      await client.end().catch(() => {});
    }
  }
  throw new Error('No se pudo conectar a PostgreSQL. Por favor revisa la contraseña en backend/.env');
}

function updateEnvPassword(newPwd) {
  const envPath = path.join(__dirname, '.env');
  if (fs.existsSync(envPath)) {
    let envContent = fs.readFileSync(envPath, 'utf8');
    envContent = envContent.replace(/DB_PASSWORD=.*/g, `DB_PASSWORD=${newPwd}`);
    fs.writeFileSync(envPath, envContent, 'utf8');
  }
}

async function setupDatabase() {
  console.log('[setup_db] Iniciando configuración de la base de datos PostgreSQL...');

  // 1. Conectar a base de datos predeterminada 'postgres' para verificar/crear 'valkiric_db'
  let client = await findWorkingClient('postgres');

  const res = await client.query("SELECT 1 FROM pg_database WHERE datname = 'valkiric_db'");
  if (res.rowCount === 0) {
    console.log('[setup_db] Creando base de datos "valkiric_db"...');
    await client.query('CREATE DATABASE valkiric_db');
  } else {
    console.log('[setup_db] La base de datos "valkiric_db" ya existe.');
  }
  await client.end();

  // 2. Conectar directamente a 'valkiric_db' para ejecutar el esquema
  client = await findWorkingClient('valkiric_db');

  console.log('[setup_db] Ejecutando esquema de tablas e inserción de datos iniciales...');
  const schemaSql = fs.readFileSync(path.join(__dirname, 'schema.sql'), 'utf8');
  await client.query(schemaSql);

  console.log('----------------------------------------------------');
  console.log('¡BASE DE DATOS CONFIGURADA EXITOSAMENTE EN POSTGRESQL!');
  console.log('Usuario de acceso por defecto: admin@gmail.com');
  console.log('Contraseña por defecto:        admin123');
  console.log('----------------------------------------------------');

  await client.end();
}

setupDatabase().catch((err) => {
  console.error('[setup_db] Error al configurar la base de datos:', err.message);
  process.exit(1);
});
