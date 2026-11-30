import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/rating_config.dart';
import '../../../core/widgets/score_widgets.dart';
import '../../../data/models/summaries.dart';

/// Map of venues with score-coloured markers.
///
/// Uses flutter_map so it runs without API keys. Tile source comes from
/// [AppConfig.mapTileUrl]; swap to Mappls / Google tiles there.
class VenueMap extends StatelessWidget {
  const VenueMap({
    super.key,
    required this.controller,
    required this.center,
    required this.venues,
    required this.selectedId,
    required this.onVenueTap,
    required this.onMapTap,
    required this.onReady,
  });

  final MapController controller;
  final LatLng center;
  final List<VenueSummary> venues;
  final String? selectedId;
  final ValueChanged<VenueSummary> onVenueTap;
  final VoidCallback onMapTap;
  final VoidCallback onReady;

  @override
  Widget build(BuildContext context) {
    // Draw the selected marker last so it sits on top.
    final ordered = [...venues]
      ..sort((a, b) => (a.venue.id == selectedId ? 1 : 0) - (b.venue.id == selectedId ? 1 : 0));
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: center,
        initialZoom: 12,
        minZoom: 4,
        maxZoom: 18,
        onMapReady: onReady,
        onTap: (_, _) => onMapTap(),
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
      ),
      children: [
        TileLayer(urlTemplate: AppConfig.mapTileUrl, userAgentPackageName: AppConfig.mapUserAgentPackage),
        MarkerLayer(
          markers: [
            for (final v in ordered)
              Marker(
                point: LatLng(v.venue.latitude, v.venue.longitude),
                width: v.venue.id == selectedId ? 48 : 38,
                height: v.venue.id == selectedId ? 48 : 38,
                child: GestureDetector(
                  onTap: () => onVenueTap(v),
                  child: _VenueMarker(score: v.rating.score, selected: v.venue.id == selectedId),
                ),
              ),
          ],
        ),
        RichAttributionWidget(
          alignment: AttributionAlignment.bottomLeft,
          attributions: [TextSourceAttribution(AppConfig.mapAttribution)],
        ),
      ],
    );
  }
}

class _VenueMarker extends StatelessWidget {
  const _VenueMarker({required this.score, required this.selected});

  final int? score;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = RatingConfig.bandFor(score).color;
    return Semantics(
      button: true,
      label: score == null ? 'Venue, not enough data' : 'Venue, score $score',
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: selected ? 3 : 2),
          boxShadow: const [BoxShadow(color: Color(0x33102A43), blurRadius: 6, offset: Offset(0, 2))],
        ),
        alignment: Alignment.center,
        child: score == null
            ? const Icon(Icons.wifi_off, color: Colors.white, size: 16)
            : Text(
                '$score',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: selected ? 15 : 12),
              ),
      ),
    );
  }
}

/// Small legend of marker colours.
class MapLegend extends StatelessWidget {
  const MapLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.labelSmall;
    Widget dot(Color c, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: text),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: 10,
        children: [
          dot(AppColors.success, '${RatingConfig.goodMin}+'),
          dot(AppColors.warning, '${RatingConfig.fairMin}–${RatingConfig.goodMin - 1}'),
          dot(AppColors.error, '<${RatingConfig.fairMin}'),
          dot(AppColors.insufficient, 'No data'),
        ],
      ),
    );
  }
}
