import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/animal_face.dart';

/// OpenStreetMap raster tiles — no API key needed, same behavior on
/// Android and web.
class RescueMap extends StatelessWidget {
  final LatLng center;
  final double zoom;
  final List<Marker> extraMarkers;
  final List<AnimalCase>? cases;
  final void Function(AnimalCase)? onCaseTap;
  final MapController? controller;
  final double height;
  final bool interactive;

  const RescueMap({
    super.key,
    required this.center,
    this.zoom = 14,
    this.extraMarkers = const [],
    this.cases,
    this.onCaseTap,
    this.controller,
    this.height = 260,
    this.interactive = true,
  });

  static Marker caseMarker(AnimalCase c, {void Function(AnimalCase)? onTap}) {
    final color = AppColors.status(c.status);
    return Marker(
      point: LatLng(c.location.latitude, c.location.longitude),
      width: 48,
      height: 58,
      child: GestureDetector(
        onTap: onTap != null ? () => onTap(c) : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.ink, width: 1.6),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: AnimalFace(animalType: c.animalType, size: 26),
            ),
            const Icon(
              Icons.arrow_drop_down,
              color: AppColors.ink,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  static Marker youMarker(LatLng point) => Marker(
    point: point,
    width: 40,
    height: 40,
    child: Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.ink, width: 2.4),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 8,
          ),
        ],
      ),
      child: const Icon(Icons.person_pin_circle, color: AppColors.ink, size: 22),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      ...extraMarkers,
      if (cases != null)
        ...cases!
            .where((c) => c.location.latitude != 0 || c.location.longitude != 0)
            .map((c) => caseMarker(c, onTap: onCaseTap)),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          mapController: controller,
          options: MapOptions(
            initialCenter: center,
            initialZoom: zoom,
            interactionOptions: InteractionOptions(
              flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.pawrescue',
              maxNativeZoom: 19,
            ),
            MarkerLayer(markers: markers),
          ],
        ),
      ),
    );
  }
}
