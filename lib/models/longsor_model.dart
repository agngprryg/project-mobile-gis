import 'package:cloud_firestore/cloud_firestore.dart';

class LongsorModel {
  final String id;
  final double latitude;
  final double longitude;
  final String status;
  final String deskripsi;
  final Timestamp tanggal;
  final String foto;

  LongsorModel({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.status,
    required this.deskripsi,
    required this.tanggal,
    required this.foto,
  });

  factory LongsorModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LongsorModel(
      id: doc.id,
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      status: data['status'] ?? '',
      deskripsi: data['deskripsi'] ?? '',
      tanggal: data['tanggal'] ?? Timestamp.now(),
      foto: data['foto'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'status': status,
      'deskripsi': deskripsi,
      'tanggal': tanggal,
      'foto': foto,
    };
  }
}

class ZonaRawanModel {
  final String id;
  final String namaZona;
  final String tingkatResiko;
  final List<Map<String, double>> polygon;

  ZonaRawanModel({
    required this.id,
    required this.namaZona,
    required this.tingkatResiko,
    required this.polygon,
  });

  factory ZonaRawanModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawPolygon = data['polygon'] as List<dynamic>? ?? [];
    final polygonPoints = rawPolygon.map((point) {
      final p = point as Map<String, dynamic>;
      return {
        'lat': (p['lat'] as num).toDouble(),
        'lng': (p['lng'] as num).toDouble(),
      };
    }).toList();

    return ZonaRawanModel(
      id: doc.id,
      namaZona: data['nama_zona'] ?? '',
      tingkatResiko: data['tingkat_resiko'] ?? '',
      polygon: polygonPoints,
    );
  }
}