import 'package:geolocator/geolocator.dart';

/// طلب موقع واحد بفعل المستخدم فقط؛ لا تعقب خلفي ولا حفظ تلقائي قبل زر الحفظ.
abstract interface class CurrentLocation {
  Future<({double latitude, double longitude})> locate();
}

class DeviceCurrentLocation implements CurrentLocation {
  @override
  Future<({double latitude, double longitude})> locate() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationServiceDisabledException();
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const PermissionDeniedException('Location permission required');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return (latitude: position.latitude, longitude: position.longitude);
  }
}
