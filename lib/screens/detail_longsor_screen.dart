import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/longsor_model.dart';
import '../utils/constants.dart';
import '../widgets/map_marker.dart';

class DetailLongsorScreen extends StatefulWidget {  // UBAH: Stateless → Stateful
  final LongsorModel longsor;
  const DetailLongsorScreen({super.key, required this.longsor});

  @override
  State<DetailLongsorScreen> createState() => _DetailLongsorScreenState();
}

class _DetailLongsorScreenState extends State<DetailLongsorScreen> {
  late String _selectedStatus;  // TAMBAH: state status
  bool _isUpdating = false;     // TAMBAH: loading saat update

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.longsor.status; // init dari data longsor
  }

  // TAMBAH: fungsi update status ke Firestore
  Future<void> _updateStatus(String statusBaru) async {
    if (statusBaru == _selectedStatus) return;

    setState(() => _isUpdating = true);

    try {
      await FirebaseFirestore.instance
          .collection('longsor')
          .doc(widget.longsor.id)
          .update({'status': statusBaru});

      setState(() => _selectedStatus = statusBaru);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status berhasil diubah menjadi "$statusBaru"'),
            backgroundColor: AppConstants.statusColor[statusBaru] ?? Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal mengubah status, coba lagi'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  // TAMBAH: dialog pilih status
  void _showStatusPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Ubah Status Longsor',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            const Divider(height: 1),
            ...AppConstants.statusOptions.map((status) {
              final color = AppConstants.statusColor[status] ?? Colors.grey;
              final isSelected = status == _selectedStatus;
              return ListTile(
                leading: Icon(Icons.location_on, color: color),
                title: Text(
                  status,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? color : Colors.black87,
                  ),
                ),
                trailing: isSelected
                    ? Icon(Icons.check_circle, color: color)
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  _updateStatus(status);
                },
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tanggal = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID')
        .format(widget.longsor.tanggal.toDate()); // UBAH: longsor → widget.longsor

    return Scaffold(
      backgroundColor: AppConstants.backgroundLight,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppConstants.primaryGreen,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: widget.longsor.foto.isNotEmpty
                  ? Image.network(
                      widget.longsor.foto,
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
                      // UBAH: StatusChip jadi tombol yang bisa diklik
                      GestureDetector(
                        onTap: _isUpdating ? null : _showStatusPicker,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusChip(status: _selectedStatus),
                            const SizedBox(width: 4),
                            _isUpdating
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.edit,
                                    size: 14, color: Colors.grey),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // TAMBAH: hint kecil biar user tahu bisa diklik
                  const Text(
                    'Ketuk status untuk mengubah',
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),

                  // Info cards — tidak berubah, tapi pakai _selectedStatus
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
                        '${widget.longsor.latitude.toStringAsFixed(6)}, ${widget.longsor.longitude.toStringAsFixed(6)}',
                  ),
                  const SizedBox(height: 8),
                  _InfoCard(
                    icon: Icons.info_outline,
                    label: 'Status',
                    value: _selectedStatus, // UBAH: pakai _selectedStatus
                    valueColor: AppConstants.statusColor[_selectedStatus],
                  ),
                  const SizedBox(height: 16),

                  // Deskripsi — tidak berubah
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
                          widget.longsor.deskripsi.isEmpty
                              ? 'Tidak ada deskripsi.'
                              : widget.longsor.deskripsi,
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
        child: Icon(Icons.image_not_supported, size: 60, color: Colors.grey),
      ),
    );
  }
}

// _InfoCard tidak berubah sama sekali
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