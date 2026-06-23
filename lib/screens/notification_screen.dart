import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/notification_service.dart';
import '../utils/constants.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationService>(
      builder: (context, notifService, _) {
        final list = notifService.riwayatNotifikasi;

        return Scaffold(
          backgroundColor: AppConstants.backgroundLight,
          appBar: AppBar(
            title: const Text('Notifikasi',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: AppConstants.primaryGreen,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              if (notifService.jumlahBelumDibaca > 0)
                TextButton(
                  onPressed: () => notifService.tandaiSemahDibaca(),
                  child: const Text('Tandai semua dibaca',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ),
            ],
          ),
          body: list.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none,
                          size: 64, color: Colors.grey),
                      SizedBox(height: 12),
                      Text('Belum ada notifikasi',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final n = list[i];
                    return _NotifCard(notif: n);
                  },
                ),
        );
      },
    );
  }
}

class _NotifCard extends StatelessWidget {
  final Map<String, dynamic> notif;
  const _NotifCard({required this.notif});

  IconData get _icon {
    switch (notif['tipe']) {
      case 'zona_rawan':
        return Icons.warning_amber_rounded;
      case 'longsor_baru':
        return Icons.add_location_alt;
      default:
        return Icons.notifications;
    }
  }

  Color get _iconColor {
    switch (notif['tipe']) {
      case 'zona_rawan':
        return Colors.deepOrange;
      case 'longsor_baru':
        return AppConstants.primaryGreen;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final waktu = notif['waktu'] as DateTime;
    final sudahDibaca = notif['dibaca'] as bool;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: sudahDibaca ? Colors.white : _iconColor.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              sudahDibaca ? Colors.grey.shade200 : _iconColor.withOpacity(0.3),
          width: 0.8,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _iconColor.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(_icon, color: _iconColor, size: 22),
        ),
        title: Text(
          notif['judul'] ?? '',
          style: TextStyle(
              fontWeight: sudahDibaca ? FontWeight.normal : FontWeight.bold,
              fontSize: 13),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(notif['pesan'] ?? '',
                style: const TextStyle(fontSize: 12, color: Colors.black87)),
            const SizedBox(height: 4),
            Text(
              DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(waktu),
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        trailing: sudahDibaca
            ? null
            : Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: _iconColor, shape: BoxShape.circle),
              ),
      ),
    );
  }
}
