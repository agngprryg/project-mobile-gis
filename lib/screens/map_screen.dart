import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/geocoding_service.dart'; // ← TAMBAH import ini
import '../models/longsor_model.dart';
import '../widgets/map_marker.dart';
import '../utils/constants.dart';
import 'detail_longsor_screen.dart';
import 'tambah_longsor_screen.dart';
import 'notification_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  bool _showZonaRawan = false;
  bool _showStatistik = false;
  final TextEditingController _searchController = TextEditingController();

  // ← TAMBAH: state untuk search
  List<SearchResult> _searchResults = [];
  bool _isSearching = false;

  int _prevLongsorCount = 0;
  bool _firstLoad = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FirebaseService>().fetchZonaRawan();
      context.read<NotificationService>().init();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  // ← TAMBAH: fungsi geocoding
  Future<void> _searchLocation(String query) async {
    if (query.trim().isEmpty) return;

    setState(() => _isSearching = true);

    try {
      final results = await GeocodingService.searchLocation(query);

      if (!mounted) return;

      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lokasi tidak ditemukan'),
            backgroundColor: Colors.red,
          ),
        );
      } else if (results.length == 1) {
        _moveToLocation(results.first);
      } else {
        setState(() => _searchResults = results);
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  // ← TAMBAH: fungsi pindah ke lokasi
  void _moveToLocation(SearchResult result) {
    _mapController.move(result.position, 14.0);
    setState(() => _searchResults = []);
    _searchController.clear();
    FocusScope.of(context).unfocus();
  }

  void _onMarkerTap(LongsorModel longsor) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetailLongsorScreen(longsor: longsor)),
    );
  }

  Future<void> _keLokasiSaya() async {
    final locService = context.read<LocationService>();
    await locService.getCurrentLocation();

    if (locService.currentLatLng != null) {
      _mapController.move(locService.currentLatLng!, 15.0);
      _cekNotifikasiZonaRawan(locService);
    } else if (locService.errorMessage.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(locService.errorMessage),
            backgroundColor: Colors.red),
      );
    }
  }

  void _cekNotifikasiZonaRawan(LocationService locService) {
    final zonaList = context.read<FirebaseService>().zonaRawanList;
    final notifService = context.read<NotificationService>();

    for (final zona in zonaList) {
      if (zona.polygon.isNotEmpty) {
        final centroid = zona.polygon.first;
        final inZona = locService.isInZonaRawan(
          centroid['lat']!,
          centroid['lng']!,
          radius: AppConstants.notifikasiRadius,
        );
        if (inZona && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Anda berada di dekat zona rawan: ${zona.namaZona}'),
              backgroundColor: Colors.deepOrange,
              duration: const Duration(seconds: 5),
            ),
          );
          notifService.notifZonaRawan(zona.namaZona, zona.tingkatResiko);
          break;
        }
      }
    }
  }

  void _cekLongsorBaru(
      List<LongsorModel> list, NotificationService notifService) {
    if (_firstLoad) {
      _prevLongsorCount = list.length;
      _firstLoad = false;
      return;
    }
    if (list.length > _prevLongsorCount) {
      final longsorBaru = list.first;
      notifService.notifLongsorBaru(longsorBaru.deskripsi, longsorBaru.status);
    }
    _prevLongsorCount = list.length;
  }

  Future<void> _logout() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Keluar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (konfirmasi == true && mounted) {
      await context.read<AuthService>().logout();
    }
  }

  List<LongsorModel> _filterLongsor(List<LongsorModel> list) {
    if (_showZonaRawan) {
      return list
          .where((l) => l.status == 'Aktif' || l.status == 'Pantau')
          .toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthService>().currentUser;

    return Scaffold(
      body: Stack(
        children: [
          Consumer3<FirebaseService, LocationService, NotificationService>(
            builder:
                (context, firebaseService, locationService, notifService, _) {
              return StreamBuilder<List<LongsorModel>>(
                stream: firebaseService.streamLongsor(),
                builder: (context, snapshot) {
                  final longsorList = snapshot.data ?? [];
                  _cekLongsorBaru(longsorList, notifService);

                  final filteredList = _filterLongsor(longsorList);
                  final markers = MapMarkerHelper.buildMarkers(
                    longsorList: filteredList,
                    onTap: _onMarkerTap,
                  );

                  if (locationService.currentLatLng != null) {
                    markers.add(MapMarkerHelper.buildUserMarker(
                        locationService.currentLatLng!));
                  }

                  final zonaPolygons = _showZonaRawan
                      ? MapMarkerHelper.buildZonaPolygons(
                          firebaseService.zonaRawanList)
                      : <Polygon>[];

                  return FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: AppConstants.pusatSlamet,
                      initialZoom: AppConstants.defaultZoom,
                      minZoom: 8,
                      maxZoom: 18,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: AppConstants.osmTileUrl,
                        userAgentPackageName: 'com.example.longsor_app',
                      ),
                      if (_showZonaRawan) PolygonLayer(polygons: zonaPolygons),
                      MarkerLayer(markers: markers),
                    ],
                  );
                },
              );
            },
          ),

          // App Bar Custom
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  // ← UBAH: Row → Column agar dropdown bisa muncul di bawah
                  children: [
                    Row(
                      children: [
                        // ← UPDATE: Search bar dengan loading & clear button
                        Expanded(
                          child: Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.12),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: 'Cari lokasi...',
                                hintStyle: const TextStyle(fontSize: 14),
                                prefixIcon: const Icon(Icons.search,
                                    color: Colors.grey),
                                // ← TAMBAH: loading indicator / tombol clear
                                suffixIcon: _isSearching
                                    ? const Padding(
                                        padding: EdgeInsets.all(12),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppConstants.primaryGreen,
                                        ),
                                      )
                                    : _searchController.text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear,
                                                color: Colors.grey, size: 18),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(
                                                  () => _searchResults = []);
                                            },
                                          )
                                        : null,
                                border: InputBorder.none,
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 13),
                              ),
                              onChanged: (_) =>
                                  setState(() {}), // update suffixIcon
                              onSubmitted:
                                  _searchLocation, // ← UBAH: panggil geocoding
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Tombol notifikasi (tidak berubah)
                        Consumer<NotificationService>(
                          builder: (ctx, notifService, _) => Stack(
                            children: [
                              _floatButton(
                                icon: Icons.notifications_outlined,
                                tooltip: 'Notifikasi',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const NotificationScreen()),
                                ),
                              ),
                              if (notifService.jumlahBelumDibaca > 0)
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: Container(
                                    width: 16,
                                    height: 16,
                                    decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle),
                                    child: Center(
                                      child: Text(
                                        '${notifService.jumlahBelumDibaca}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),

                        // Tombol statistik (tidak berubah)
                        _floatButton(
                          icon: Icons.bar_chart,
                          tooltip: 'Statistik',
                          onTap: () =>
                              setState(() => _showStatistik = !_showStatistik),
                          active: _showStatistik,
                        ),
                        const SizedBox(width: 6),

                        // Avatar + logout (tidak berubah)
                        GestureDetector(
                          onTap: () =>
                              _showUserMenu(context, user?.displayName),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppConstants.primaryGreen,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.15),
                                    blurRadius: 6)
                              ],
                            ),
                            child: Center(
                              child: Text(
                                _inisial(
                                    user?.displayName ?? user?.email ?? '?'),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // ← TAMBAH: Dropdown hasil pencarian
                    if (_searchResults.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        // Batasi lebar agar tidak menutupi tombol kanan
                        width: MediaQuery.of(context).size.width -
                            24 - // padding horizontal
                            (44 + 8) - // notif button
                            (44 + 6) - // statistik button
                            (44 + 6), // avatar button
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            itemCount: _searchResults.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final result = _searchResults[index];
                              return ListTile(
                                dense: true,
                                leading: const Icon(Icons.location_on,
                                    color: Colors.red, size: 20),
                                title: Text(
                                  result.displayName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                onTap: () => _moveToLocation(result),
                              );
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Statistik Panel (tidak berubah, hanya sesuaikan top offset)
          if (_showStatistik)
            Positioned(
              top: 110,
              left: 12,
              right: 12,
              child: _StatistikPanel(),
            ),

          // Kontrol kanan bawah (tidak berubah)
          Positioned(
            bottom: 100,
            right: 12,
            child: Column(
              children: [
                _floatButton(
                  icon: _showZonaRawan ? Icons.layers : Icons.layers_outlined,
                  tooltip: 'Zona Rawanss',
                  onTap: () {
                    setState(() => _showZonaRawan = !_showZonaRawan);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _showZonaRawan
                              ? 'Mode zona rawan aktif — hanya menampilkan status Aktif & Pantau'
                              : 'Menampilkan semua marker',
                        ),
                        duration: const Duration(seconds: 2),
                        backgroundColor: _showZonaRawan
                            ? Colors.deepOrange
                            : AppConstants.primaryGreen,
                      ),
                    );
                  },
                  active: _showZonaRawan,
                ),
                const SizedBox(height: 8),
                _floatButton(
                  icon: Icons.my_location,
                  tooltip: 'Lokasi Saya',
                  onTap: _keLokasiSaya,
                ),
              ],
            ),
          ),

          // Legenda (tidak berubah)
          Positioned(
            bottom: 100,
            left: 12,
            child: _Legenda(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TambahLongsorScreen()),
        ),
        backgroundColor: AppConstants.primaryGreen,
        icon: const Icon(Icons.add_location_alt, color: Colors.white),
        label: const Text('Tambah Longsor',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  void _showUserMenu(BuildContext context, String? nama) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                        color: AppConstants.primaryGreen,
                        shape: BoxShape.circle),
                    child: Center(
                      child: Text(
                        _inisial(context
                                .read<AuthService>()
                                .currentUser
                                ?.displayName ??
                            '?'),
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nama ?? 'Pengguna',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(
                        context.read<AuthService>().currentUser?.email ?? '',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Keluar', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _logout();
              },
            ),
          ],
        ),
      ),
    );
  }

  String _inisial(String nama) {
    if (nama.isEmpty) return '?';
    final parts = nama.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return nama[0].toUpperCase();
  }

  Widget _floatButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: active ? AppConstants.primaryGreen : Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 6,
                  offset: const Offset(0, 2))
            ],
          ),
          child: Icon(icon,
              color: active ? Colors.white : AppConstants.primaryGreen,
              size: 22),
        ),
      ),
    );
  }
}

// _Legenda dan _StatistikPanel tidak berubah sama sekali
class _Legenda extends StatelessWidget {
  // Deskripsi singkat untuk tiap status — biar user paham artinya
  static const Map<String, String> statusDeskripsi = {
    'Aktif': 'Sedang terjadi/bergerak',
    'Tidak Aktif': 'Pernah terjadi, sudah berhenti',
    'Pantau': 'Berpotensi, perlu diawasi',
    'Aman': 'Sudah ditangani/aman',
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 6)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Judul kecil legenda
          const Text(
            'Status Longsor',
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.grey),
          ),
          const SizedBox(height: 4),

          // List status + deskripsi
          ...AppConstants.statusColor.entries.map((e) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(Icons.location_on, color: e.value, size: 14),
                  ),
                  const SizedBox(width: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.key,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        statusDeskripsi[e.key] ?? '',
                        style: const TextStyle(
                            fontSize: 9, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _StatistikPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<FirebaseService>(
      builder: (context, service, _) {
        return StreamBuilder<List<LongsorModel>>(
          stream: service.streamLongsor(),
          builder: (context, snapshot) {
            final list = snapshot.data ?? [];
            final Map<String, int> stats = {};
            for (var item in list) {
              stats[item.status] = (stats[item.status] ?? 0) + 1;
            }
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bar_chart,
                          color: AppConstants.primaryGreen, size: 18),
                      const SizedBox(width: 6),
                      const Text('Statistik Longsor',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      const Spacer(),
                      Text('Total: ${list.length}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  const Divider(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: stats.entries.map((e) {
                      final color =
                          AppConstants.statusColor[e.key] ?? Colors.grey;
                      return Chip(
                        label: Text('${e.key}: ${e.value}',
                            style: TextStyle(
                                color: color,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                        backgroundColor: color.withOpacity(0.1),
                        side: BorderSide(color: color),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
