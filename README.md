# Astrit Restaurant App (Flutter)

## Descripción del Proyecto
Aplicación móvil multiplataforma desarrollada en Flutter para la gestión y experiencia de pedidos de un restaurante. Conecta la autenticación de usuarios mediante Firebase (correo/contraseña y Google Sign-In) con una API RESTful en Spring Boot respaldada por PostgreSQL e imágenes alojadas en Supabase Storage.

La interfaz adapta dinámicamente sus vistas, permisos y acciones según el rol del usuario autenticado (`ADMIN` o `CLIENTE`), integrando animaciones vectoriales interactivas con **Rive** y **Lottie** y una estética editorial cálida.

## Tecnologías y Paquetes Principales

![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)
![Dart](https://img.shields.io/badge/dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/firebase-%23039BE5.svg?style=for-the-badge&logo=firebase)
![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)
![Rive](https://img.shields.io/badge/Rive-000000?style=for-the-badge&logo=rive&logoColor=white)

* **Autenticación:** `firebase_core`, `firebase_auth`, `google_sign_in`
* **Comunicación HTTP y Variables de Entorno:** `http`, `flutter_dotenv`
* **Animaciones Vectoriales:** `rive` (personaje interactivo en Login y tarjeta de pago en Canasta) y `lottie` (animación de pedido en el catálogo)
* **Arquitectura y Estado:** Servicios singleton reactivos (`SessionService`, `CartService`) y cliente HTTP centralizado (`ApiClient`)

## Funcionalidades Principales

### 1. Autenticación Dual y Gestión de Roles
* **Inicio de sesión y registro** con correo electrónico/contraseña y acceso rápido con **Google Sign-In**.
* **Personaje interactivo en Rive (`login-bear-animation.riv`):** Reacciona en tiempo real cuando el usuario escribe su correo, cubre sus ojos al escribir la contraseña y celebra o muestra error según el resultado del inicio de sesión.
* **Detección automática de perfil (`ADMIN` vs `CLIENTE`):** Diferencia cuentas administrativas de clientes regulares para habilitar controles específicos en la interfaz.

### 2. Catálogo de Platillos (`ProductsScreen`)
* **Búsqueda en tiempo real y filtrado por categorías** (*Todos*, *Entradas y Botanas*, *Sopas y Caldos*, *Tacos*, *Platos Fuertes*, *Bebidas*, *Postres*).
* **Vista de detalle del platillo:** Al tocar cualquier tarjeta se despliega un modal con la fotografía completa sin recortes, descripción, precio, estado y acción directa.
* **Control de disponibilidad:** Los platillos agotados (`available: false`) permanecen visibles con la etiqueta **Agotado** y su botón de compra deshabilitado para clientes.
* **Panel CRUD para Administrador:** Permite crear nuevos platillos, editar nombre, precio, categoría, URL de imagen (Supabase) o alternar su estado entre *Disponible* y *Agotado*, y eliminar registros con confirmación.

### 3. Canasta de Compras y Disponibilidad de Mesas (`CartBottomSheet`)
* Control de cantidades (`+` / `-`), cálculo automático de subtotal y total, y vaciado de canasta.
* **Selector inteligente de mesas:** Consulta la disponibilidad en tiempo real; muestra las mesas ocupadas como deshabilitadas (`Ocupada`) y marca automáticamente la mesa seleccionada como ocupada al confirmar el pedido.
* **Métodos de pago:** Soporte para *Efectivo* (`E`) y *Tarjeta* (`T`) acompañado de la animación Rive `credit_card.riv`.

### 4. Historial de Pedidos y Reporte de Ventas (`PurchasesScreen`)
* **Vista Cliente:** Muestra el historial de pedidos con desglose de mesa, método de pago, cantidad de artículos y monto total calculado.
* **Vista Administrador:** Muestra el consolidado global de pedidos, métricas de ventas totales y botón para **Liberar mesa** (`PUT /tables/{id}`), devolviéndola a estado disponible.

## Estructura del Proyecto (`lib/`)

```text
lib/
├── main.dart                     # Inicialización de Firebase, dotenv y enrutamiento por sesión
├── screens/
│   ├── login_screen.dart         # Pantalla de acceso con animación Rive y validación regex
│   ├── register_screen.dart      # Registro de nuevos clientes en Firebase
│   ├── products_screen.dart      # Catálogo principal, detalle de platillo y CRUD Admin
│   └── purchases_screen.dart     # Historial de pedidos, reporte de ventas y liberación de mesas
├── services/
│   ├── api_client.dart           # Cliente REST con autenticación JWT automática y manejo de errores
│   ├── auth_service.dart         # Lógica de Firebase Auth y Google Sign-In
│   ├── cart_service.dart         # Gestión reactiva de artículos en la canasta
│   └── session_service.dart      # Estado de sesión y resolución de rol ADMIN / CLIENTE
└── widgets/
    ├── cart_bottom_sheet.dart    # Modal de checkout con selección de mesa y pago
    └── error_view.dart           # Componente unificado de estados vacíos y errores de red