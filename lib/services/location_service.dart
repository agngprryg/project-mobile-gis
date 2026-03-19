import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart'; // GANTI: dari google_maps_flutter ke latlong2

class LocationService extends ChangeNotifier {
  Position? _currentPosition;
  bool _isLoading = false;
  String _errorMessage = '';

  Position? get currentPosition => _currentPosition;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  // GANTI: return LatLng dari latlong2 (constructor sama: LatLng(lat, lng))
  LatLng? get currentLatLng => _currentPosition != null
      ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
      : null;

  Future<bool> checkAndRequestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _errorMessage = 'Layanan lokasi tidak aktif. Aktifkan GPS.';
      notifyListeners();
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _errorMessage = 'Izin lokasi ditolak.';
        notifyListeners();
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _errorMessage = 'Izin lokasi ditolak permanen. Buka Pengaturan.';
      notifyListeners();
      return false;
    }

    return true;
  }

  Future<void> getCurrentLocation() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    final hasPermission = await checkAndRequestPermission();
    if (!hasPermission) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      _errorMessage = 'Gagal mendapatkan lokasi: $e';
      debugPrint(_errorMessage);
    }

    _isLoading = false;
    notifyListeners();
  }

  // Hitung jarak — tetap pakai Geolocator (tidak berubah)
  double hitungJarak(double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  bool isInZonaRawan(double zonaLat, double zonaLng, {double radius = 500}) {
    if (_currentPosition == null) return false;
    final jarak = hitungJarak(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      zonaLat,
      zonaLng,
    );
    return jarak <= radius;
  }
}