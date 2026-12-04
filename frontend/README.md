# Pollería Kiko's — Flutter

Aplicación Android del sistema de delivery y reservas de Pollería Kiko's.

La app consume exclusivamente la API REST del proyecto; no se conecta directamente a MySQL ni usa Firebase.

## Ejecutar localmente

```bash
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
```

En un celular físico reemplaza `10.0.2.2` por la IP local de la PC que ejecuta el backend.

## Producción

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://TU-BACKEND.up.railway.app/api
```

La arquitectura y los flujos están documentados en `../docs/ARQUITECTURA.md` y `../PUESTA_EN_MARCHA.md`.
