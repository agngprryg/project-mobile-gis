import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart'; // GANTI
import 'package:latlong2/latlong.dart';         // GANTI
import '../models/longsor_model.dart';
import '../utils/constants.dart';

class MapMarkerHelper {
  /// GANTI: flutter_map menggunakan List<Marker> bukan Set<Marker>
  /// Marker di flutter_map memakai widget `child:` bukan BitmapDescriptor
  static List<Marker> buildMarkers({
    required List<LongsorModel> longsorList,
    required void Function(LongsorModel) onTap,
  }) {
    return longsorList.map((longsor) {
      final color = AppConstants.statusColor[longsor.status] ?? Colors.grey;
      return Marker(
        point: LatLng(longsor.latitude, longsor.longitude), // GANTI: point bukan position
        width: 40,
        height: 40,
        child: GestureDetector(                             // GANTI: child widget bebas
          onTap: () => onTap(longsor),
          child: Tooltip(
            message: '${longsor.status} — ${longsor.deskripsi.length > 30 ? longsor.deskripsi.substring(0, 30) + '...' : longsor.deskripsi}',
            child: Icon(
              Icons.location_on,
              color: color,
              size: 36,
              shadows: const [Shadow(color: Colors.black26, blurRadius: 4)],
            ),
          ),
        ),
      );
    }).toList();
  }

  /// Marker posisi user (biru)
  static Marker buildUserMarker(LatLng position) {
    return Marker(
      point: position,
      width: 44,
      height: 44,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.2),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.blue, width: 2),
        ),
        child: const Icon(Icons.my_location, color: Colors.blue, size: 22),
      ),
    );
  }

  /// GANTI: flutter_map pakai List<Polygon> bukan Set<Polygon>
  /// Polygon ada di flutter_map langsung (bukan google_maps_flutter)
  static List<Polygon> buildZonaPolygons(List<ZonaRawanModel> zonaList) {
    return zonaList.map<Polygon>((zona) {
      final points = zona.polygon
          .map((p) => LatLng(p['lat']!, p['lng']!))
          .toList();

      final color = AppConstants.zonaColor[zona.tingkatResiko] ??
          const Color(0x55888888);

      return Polygon(
        points: points,
        color: color,
        borderColor: color.withOpacity(1.0),
        borderStrokeWidth: 2.0,
      );
    }).toList();
  }
}

// Widget StatusChip — tidak berubah
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = AppConstants.statusColor[status] ?? Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}