# API REST Kiko's

Base: `/api`

Todas las rutas privadas usan `Authorization: Bearer <token>`.

## Salud
- `GET /health`

## Autenticación
- `POST /auth/login`
- `GET /auth/perfil`
- `POST /auth/registro/codigo`
- `POST /auth/registro/verificar`
- `POST /auth/registro/completar`
- `POST /auth/recuperacion/codigo`
- `POST /auth/recuperacion/verificar`
- `POST /auth/recuperacion/restablecer`

## Direcciones del cliente
- `GET /direcciones`
- `POST /direcciones`
- `PATCH /direcciones/:id/predeterminada`

## Sedes
- `GET /sedes`
- `GET /sedes/cercanas?latitud=...&longitud=...`

## Productos
- `GET /productos`
- Filtros: `?categoria=Pollos&buscar=pollo`

## Pedidos
- `GET /pedidos`
- `POST /pedidos` — CLIENTE
- `PATCH /pedidos/:id/estado` — CLIENTE/SUPERVISOR según transición
- `GET /pedidos/:id/codigo-entrega` — CLIENTE propietario
- `GET /pedidos/:id/reubicaciones`
- `PATCH /pedidos/:id/reubicaciones/:reubicacionId` — CLIENTE

Estados:
`PENDIENTE`, `APROBADO`, `EN_PREPARACION`, `LISTO_PARA_ENTREGA`, `ASIGNADO`, `EN_RUTA`, `ENTREGADO`, `RECHAZADO`, `CANCELADO`.

Ejemplo con dirección guardada:
```json
{
  "direccionId": 1,
  "items": [{ "productId": 1, "cantidad": 2 }]
}
```

## Pagos
- `POST /pagos/:pedidoId` — CLIENTE
- `GET /pagos/:pedidoId`
- `POST /pagos/callback` — webhook del proveedor

## Reservas
- `GET /reservas`
- `GET /reservas/disponibilidad?sedeId=1&fecha=2026-11-10`
- `POST /reservas` — CLIENTE
- `PATCH /reservas/:id/estado`
- `POST /reservas/:id/reubicaciones` — SUPERVISOR
- `GET /reservas/:id/reubicaciones`
- `PATCH /reservas/:id/reubicaciones/:reubicacionId` — CLIENTE

Estados:
`RESERVADA`, `EN_MESA`, `FINALIZADA`, `CANCELADA`, `NO_ASISTIO`.

## Delivery
- `GET /delivery/lotes`
- `POST /delivery/lotes` — SUPERVISOR
- `POST /delivery/lotes/:id/iniciar` — MOTORIZADO
- `POST /delivery/lotes/:id/ubicaciones` — MOTORIZADO
- `GET /delivery/lotes/:id/ubicacion`
- `POST /delivery/pedidos/:id/confirmar` — MOTORIZADO

## Feedback
- `POST /feedback/pedidos/:id/calificacion` — CLIENTE
- `POST /feedback/incidencias`
- `GET /feedback/incidencias`
- `PATCH /feedback/incidencias/:id` — SUPERVISOR/CEO

## Dashboard
- `GET /dashboard` — SUPERVISOR/CEO

Devuelve resumen, pedidos/reservas por estado, tendencia de ventas, rendimiento de motorizados y, para CEO, comparativo por sede.

## Personal
- `GET /usuarios/motorizados` — SUPERVISOR/CEO
