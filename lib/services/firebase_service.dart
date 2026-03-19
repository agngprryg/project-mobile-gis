import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/longsor_model.dart';

class FirebaseService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  List<LongsorModel> _longsorList = [];
  List<ZonaRawanModel> _zonaRawanList = [];
  bool _isLoading = false;

  List<LongsorModel> get longsorList => _longsorList;
  List<ZonaRawanModel> get zonaRawanList => _zonaRawanList;
  bool get isLoading => _isLoading;

  // Stream realtime longsor data
  Stream<List<LongsorModel>> streamLongsor() {
    return _firestore
        .collection('longsor')
        .orderBy('tanggal', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => LongsorModel.fromFirestore(doc)).toList());
  }

  // Fetch zona rawan sekali
  Future<void> fetchZonaRawan() async {
    _isLoading = true;
    notifyListeners();
    try {
      final snapshot = await _firestore.collection('zona_rawan').get();
      _zonaRawanList =
          snapshot.docs.map((doc) => ZonaRawanModel.fromFirestore(doc)).toList();
    } catch (e) {
      debugPrint('Error fetching zona rawan: $e');
    }
    _isLoading = false;
    notifyListeners();
  }

  // Tambah titik longsor
  Future<bool> tambahLongsor({
    required double latitude,
    required double longitude,
    required String status,
    required String deskripsi,
    File? fotoFile,
  }) async {
    try {
      String fotoUrl = '';
      if (fotoFile != null) {
        fotoUrl = await _uploadFoto(fotoFile);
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

  // Upload foto ke Firebase Storage
  Future<String> _uploadFoto(File file) async {
    final ref = _storage
        .ref()
        .child('longsor_foto')
        .child('${DateTime.now().millisecondsSinceEpoch}.jpg');
    final uploadTask = await ref.putFile(file);
    return await uploadTask.ref.getDownloadURL();
  }

  // Statistik longsor
  Map<String, int> getStatistik() {
    final Map<String, int> stats = {};
    for (var item in _longsorList) {
      stats[item.status] = (stats[item.status] ?? 0) + 1;
    }
    return stats;
  }
}