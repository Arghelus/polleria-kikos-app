# Pollería Kiko's

Aplicación móvil para pedidos delivery y reservas de Pollerías Kiko's.

## Arquitectura definitiva

```text
Flutter (Android)
        │ HTTPS / JSON
        ▼
Node.js + Express + TypeScript
        │ mysql2
        ▼
MySQL (Railway)
```

La aplicación **no usa Firebase**. El modelo relacional aprobado se mantiene como fuente de verdad.

## Módulos implementados

- Registro por teléfono con OTP y recuperación de contraseña.
- Login centralizado por teléfono/DNI y control por roles.
- Roles: CLIENTE, MOTORIZADO, SUPERVISOR y CEO.
- Direcciones guardadas y selección automática de sede por geolocalización.
- Catálogo y carrito.
- Pedidos con pago previo, aprobación/rechazo, cocina, reubicación y seguimiento de estados.
- Código de entrega de 6 caracteres protegido por hash y máximo de intentos.
- Lotes de entrega, asignación de motorizado y orden de paradas por cercanía.
- GPS del motorizado y seguimiento para el cliente.
- Reservas por sede y horario: 1 hora, 10 min de tolerancia y 30 min de margen operativo.
- Prevención transaccional de sobre-reserva concurrente.
- Reubicación de reservas.
- Calificaciones e incidencias.
- Dashboard por sede para supervisor y dashboard comparativo para CEO.
- KPIs: ventas, pedidos, ticket promedio, CSAT, tiempos de preparación/delivery, reservas/no-show y desempeño de riders.
- Migraciones versionadas, datos iniciales y smoke test end-to-end.

## Carpetas

- `backend/`: API REST y acceso a MySQL.
- `frontend/`: app Flutter.
- `backend/database/migrations/`: cambios versionados de base de datos.
- `backend/database/schema.sql`: referencia completa del esquema.
- `docs/API.md`: endpoints principales.
- `PUESTA_EN_MARCHA.md`: instrucciones exactas para instalar, probar y desplegar.

## Integraciones externas

La arquitectura de OTP y pagos ya está desacoplada del resto del sistema mediante adaptadores. Para una operación real deben configurarse las credenciales del proveedor elegido de SMS/WhatsApp y de la pasarela de pagos. En desarrollo se pueden activar `OTP_DEV_MODE` y `PAYMENT_DEV_MODE` sin cambiar el código de negocio.
