# Valkiric Mobile E-Commerce (PWA & Mobile)

**Valkiric Mobile** es una plataforma tecnológica de comercio electrónico multiplataforma (PWA y Android) enfocada en el sector deportivo (suplementación nutricional y equipamiento fitness). El sistema conecta la experiencia de compra digital con la interacción en sucursales físicas mediante el escaneo óptico de hardware con cámara para etiquetas de código QR (`VK-PROD-...`).

---

## ⚡ Características Principales

- **Multiplataforma (PWA & Mobile):** Ejecutable en navegadores web (Chrome, Edge, Safari) como PWA instalable (*Standalone*) y compilable como aplicación nativa Android (.APK).
- **Escáner Óptico QR con Retroalimentación Híbrida:** Decodificación en tiempo real de etiquetas físicas (`VK-PROD-[ID]`) con respuesta háptica (vibración), tono sonoro nativo de Android y alerta visual en pantalla.
- **Control de Inventario y Contador de Cantidad:** Visualización de unidades disponibles en stock (`Stock: X unidades`), selector de cantidad `[-] qty [+]` y validación estricta para no exceder el inventario disponible.
- **Panel de Administración Completo:**
  - Modales para editar precio, descuento %, descripción, estado (*En Stock* / *Agotado*) e inventario.
  - Generador de Códigos QR oficiales escaneables (`VK-PROD-[ID]`) proyectables en pantalla.
- **Ticket / Comprobante de Compra en Sucursal:** Generación de recibo de checkout con Folio registrado en PostgreSQL (`VK-ORDER-[ID]`) y su correspondiente código QR de recogida.
- **Backend REST API Seguro & Idempotente:**
  - Autenticación con contraseñas encriptadas mediante `bcrypt` (10 rondas de sal).
  - Recálculo obligatorio de precios en el servidor (protección anti-fraude).
  - Cabecera `X-Idempotency-Key` para evitar cobros dobles por inestabilidad de red.
  - Descuento automático de inventario en PostgreSQL al completar la compra.

---

## 🛠️ Arquitectura del Sistema (3 Capas Desacopladas)

1. **Frontend (Flutter PWA & Android):** Desarrollado en Dart con diseño Cyberpunk Neobrutalista (`#121214` / `#C5A059`), Service Worker para soporte offline estático, controladores asíncronos y gestión de sesión con `SharedPreferences`.
2. **Backend API REST (Node.js / Express):** API HTTP expuesta en el puerto `3000` con soporte para despliegue Serverless en Vercel / Render y conectividad SSL.
3. **Persistencia (PostgreSQL `valkiric_db` / Supabase):** Base de datos relacional con esquema DDL, transacciones ACID `BEGIN/COMMIT/ROLLBACK` e índices secundarios (`idx_orders_user_id`).

---

## 🚀 Guía de Instalación y Ejecución Local

### 1. Requisitos Previos
- Flutter SDK (v3.12+)
- Node.js (v20+)
- PostgreSQL (v14+)

### 2. Configurar Base de Datos y Backend API
```bash
cd backend
npm install
npm run setup-db
npm start
```

### 3. Ejecutar la Aplicación Frontend
```bash
# Para ejecutar en el navegador (PWA / Web):
flutter run -d chrome

# Para compilar la PWA estática:
flutter build web

# Para compilar la APK de Android:
flutter build apk --debug
```

---

## 🔐 Credenciales de Prueba por Defecto

| Rol | Correo Electrónico | Contraseña |
| :--- | :--- | :--- |
| **Administrador** | `admin@gmail.com` | `admin123` |
| **Cliente** | `cliente@gmail.com` | `cliente123` |

---

## 📄 Licencia
Proyecto desarrollado para la asignatura de Desarrollo Móvil Integral.
