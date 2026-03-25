import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart'; // GANTI: dari google_maps_flutter ke latlong2

class AppConstants {
  // Koordinat pusat Gunung Slamet — LatLng dari latlong2 (bukan google_maps_flutter)
  static const LatLng pusatSlamet = LatLng(-7.2425, 109.2083);
  static const double defaultZoom = 12.0;

  // URL tile OpenStreetMap (gratis, tidak perlu API key)
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  // Alternatif tile lain yang bisa dipakai:
  // OpenTopoMap (cocok untuk peta lereng gunung):
  // 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png'
  // CartoDB Positron (bersih, minimalis):
  // 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png'

  // Warna status longsor
  static const Map<String, Color> statusColor = {
    'Aktif': Colors.red,
    'Tidak Aktif': Colors.orange,
    'Pantau': Colors.yellow,
    'Aman': Colors.green,
  };

  // Warna zona rawan
  static const Map<String, Color> zonaColor = {
    'Tinggi': Color(0xAAFF0000),
    'Sedang': Color(0xAAFF8800),
    'Rendah': Color(0xAAFFFF00),
  };

  // Status longsor options
  static const List<String> statusOptions = [
    'Aktif',
    'Tidak Aktif',
    'Pantau',
    'Aman',
  ];

  // App Theme Colors
  static const Color primaryGreen = Color(0xFF53005B);
  static const Color accentOrange = Color(0xFFFDB026);
  static const Color backgroundLight = Color(0xFFF1F8E9);

  // Notifikasi radius (meter)
  static const double notifikasiRadius = 1000.0;

  // Firebase collections
  static const String collectionLongsor = 'longsor';
  static const String collectionZonaRawan = 'zona_rawan';
}
