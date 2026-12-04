# Validación técnica

## Verificado durante la consolidación

- Estructura modular del backend Node/Express/TypeScript.
- Contratos y rutas REST alineados con el modelo relacional de 22 tablas.
- Flujo de estados de pedidos y reservas alineado con las reglas de negocio.
- Autorización por roles CLIENTE, MOTORIZADO, SUPERVISOR y CEO.
- Cocina implementada como módulo del supervisor, no como rol adicional.
- Código de entrega almacenado mediante hash y derivación segura para el cliente.
- Reservas sin mesa física, con duración de 60 min, tolerancia de 10 min y buffer de 30 min.
- Protección transaccional frente a sobreventa de cupos de reserva.
- Asignación de lotes, orden de entrega, inicio de ruta, GPS y confirmación de entrega.
- Direcciones guardadas y selección de sede por proximidad.
- Pagos mediante adaptador desacoplado del proveedor.
- OTP mediante adaptador desacoplado del proveedor.
- Calificaciones, incidencias y dashboards.
- Migraciones versionadas, seed y smoke test end-to-end.
- Frontend Flutter alineado con los flujos de la API y la estética de los mockups.
- Revisión estática de delimitadores/estructura de archivos Dart.

## Validaciones que deben ejecutarse en un entorno con dependencias instaladas

Este entorno de trabajo no dispone de Flutter y no pudo descargar dependencias npm desde Internet. Antes de publicar, ejecutar en una PC de desarrollo:

### Backend

```bash
cd backend
npm install
npm run check
npm run build
npm run db:migrate
npm run seed
npm run dev
```

En otra terminal:

```bash
cd backend
npm run smoke
```

### Flutter

```bash
cd frontend
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
```

## Producción

Para una pasarela de pagos y OTP reales se requieren las credenciales del proveedor elegido. El proyecto ya encapsula ambos detrás de adaptadores para que configurar el proveedor no obligue a cambiar el dominio ni la base de datos.
