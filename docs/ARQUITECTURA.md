# Arquitectura de la solución

## Capas

1. **Presentación:** Flutter para Android.
2. **Aplicación:** API REST Node.js + Express + TypeScript.
3. **Datos:** MySQL relacional desplegado en Railway.

```text
Flutter -> HTTPS/JSON -> API REST -> MySQL
```

Flutter nunca se conecta directamente a MySQL. El backend centraliza autenticación, autorización, reglas de negocio, transacciones e integraciones externas.

## Fuente de verdad

El modelo relacional de 22 tablas es la fuente de verdad. Las migraciones viven en `backend/database/migrations/` y `backend/database/schema.sql` conserva el esquema completo de referencia.

## Roles

- CLIENTE
- MOTORIZADO
- SUPERVISOR
- CEO

**Cocina no es un rol adicional:** es un módulo operativo disponible al supervisor.

## Módulos backend

- `auth`: login, OTP de registro y recuperación.
- `addresses`: direcciones guardadas del cliente.
- `sedes`: sedes activas y selección por proximidad.
- `products`: catálogo.
- `orders`: pedidos, estados, reubicaciones y código de entrega.
- `payments`: intentos y confirmación de pago mediante adaptador de pasarela.
- `reservations`: disponibilidad, reservas, tolerancia, margen y reubicación.
- `delivery`: lotes, orden de entrega, GPS y confirmación con código.
- `feedback`: calificaciones e incidencias.
- `dashboard`: KPI de sede, CEO y motorizados.
- `users`: consultas operativas de empleados/motorizados.

## Reglas estructurales

- Un pedido pertenece a una sede y a una dirección del cliente.
- Un pedido solo puede aprobarse si tiene un pago aprobado.
- La asignación de rider coloca el pedido en `ASIGNADO`; el rider inicia la ruta y recién pasa a `EN_RUTA`.
- El código de entrega no se guarda en texto plano.
- Los lotes ordenan las paradas por proximidad desde la sede.
- Cada reserva dura 60 minutos, con 10 minutos de tolerancia y 30 minutos de margen antes del siguiente turno.
- Una sede admite como máximo su `limite_reservas_por_turno`; la reserva se protege transaccionalmente contra concurrencia.
- No se asignan números de mesa.
- Supervisores solo operan su sede; CEO consulta el conjunto de sedes.
