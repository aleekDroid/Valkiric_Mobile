-- Script de creación de Base de Datos para Valkiric Mobile (Optimizado y Asegurado)
-- Compatible con pgAdmin y ejecutable directamente en PostgreSQL

-- 1. Crear extensión para UUID si es necesario
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 2. Limpiar tablas existentes si se requiere
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- 3. Tabla de Usuarios
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    name VARCHAR(250) NOT NULL,
    email VARCHAR(250) UNIQUE NOT NULL,
    password VARCHAR(250) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'client',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 4. Tabla de Productos (Catálogo Valkiric)
CREATE TABLE products (
    id VARCHAR(50) PRIMARY KEY,
    name VARCHAR(250) NOT NULL,
    category VARCHAR(100) NOT NULL,
    price NUMERIC(10, 2) NOT NULL,
    discount INT NOT NULL DEFAULT 0,
    description TEXT,
    stock_quantity INT NOT NULL DEFAULT 15,
    in_stock BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 5. Tabla de Pedidos / Compras (con Idempotencia y Estado)
CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(id) ON DELETE SET NULL,
    user_email VARCHAR(250),
    total_amount NUMERIC(10, 2) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'COMPLETED',
    idempotency_key VARCHAR(100) UNIQUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 6. Detalle de Ítems del Pedido
CREATE TABLE order_items (
    id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    product_id VARCHAR(50) NOT NULL REFERENCES products(id),
    product_name VARCHAR(250) NOT NULL,
    unit_price NUMERIC(10, 2) NOT NULL,
    quantity INT NOT NULL DEFAULT 1
);

-- =========================================================
-- ÍNDICES SECUNDARIOS Y OPTIMIZACIÓN (DEF-04 & DEF-05)
-- =========================================================
CREATE INDEX idx_orders_user_id ON orders(user_id);
CREATE INDEX idx_orders_idempotency ON orders(idempotency_key);
CREATE INDEX idx_products_category ON products(category);

-- =========================================================
-- DATOS INICIALES (SEED DATA CON HASHEADO BCRYPT - DEF-01)
-- =========================================================

-- Usuarios iniciales (admin123 y cliente123 con hash bcrypt $2a$10$...)
INSERT INTO users (name, email, password, role)
VALUES
('Administrador Valkiric', 'admin@gmail.com', '$2b$10$tOahkaHX88NMizbA5q6TMuxTh/Z/smAedkRGe2t6Ii1UnbaJDNDdu', 'admin'),
('Cliente Valkiric', 'cliente@gmail.com', '$2b$10$Y1dFsbJOqoLc4pqK4RzGseGhNaA4pHiuxat6T5WH.EGfMvLk1Jwtu', 'client')
ON CONFLICT (email) DO NOTHING;

-- Catálogo Valkiric inicial
INSERT INTO products (id, name, category, price, discount, description, stock_quantity, in_stock) VALUES
('CREATINA', 'Creatina Monohidratada Valhalla 500g', 'Fuerza & Rendimiento', 650.00, 10, '100% pura y micronizada para máxima absorción. Sin saborizantes ni aditivos.', 15, TRUE),
('PROTEINA', 'Proteína Hidrolizada Berserker 2kg', 'Proteínas & Masa', 1350.00, 0, 'Aislado de suero de leche de ultra rápida asimilación. 28g de proteína por porción.', 8, TRUE),
('PREWORKOUT', 'Pre-Workout RAGNAROK 300g', 'Energía Extrema', 580.00, 15, 'Fórmula cargada con beta-alanina, cafeína anhidra y citrulina para bombeos brutales.', 0, FALSE),
('SHAKER', 'Shaker Metálico Odín 750ml', 'Accesorios', 290.00, 0, 'Acero inoxidable térmico, antiderrame y libre de BPA.', 25, TRUE),
('CINTURON', 'Cinturón de Levantamiento Mjolnir 10mm', 'Accesorios & Powerlifting', 1100.00, 20, 'Cuero genuino de alta densidad con palanca de acero templado para máxima presión intraabdominal.', 5, TRUE),
('STRAPS', 'Straps de Agarre Sigurd (Par)', 'Accesorios & Powerlifting', 220.00, 0, 'Algodón reforzado con soporte de neopreno en muñeca para peso muerto pesado.', 12, TRUE),
('EAA', 'Aminoácidos Esenciales EAA Valkiria 400g', 'Recuperación & Intra-Entreno', 520.00, 5, 'Matriz completa de 9 aminoácidos esenciales con electrolitos para hidratación muscular.', 10, TRUE),
('MULTIVIT', 'Complejo Multivitamínico Asgard 90 Caps', 'Salud & Bienestar', 340.00, 0, 'Vitaminas, minerales de alta biodisponibilidad y antioxidantes para atletas de alto rendimiento.', 20, TRUE)
ON CONFLICT (id) DO NOTHING;
