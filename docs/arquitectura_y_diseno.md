# Documento de Arquitectura, Diseño UI/UX y Funcionamiento Técnico
## Valkiric Mobile App

---

## 1. Análisis de Navegación e Interfaz (UI/UX)

### **A. Tipo de Navegación**
La aplicación utiliza **Navegación Imperativa Basada en Pila (`Stack-Based Navigation` / `Navigator 1.0` de Flutter)**:

- **Estructura LIFO (Last-In, First-Out):** Las pantallas se apilan jerárquicamente mediante `Navigator.push`, `Navigator.pushReplacement` y `Navigator.pop`.
- **Patrón de Flujo:**
  1. **Guardián de Autenticación (Raíz):** Al iniciar la app, evalúa la existencia de una sesión previa activa. Si no existe, presenta `LoginScreen`. Al autenticarse con éxito, reemplaza la pila (`pushReplacement`) por `HomeScreen` para evitar regresar al login al presionar el botón de retroceso.
  2. **Navegación Jerárquica:** Desde `HomeScreen` se puede navegar en profundidad hacia `ProductDetailScreen` o la terminal de escaneo `ScannerScreen`, manteniendo navegación de retorno estándar en el AppBar.
  3. **Navegación Modal:** La pantalla de carrito/pedido (`CartScreen`) y la ventana de configuración de servidor se superponen como vistas modales sobre el flujo principal.

---

### **B. Tipo de Interfaz (Estilo Visual UI/UX)**
La aplicación implementa un estilo de **Interfaz Neutra Neobrutalista Cyberpunk** con principios del **Diseño Americano de Comercio Electrónico**:

- **Interfaz Neutra / Neobrutalista Cyberpunk:**
  - Paleta de colores sobria, oscura e industrial: fondo `#121214`, contenedores en `#1E1E24` y acentos en dorado metálico `#C5A059`.
  - Alto contraste tipográfico y cajas con bordes bien definidos (`Border.all`), optimizadas para baja fatiga visual y lectura rápida.
- **Principios de E-Commerce Americano:**
  - **Priorización de conversión y acciones directas:** Botón flotante extendido e imposible de ignorar (`FloatingActionButton.extended`) centrado en el tercio inferior para la lectura física de etiquetas.
  - **Feed continuo y búsqueda reactiva:** Campo de búsqueda en vivo con filtrado instantáneo y gesto de actualización (`Pull-to-Refresh`).

---

## 2. Arquitectura del Proyecto

El proyecto está construido bajo una arquitectura cliente-servidor orientada a servicios, desacoplando la interfaz móvil del motor de persistencia de datos:

```
valkiric_mobile/
├── lib/                             # APLICACIÓN MÓVIL (FLUTTER)
│   ├── config/
│   │   └── api_config.dart          # Configuración dinámica de la URL base
│   ├── models/
│   │   ├── product.dart             # Modelo de dominio de Producto
│   │   └── user.dart                # Modelo de dominio de Usuario y Sesión
│   ├── screens/
│   │   ├── login_screen.dart        # Vista de inicio de sesión
│   │   ├── home_screen.dart         # Vista principal, catálogo e información de usuario
│   │   ├── product_detail_screen.dart # Vista detallada y agregar al pedido
│   │   ├── cart_screen.dart         # Vista de pedido y checkout
│   │   └── scanner_screen.dart      # Escáner óptico de código QR con hardware de cámara
│   ├── services/
│   │   ├── api_service.dart         # Cliente de red HTTP REST
│   │   ├── auth_service.dart        # Servicio de autenticación y almacenamiento local
│   │   ├── product_service.dart     # Servicio de catálogo y búsqueda
│   │   └── cart_service.dart        # Servicio de gestión de pedidos en memoria/BD
│   └── main.dart                    # Punto de entrada y guardián de sesión
│
└── backend/                         # SERVIDOR DE API REST Y BASE DE DATOS
    ├── server.js                    # Servidor API Express.js
    ├── db.js                        # Pool de conexiones a PostgreSQL
    ├── setup_db.js                  # Script de inicialización automatizada de la BD
    └── schema.sql                   # Esquema DDL en SQL (compatible con pgAdmin)
```

---

## 3. Diagrama de Flujo del Usuario

```mermaid
graph TD
    A[Inicio App - main.dart] --> B{¿Existe Sesión Guardada?}
    B -- No --> C[LoginScreen]
    C -->|POST /api/auth/login| D[Guarda Sesión en SharedPreferences]
    B -- Sí --> E[HomeScreen]
    D --> E
    E -->|GET /api/products| F[Carga Catálogo Dinámico de PostgreSQL]
    E -->|Búsqueda Interactiva| G[Filtrado Reactivo]
    E -->|Escanear Etiquetas| H[ScannerScreen - Cámara]
    H -->|VK-PROD-...| I[ProductDetailScreen]
    I -->|Agregar al Pedido| J[CartService - Almacenamiento Local]
    E -->|Ver Pedido| K[CartScreen]
    K -->|Finalizar Compra| L[POST /api/orders a PostgreSQL]
```

---

## 4. Descripción de Clases y Módulos Clave

### **A. Servicios y Controladores**
1. **`AuthService` (`lib/services/auth_service.dart`):**
   - Administra el estado global de la sesión.
   - Utiliza `SharedPreferences` para recordar al usuario logueado entre reinicios de la aplicación.
2. **`ApiService` (`lib/services/api_service.dart`):**
   - Encargado de realizar peticiones HTTP REST (`POST /api/auth/login`, `GET /api/products`, `POST /api/orders`) hacia el backend Node.js.
3. **`ProductService` (`lib/services/product_service.dart`):**
   - Mantiene el catálogo en memoria y sincroniza los datos devueltos por PostgreSQL. Implementa la lógica de filtrado por coincidencia de texto.
4. **`CartService` (`lib/services/cart_service.dart`):**
   - Gestiona los ítems seleccionados, cantidades, totales y procesa la transacción de la orden.

### **B. Backend y Base de Datos**
1. **`server.js` (`backend/server.js`):**
   - Servidor Express que expone la API REST en el puerto `3000`. Maneja transacciones SQL compuestas (`BEGIN` / `COMMIT` / `ROLLBACK`).
2. **`schema.sql` (`backend/schema.sql`):**
   - Define las tablas relacionales: `users`, `products`, `orders` y `order_items`.

---

## 5. Herramientas y Tecnologías Utilizadas

| Componente | Tecnología / Librería | Función Principal |
| :--- | :--- | :--- |
| **Framework Móvil** | Flutter 3.12 (Dart) | Renderizado multiplataforma y lógica de UI |
| **Servidor API** | Node.js (v20) + Express.js | Backend REST API e intermediario de BD |
| **Base de Datos** | PostgreSQL v18 | Persistencia de usuarios, catálogo y compras |
| **Cliente de BD** | `pg` (node-postgres) | Pool de conexiones a PostgreSQL |
| **Lector Óptico** | `mobile_scanner` | Captura y decodificación de códigos QR con la cámara |
| **Persistencia Local** | `shared_preferences` | Guardado de credenciales y estado del carrito offline |
| **Comunicación de Red** | `http` | Peticiones HTTP asíncronas entre Flutter y Node.js |
| **Hardware Feedback** | `HapticFeedback` | Respuesta física por vibración al escanear etiquetas |
