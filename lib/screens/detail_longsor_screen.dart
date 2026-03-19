import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/longsor_model.dart';
import '../utils/constants.dart';
import '../widgets/map_marker.dart';

class DetailLongsorScreen extends StatelessWidget {
  final LongsorModel longsor;
  const DetailLongsorScreen({super.key, required this.longsor});

  @override
  Widget build(BuildContext context) {
    final tanggal = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID')
        .format(longsor.tanggal.toDate());

    return Scaffold(
      backgroundColor: AppConstants.backgroundLight,
      body: CustomScrollView(
        slivers: [
          // Foto header
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppConstants.primaryGreen,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: longsor.foto.isNotEmpty
                  ? Image.network(
                      longsor.foto,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _fotoPlaceholder(),
                    )
                  : _fotoPlaceholder(),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header info
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: AppConstants.primaryGreen, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        'Titik Longsor',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      StatusChip(status: longsor.status),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Info cards
                  _InfoCard(
                    icon: Icons.calendar_today,
                    label: 'Tanggal',
                    value: tanggal,
                  ),
                  const SizedBox(height: 8),
                  _InfoCard(
                    icon: Icons.gps_fixed,
                    label: 'Koordinat',
                    value:
                        '${longsor.latitude.toStringAsFixed(6)}, ${longsor.longitude.toStringAsFixed(6)}',
                  ),
                  const SizedBox(height: 8),
                  _InfoCard(
                    icon: Icons.info_outline,
                    label: 'Status',
                    value: longsor.status,
                    valueColor: AppConstants.statusColor[longsor.status],
                  ),
                  const SizedBox(height: 16),

                  // Deskripsi
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6)
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.description,
                                color: AppConstants.primaryGreen, size: 18),
                            const SizedBox(width: 6),
                            const Text('Deskripsi',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          longsor.deskripsi.isEmpty
                              ? 'Tidak ada deskripsi.'
                              : longsor.deskripsi,
                          style: const TextStyle(
                              fontSize: 14, color: Colors.black87, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fotoPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: const Center(
        child: Icon(Icons.image_not_supported,
            size: 60, color: Colors.grey),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: AppConstants.primaryGreen, size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: valueColor ?? Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}