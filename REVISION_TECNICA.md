# Revisión técnica final

El proyecto fue alineado con el modelo relacional aprobado para Kiko's y con los mockups entregados por el equipo.

## Decisiones definitivas

- Persistencia relacional en MySQL (Railway); Firebase no forma parte de la arquitectura.
- API REST Node.js + Express + TypeScript como única puerta de acceso a datos.
- Flutter consume la API; nunca conecta directamente con MySQL.
- Roles persistidos: CLIENTE, MOTORIZADO, SUPERVISOR y CEO.
- Cocina funciona como módulo operativo del supervisor, sin crear un rol adicional.
- No existen mesas numeradas en reservas; se administran cupos por sede y horario.

## Funcionalidad cubierta

- Registro/recuperación con OTP seguro.
- Login centralizado y autorización por rol/sede.
- Direcciones guardadas y geolocalización de sede más cercana.
- Catálogo, carrito, pedido y pago previo.
- Aprobación/rechazo, cocina y reubicación de pedidos.
- Código seguro de entrega.
- Lotes, orden de paradas, GPS y confirmación de entrega.
- Reservas con 60 min + 10 min tolerancia + 30 min margen y control concurrente de cupos.
- Reubicación de reservas.
- Calificaciones e incidencias.
- Dashboards supervisor/CEO y KPI de riders.
- Migraciones, seed y smoke test end-to-end.

## Integraciones externas

OTP y pagos están encapsulados detrás de adaptadores definitivos. Para operar con proveedores reales únicamente faltan credenciales/contratos externos; no es necesario cambiar el modelo de datos ni los casos de uso.
