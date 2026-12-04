# Puesta en marcha — Pollería Kiko's

## 1. Requisitos

Instala:

- Node.js 22 LTS o compatible.
- Flutter estable + Android Studio/SDK.
- Git.
- Una cuenta de Railway para despliegue.
- Docker Desktop solo si quieres MySQL local; es opcional.

Comprueba:

```bash
node -v
npm -v
flutter doctor
```

## 2. Backend local con MySQL en Docker (opcional)

Desde la raíz:

```bash
docker compose up -d
cd backend
copy .env.example .env
```

En Windows PowerShell también puedes usar:

```powershell
Copy-Item .env.example .env
```

Edita `backend/.env`:

```env
NODE_ENV=development
PORT=3000
MYSQL_URL=mysql://kikos:kikos_dev@localhost:3307/kikos_db
JWT_SECRET=dev-jwt-secret-cambiar-por-32-caracteres-minimo
VERIFICATION_SECRET=dev-verification-secret-cambiar-por-32-caracteres
DELIVERY_CODE_SECRET=dev-delivery-secret-cambiar-por-32-caracteres
JWT_EXPIRES_IN=8h
RESERVATION_TOLERANCE_MINUTES=10
RESERVATION_BUFFER_MINUTES=30
DELIVERY_FEE=5
DB_TIMEZONE=-05:00
CORS_ORIGINS=*
OTP_DEV_MODE=true
PAYMENT_DEV_MODE=true
```

Instala y prepara:

```bash
npm install
npm run db:migrate
npm run seed
npm run dev
```

Comprueba en el navegador:

```text
http://localhost:3000/api/health
```

Debe devolver `ok: true` y `database: online`.

## 3. Cuentas de prueba

Después de `npm run seed`:

```text
Cliente:     999111222 / 123456
Supervisor:  70000001  / admin123
Motorizado:  70000003  / delivery123
CEO:         70000004  / ceo123
```

## 4. Smoke test automático

Con el backend encendido y `PAYMENT_DEV_MODE=true`:

```bash
npm run smoke
```

Prueba automáticamente:

- healthcheck;
- login por los cuatro perfiles;
- catálogo;
- pedido;
- pago;
- aprobación y cocina;
- creación de lote;
- inicio de ruta;
- GPS;
- código de entrega;
- entrega;
- calificación;
- reserva;
- dashboards supervisor y CEO.

El script crea datos de prueba en la BD, por eso úsalo en desarrollo/staging.

## 5. Ejecutar Flutter local

En otra terminal:

```bash
cd frontend
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
```

`10.0.2.2` funciona desde el emulador Android para acceder al localhost de Windows.

En un celular físico usa la IP local de tu PC, por ejemplo:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000/api
```

PC y celular deben estar en la misma red y el firewall debe permitir el puerto 3000.

## 6. Despliegue definitivo en Railway

### 6.1 MySQL

1. Crea un proyecto en Railway.
2. Agrega un servicio MySQL.
3. Mantén el servicio MySQL dentro del mismo proyecto que el backend.

### 6.2 Backend

Crea un servicio desde el repositorio GitHub y establece `backend` como Root Directory.

Variables mínimas:

```env
NODE_ENV=production
MYSQL_URL=<referencia a MYSQL_URL del servicio MySQL>
JWT_SECRET=<secreto aleatorio de 32+ caracteres>
VERIFICATION_SECRET=<secreto aleatorio de 32+ caracteres>
DELIVERY_CODE_SECRET=<secreto aleatorio de 32+ caracteres>
JWT_EXPIRES_IN=8h
RESERVATION_TOLERANCE_MINUTES=10
RESERVATION_BUFFER_MINUTES=30
DELIVERY_FEE=5
DB_TIMEZONE=-05:00
CORS_ORIGINS=*
OTP_DEV_MODE=true
PAYMENT_DEV_MODE=true
```

Genera secretos con Node:

```bash
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

Genera tres valores distintos.

Configuración del servicio:

```text
Root Directory: backend
Build Command: npm install && npm run build
Start Command: npm start
Pre-deploy Command: npm run db:migrate
Healthcheck Path: /api/health
```

La primera vez ejecuta manualmente en Railway:

```bash
npm run seed
```

No pongas `seed` como pre-deploy porque no se deben recrear datos demo en cada despliegue.

Genera el dominio público HTTPS del backend.

## 7. Ejecutar Flutter contra Railway

```bash
cd frontend
flutter pub get
flutter run --dart-define=API_BASE_URL=https://TU-DOMINIO.up.railway.app/api
```

APK:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://TU-DOMINIO.up.railway.app/api
```

El APK quedará normalmente en:

```text
frontend/build/app/outputs/flutter-apk/app-release.apk
```

## 8. OTP real

Mientras `OTP_DEV_MODE=true`, el código de verificación se imprime en los logs del backend y también vuelve en la respuesta de desarrollo.

Para producción configura un proveedor real mediante el adaptador de `notification.service.ts`, define sus credenciales y cambia:

```env
OTP_DEV_MODE=false
```

Las tablas, expiración, hashes, máximo de intentos y flujo de registro/recuperación ya son definitivos; cambiar de proveedor no modifica la lógica de negocio.

## 9. Pagos reales

Con `PAYMENT_DEV_MODE=true` el adaptador aprueba el pago para pruebas integrales.

La aplicación ya tiene una capa `payment.gateway.ts`. Para operar con una pasarela real configura el contrato/credenciales del proveedor y desactiva:

```env
PAYMENT_DEV_MODE=false
```

La regla de negocio permanece: un supervisor no puede aprobar un pedido hasta que exista un pago `APROBADO`.

## 10. Checklist de prueba manual

### Cliente

1. Registro por teléfono.
2. Login.
3. Elegir/agregar dirección.
4. Agregar productos y pagar.
5. Ver pedido y estado.
6. Si es rechazado, aceptar/rechazar reubicación.
7. Ver código de entrega después de aprobación.
8. Ver ubicación del rider durante `EN_RUTA`.
9. Calificar al finalizar.
10. Crear incidencia.
11. Crear/cancelar reserva y responder reubicación.

### Supervisor

1. Ver solo pedidos de su sede.
2. Aprobar/rechazar.
3. Módulo Cocina: iniciar preparación y marcar listo.
4. Seleccionar pedidos listos y crear lote.
5. Gestionar reservas.
6. Proponer reubicación de reserva.
7. Atender incidencias.
8. Revisar KPI de su sede.

### Motorizado

1. Ver sus lotes.
2. Iniciar recorrido.
3. Comprobar GPS.
4. Llamar cliente / abrir mapa.
5. Solicitar código y confirmar entrega.
6. Ver lote finalizado cuando entregue todos.

### CEO

1. Ver indicadores globales.
2. Comparar sedes.
3. Ver desempeño de motorizados.
4. Revisar incidencias generales.

## 11. Importante

- No se usa Firebase.
- No existe `mesa_1`, `mesa_2`, etc.; se trabaja con cupos por horario.
- Cocina es un módulo operativo del supervisor, no un quinto rol en la BD.
- La BD relacional de 22 tablas continúa siendo la fuente de verdad.
- Los secretos y `.env` nunca se suben al repositorio.
