// lib/screens/map_screen.dart
// Full-screen map view (kept as standalone if needed)
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../models/cafe.dart';
import '../theme/app_theme.dart';
import 'detail_screen.dart';

class MapScreen extends StatelessWidget {
  final List<Cafe> cafes;
  final Position?  userPosition;

  const MapScreen({super.key, required this.cafes, this.userPosition});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final center = userPosition != null
        ? LatLng(userPosition!.latitude, userPosition!.longitude)
        : const LatLng(-7.2575, 112.7521);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Peta Cafe Surabaya',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 16)),
        backgroundColor: (isDark ? AppColors.surfaceD : AppColors.surfaceL).withOpacity(0.9),
        foregroundColor: isDark ? AppColors.textPrimD : AppColors.textPrimL,
        elevation: 0,
      ),
      body: FlutterMap(
        options: MapOptions(initialCenter: center, initialZoom: 13),
        children: [
          TileLayer(
            urlTemplate: isDark
                ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
                : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            subdomains: isDark ? const ['a', 'b', 'c', 'd'] : const [],
            userAgentPackageName: 'com.spotcafe.app',
          ),
          MarkerLayer(
            markers: [
              if (userPosition != null)
                Marker(
                  point: LatLng(userPosition!.latitude, userPosition!.longitude),
                  width: 20, height: 20,
                  child: RepaintBoundary(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ),
              ...cafes.map((c) => Marker(
                point: LatLng(c.lat, c.lng),
                width: 44, height: 44,
                child: RepaintBoundary(
                  child: GestureDetector(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) =>
                            DetailScreen(cafe: c, userPosition: userPosition))),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.accent, width: 2),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8)],
                      ),
                      child: const Icon(Icons.local_cafe_rounded, color: AppColors.accent, size: 22),
                    ),
                  ),
                ),
              )),
            ],
          ),
          const RichAttributionWidget(
            attributions: [TextSourceAttribution('OpenStreetMap contributors')],
          ),
        ],
      ),
    );
  }
}
