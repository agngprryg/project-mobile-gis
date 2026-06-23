import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Handler background message (harus top-level function, di luar class)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background message: ${message.notification?.title}');
}

class NotificationService extends ChangeNotifier {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  List<Map<String, dynamic>> _riwayatNotifikasi = [];

  String? get fcmToken => _fcmToken;
  List<Map<String, dynamic>> get riwayatNotifikasi => _riwayatNotifikasi;

  // ── Inisialisasi — panggil sekali di main.dart ────────
  Future<void> init() async {
    // 1. Setup background handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 2. Minta izin notifikasi
    await _mintaIzin();

    // 3. Setup local notifications (untuk Android)
    await _setupLocalNotif();

    // 4. Ambil FCM token
    _fcmToken = await _fcm.getToken();
    debugPrint('FCM Token: $_fcmToken');

    // 5. Dengarkan pesan saat app foreground
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // 6. Dengarkan tap notifikasi saat app background/terminated
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotifTap);

    // 7. Refresh token otomatis
    _fcm.onTokenRefresh.listen((token) {
      _fcmToken = token;
      notifyListeners();
    });
  }

  // ── Minta izin notifikasi ─────────────────────────────
  Future<void> _mintaIzin() async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('Izin notifikasi: ${settings.authorizationStatus}');
  }

  // ── Setup flutter_local_notifications ────────────────
  Future<void> _setupLocalNotif() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotif.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        debugPrint('Notif tap: ${details.payload}');
      },
    );

    // Buat channel notifikasi Android
    const channel = AndroidNotificationChannel(
      'longsor_channel',
      'Notifikasi Longsor',
      description: 'Notifikasi titik longsor dan zona rawan',
      importance: Importance.high,
    );
    await _localNotif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  // ── Handle pesan saat app FOREGROUND ─────────────────
  void _handleForegroundMessage(RemoteMessage message) {
    final notif = message.notification;
    if (notif == null) return;

    // Tampilkan sebagai local notification
    _tampilkanLocalNotif(
      title: notif.title ?? 'Notifikasi Longsor',
      body: notif.body ?? '',
      payload: message.data['type'] ?? '',
    );

    // Simpan ke riwayat
    _tambahRiwayat(
      judul: notif.title ?? '',
      pesan: notif.body ?? '',
      tipe: message.data['type'] ?? 'umum',
    );
  }

  void _handleNotifTap(RemoteMessage message) {
    debugPrint('User tap notif: ${message.data}');
    // Navigasi bisa ditambahkan di sini via GlobalKey<NavigatorState>
  }

  // ── Tampilkan local notification ──────────────────────
  Future<void> _tampilkanLocalNotif({
    required String title,
    required String body,
    String payload = '',
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'longsor_channel',
      'Notifikasi Longsor',
      channelDescription: 'Notifikasi titik longsor dan zona rawan',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const notifDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotif.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: notifDetails,
      payload: payload,
    );
  }

  // ── Notifikasi in-app zona rawan (dipanggil dari map_screen) ──
  void notifZonaRawan(String namaZona, String tingkatResiko) {
    _tambahRiwayat(
      judul: 'Peringatan Zona Rawan',
      pesan: 'Anda berada di dekat $namaZona (Risiko: $tingkatResiko)',
      tipe: 'zona_rawan',
    );
    notifyListeners();
  }

  // ── Notifikasi longsor baru (dipanggil dari firebase_service) ──
  void notifLongsorBaru(String deskripsi, String status) {
    _tambahRiwayat(
      judul: 'Titik Longsor Baru Ditambahkan',
      pesan: 'Status: $status — $deskripsi',
      tipe: 'longsor_baru',
    );

    // Tampilkan juga sebagai local notif
    _tampilkanLocalNotif(
      title: 'Titik Longsor Baru',
      body: 'Status: $status — $deskripsi',
      payload: 'longsor_baru',
    );

    notifyListeners();
  }

  // ── Simpan riwayat notifikasi ─────────────────────────
  void _tambahRiwayat({
    required String judul,
    required String pesan,
    required String tipe,
  }) {
    _riwayatNotifikasi.insert(0, {
      'judul': judul,
      'pesan': pesan,
      'tipe': tipe,
      'waktu': DateTime.now(),
      'dibaca': false,
    });
    // Batasi max 50 riwayat
    if (_riwayatNotifikasi.length > 50) {
      _riwayatNotifikasi = _riwayatNotifikasi.sublist(0, 50);
    }
    notifyListeners();
  }

  void tandaiSemahDibaca() {
    for (var n in _riwayatNotifikasi) {
      n['dibaca'] = true;
    }
    notifyListeners();
  }

  int get jumlahBelumDibaca =>
      _riwayatNotifikasi.where((n) => n['dibaca'] == false).length;
}
