const express = require('express');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const pool = require('./db');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());

// Log de solicitudes HTTP
app.use((req, res, next) => {
  console.log(`[${new Date().toISOString()}] ${req.method} ${req.url}`);
  next();
});

// 1. Health check
app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', message: 'API Valkiric Mobile conectada a PostgreSQL (Optimizado & Asegurado)' });
});

// 2. Login de Usuario con hashing bcrypt seguro (DEF-01)
app.post('/api/auth/login', async (req, res) => {
  const { email, password } = req.body;

  if (!email || !password) {
    return res.status(400).json({ success: false, message: 'Email y contraseña son requeridos' });
  }

  try {
    const result = await pool.query(
      'SELECT id, name, email, password, role FROM users WHERE LOWER(email) = LOWER($1)',
      [email.trim()]
    );

    if (result.rows.length === 0) {
      return res.status(401).json({ success: false, message: 'Usuario no encontrado' });
    }

    const user = result.rows[0];

    // Verificación de contraseña usando bcrypt con soporte seguro
    let isValidPassword = false;

    if (user.password.startsWith('$2a$') || user.password.startsWith('$2b$')) {
      isValidPassword = await bcrypt.compare(password, user.password);
    } else {
      // Fallback seguro de desarrollo si la clave original aún no tenía hash
      isValidPassword = (user.password === password);
    }

    if (!isValidPassword) {
      return res.status(401).json({ success: false, message: 'Contraseña incorrecta' });
    }

    // Retornamos información de usuario sin exponer contraseñas ni tokens
    return res.json({
      success: true,
      message: 'Inicio de sesión exitoso',
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        role: user.role
      }
    });
  } catch (error) {
    console.error('[Error in /api/auth/login]', error);
    res.status(500).json({ success: false, message: 'Error interno en el servidor' });
  }
});

// 3. Obtener todo el catálogo de productos
app.get('/api/products', async (req, res) => {
  try {
    const result = await pool.query('SELECT * FROM products ORDER BY name ASC');
    const products = result.rows.map(row => {
      const price = parseFloat(row.price);
      const discount = parseInt(row.discount) || 0;
      const finalPrice = price * (1 - discount / 100);

      return {
        id: row.id,
        name: row.name,
        category: row.category,
        price: price,
        discount: discount,
        description: row.description,
        inStock: row.in_stock,
        finalPrice: finalPrice
      };
    });

    res.json(products);
  } catch (error) {
    console.error('[Error in /api/products]', error);
    res.status(500).json({ success: false, message: 'Error al consultar catálogo' });
  }
});

// 4. Buscar un producto por ID de etiqueta QR (ej: CREATINA)
app.get('/api/products/:id', async (req, res) => {
  const productId = req.params.id;

  try {
    const result = await pool.query(
      'SELECT * FROM products WHERE UPPER(id) = UPPER($1)',
      [productId.trim()]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Producto no encontrado' });
    }

    const row = result.rows[0];
    const price = parseFloat(row.price);
    const discount = parseInt(row.discount) || 0;
    const finalPrice = price * (1 - discount / 100);

    res.json({
      id: row.id,
      name: row.name,
      category: row.category,
      price: price,
      discount: discount,
      description: row.description,
      inStock: row.in_stock,
      finalPrice: finalPrice
    });
  } catch (error) {
    console.error('[Error in /api/products/:id]', error);
    res.status(500).json({ success: false, message: 'Error al consultar producto' });
  }
});

// 5. Registrar un nuevo pedido con Recálculo Servidor (DEF-02), HTTP 201 (DEF-03) e Idempotencia (DEF-05)
app.post('/api/orders', async (req, res) => {
  const { userId, userEmail, items } = req.body;
  const idempotencyKey = req.headers['x-idempotency-key'] || req.headers['idempotency-key'] || req.body.idempotencyKey;

  if (!items || !Array.isArray(items) || items.length === 0) {
    return res.status(400).json({ success: false, message: 'El pedido debe contener al menos un producto' });
  }

  const client = await pool.connect();

  try {
    // 5.1 Verificación de Idempotencia: ¿Ya se procesó este pedido en la red?
    if (idempotencyKey) {
      const existingOrder = await client.query(
        'SELECT id, total_amount FROM orders WHERE idempotency_key = $1',
        [idempotencyKey.trim()]
      );
      if (existingOrder.rows.length > 0) {
        console.log(`[Idempotencia] Pedido duplicado evitado para la llave "${idempotencyKey}"`);
        return res.status(200).json({
          success: true,
          message: 'Pedido recuperado de caché (Idempotente)',
          orderId: existingOrder.rows[0].id,
          totalAmount: parseFloat(existingOrder.rows[0].total_amount),
          isDuplicate: true
        });
      }
    }

    await client.query('BEGIN');

    // 5.2 Recálculo de Precios en Servidor (Anti-Fraude DEF-02)
    let calculatedTotal = 0.0;
    const verifiedItems = [];

    for (const item of items) {
      const prodRes = await client.query('SELECT id, name, price, discount FROM products WHERE id = $1', [item.productId]);
      if (prodRes.rows.length === 0) {
        await client.query('ROLLBACK');
        return res.status(400).json({ success: false, message: `El producto "${item.productId}" no existe en el catálogo` });
      }

      const prod = prodRes.rows[0];
      const basePrice = parseFloat(prod.price);
      const discount = parseInt(prod.discount) || 0;
      const officialUnitPrice = basePrice * (1 - discount / 100);
      const qty = parseInt(item.quantity) || 1;

      calculatedTotal += officialUnitPrice * qty;
      verifiedItems.push({
        productId: prod.id,
        productName: prod.name,
        unitPrice: officialUnitPrice,
        quantity: qty
      });
    }

    // 5.3 Inserción en tabla orders
    const orderRes = await client.query(
      `INSERT INTO orders (user_id, user_email, total_amount, status, idempotency_key)
       VALUES ($1, $2, $3, $4, $5) RETURNING id`,
      [userId || null, userEmail || 'invitado@valkiric.com', calculatedTotal, 'COMPLETED', idempotencyKey || null]
    );

    const orderId = orderRes.rows[0].id;

    // 5.4 Inserción en tabla order_items
    for (const item of verifiedItems) {
      await client.query(
        `INSERT INTO order_items (order_id, product_id, product_name, unit_price, quantity)
         VALUES ($1, $2, $3, $4, $5)`,
        [orderId, item.productId, item.productName, item.unitPrice, item.quantity]
      );
    }

    await client.query('COMMIT');

    console.log(`[Order Created] Order #${orderId} registrada con éxito. Total Recalculado: $${calculatedTotal.toFixed(2)} MXN`);

    // Retorno semántico HTTP 201 Created (DEF-03)
    return res.status(201).json({
      success: true,
      message: 'Pedido guardado con éxito en PostgreSQL',
      orderId: orderId,
      totalAmount: calculatedTotal
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error('[Error in /api/orders]', error);
    res.status(500).json({ success: false, message: 'Error al registrar pedido en PostgreSQL' });
  } finally {
    client.release();
  }
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`====================================================`);
  console.log(`Servidor Valkiric Backend (Asegurado) puerto ${PORT}`);
  console.log(`API accesible en http://localhost:${PORT}/api`);
  console.log(`====================================================`);
});
