import 'package:geolocator/geolocator.dart';

class LocationService {
  static Future<bool> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.deniedForever) return false;
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  static Future<Position> current() async {
    if (!await ensurePermission()) throw Exception('Activa la ubicación para continuar');
    return Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
  }

  static Stream<Position> stream() => Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 20,
          intervalDuration: Duration(seconds: 15),
          foregroundNotificationConfig: ForegroundNotificationConfig(
            notificationTitle: "Kiko's Delivery",
            notificationText: 'Compartiendo ubicación durante la ruta',
            enableWakeLock: true,
          ),
        ),
      );
}
