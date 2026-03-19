import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';  // GANTI
import 'package:latlong2/latlong.dart';          // GANTI
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../services/location_service.dart';
import '../models/longsor_model.dart';
import '../widgets/map_marker.dart';
import '../utils/constants.dart';
import 'detail_longsor_screen.dart';
import 'tambah_longsor_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // GANTI: MapController dari flutter_map (bukan GoogleMapController)
  final MapController _mapController = MapController();

  bool _showZonaRawan = false;
  bool _showStatistik = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FirebaseService>().fetchZonaRawan();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose(); // GANTI: dispose MapController
    super.dispose();
  }

  void _onMarkerTap(LongsorModel longsor) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailLongsorScreen(longsor: longsor),
      ),
    );
  }

  Future<void> _keLokasiSaya() async {
    final locService = context.read<LocationService>();
    await locService.getCurrentLocation();

    if (locService.currentLatLng != null) {
      // GANTI: animateCamera → _mapController.move
      _mapController.move(locService.currentLatLng!, 15.0);
      _cekNotifikasiZonaRawan(locService);
    } else if (locService.errorMessage.isNotEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(locService.errorMessage),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  void _cekNotifikasiZonaRawan(LocationService locService) {
    final zonaList = context.read<FirebaseService>().zonaRawanList;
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
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ─────────────────────────────────────────────
          // GANTI: GoogleMap → FlutterMap
          // ─────────────────────────────────────────────
          Consumer2<FirebaseService, LocationService>(
            builder: (context, firebaseService, locationService, _) {
              return StreamBuilder<List<LongsorModel>>(
                stream: firebaseService.streamLongsor(),
                builder: (context, snapshot) {
                  final longsorList = snapshot.data ?? [];

                  final markers = MapMarkerHelper.buildMarkers(
                    longsorList: longsorList,
                    onTap: _onMarkerTap,
                  );

                  // Marker posisi user
                  if (locationService.currentLatLng != null) {
                    markers.add(
                      MapMarkerHelper.buildUserMarker(
                          locationService.currentLatLng!),
                    );
                  }

                  final zonaPolygons = _showZonaRawan
                      ? MapMarkerHelper.buildZonaPolygons(
                          firebaseService.zonaRawanList)
                      : <Polygon>[];

                  return FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      // GANTI: initialCameraPosition → initialCenter + initialZoom
                      initialCenter: AppConstants.pusatSlamet,
                      initialZoom: AppConstants.defaultZoom,
                      minZoom: 8,
                      maxZoom: 18,
                    ),
                    children: [
                      // Layer 1: Tile OSM (GANTI: tidak ada di GoogleMap)
                      TileLayer(
                        urlTemplate: AppConstants.osmTileUrl,
                        userAgentPackageName: 'com.example.longsor_app',
                        // Opsional: gunakan OpenTopoMap untuk kontur topografi:
                        // urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png'
                      ),

                      // Layer 2: Polygon zona rawan (GANTI: bukan Set, pakai PolygonLayer)
                      if (_showZonaRawan)
                        PolygonLayer(polygons: zonaPolygons),

                      // Layer 3: Marker longsor (GANTI: bukan Set, pakai MarkerLayer)
                      MarkerLayer(markers: markers),
                    ],
                  );
                },
              );
            },
          ),

          // App Bar Custom — tidak berubah
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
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
                          decoration: const InputDecoration(
                            hintText: 'Cari lokasi...',
                            hintStyle: TextStyle(fontSize: 14),
                            prefixIcon:
                                Icon(Icons.search, color: Colors.grey),
                            border: InputBorder.none,
                            contentPadding:
                                EdgeInsets.symmetric(vertical: 13),
                          ),
                          onSubmitted: (value) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Mencari: $value')),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _floatButton(
                      icon: Icons.bar_chart,
                      tooltip: 'Statistik',
                      onTap: () =>
                          setState(() => _showStatistik = !_showStatistik),
                      active: _showStatistik,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Statistik Panel
          if (_showStatistik)
            Positioned(
              top: 100,
              left: 12,
              right: 12,
              child: _StatistikPanel(),
            ),

          // Kontrol kanan bawah
          Positioned(
            bottom: 100,
            right: 12,
            child: Column(
              children: [
                _floatButton(
                  icon: _showZonaRawan
                      ? Icons.layers
                      : Icons.layers_outlined,
                  tooltip: 'Zona Rawan',
                  onTap: () =>
                      setState(() => _showZonaRawan = !_showZonaRawan),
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

          // Legenda bawah kiri
          Positioned(
            bottom: 100,
            left: 12,
            child: _Legenda(),
          ),
        ],
      ),

      // FAB tambah longsor — tidak berubah
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const TambahLongsorScreen()),
          );
        },
        backgroundColor: AppConstants.primaryGreen,
        icon: const Icon(Icons.add_location_alt, color: Colors.white),
        label: const Text('Tambah Longsor',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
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
              color: active
                  ? Colors.white
                  : AppConstants.primaryGreen,
              size: 22),
        ),
      ),
    );
  }
}

// Legenda — tidak berubah
class _Legenda extends StatelessWidget {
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
        children: AppConstants.statusColor.entries.map((e) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Icon(Icons.location_on, color: e.value, size: 16),
                const SizedBox(width: 4),
                Text(e.key, style: const TextStyle(fontSize: 11)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// Statistik Panel — tidak berubah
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