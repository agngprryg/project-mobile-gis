import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../models/longsor_model.dart';
import 'cloudinary_service.dart';

class FirebaseService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final CloudinaryService _cloudinary = CloudinaryService();

  List<LongsorModel> _longsorList = [];
  List<ZonaRawanModel> _zonaRawanList = [];
  bool _isLoading = false;

  List<LongsorModel> get longsorList => _longsorList;
  List<ZonaRawanModel> get zonaRawanList => _zonaRawanList;
  bool get isLoading => _isLoading;

  Stream<List<LongsorModel>> streamLongsor() {
    return _firestore
        .collection('longsor')
        .orderBy('tanggal', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => LongsorModel.fromFirestore(doc))
            .toList());
  }

  Future<void> fetchZonaRawan() async {
    _isLoading = true;
    notifyListeners();
    try {
      final snapshot = await _firestore.collection('zona_rawan').get();
      _zonaRawanList = snapshot.docs
          .map((doc) => ZonaRawanModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      debugPrint('Error fetching zona rawan: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> tambahLongsor({
    required double latitude,
    required double longitude,
    required String status,
    required String deskripsi,
    XFile? fotoFile,
  }) async {
    try {
      String fotoUrl = '';

      if (fotoFile != null) {
        fotoUrl = await _cloudinary.uploadImage(fotoFile) ?? '';
      }

      await _firestore.collection('longsor').add({
        'latitude': latitude,
        'longitude': longitude,
        'status': status,
        'deskripsi': deskripsi,
        'tanggal': Timestamp.now(),
        'foto': fotoUrl,
      });

      return true;
    } catch (e) {
      debugPrint('Error tambah longsor: $e');
      return false;
    }
  }

  Map<String, int> getStatistik() {
    final Map<String, int> stats = {};
    for (var item in _longsorList) {
      stats[item.status] = (stats[item.status] ?? 0) + 1;
    }
    return stats;
  }
}
