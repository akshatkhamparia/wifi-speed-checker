import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/geography.dart';
import '../constants/rating_config.dart';

/// Bottom sheet listing cities; resolves to the chosen city id.
Future<String?> showCityPicker(BuildContext context, {required List<City> cities, required String selectedId}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xs),
                child: Text('Choose a city', style: text.titleMedium),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
                child: Text('GPS location will be supported in a later build.', style: text.bodySmall),
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in cities)
                      ListTile(
                        title: Text(c.name, style: text.titleSmall),
                        subtitle: Text(c.stateName),
                        trailing: c.id == selectedId ? const Icon(Icons.check_circle, color: AppColors.teal) : null,
                        onTap: () => Navigator.of(context).pop(c.id),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Plain-language explanation of the rating model. Values come from RatingConfig.
Future<void> showHowRatingsWork(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      String pct(double w) => '${(w * 100).round()}%';
      Widget para(String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.titleSmall),
            const SizedBox(height: 4),
            Text(body, style: text.bodyMedium),
          ],
        ),
      );
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.92,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xxl),
          children: [
            Text('How ratings work', style: text.titleLarge),
            const SizedBox(height: AppSpacing.lg),
            para(
              'Measured, not reviewed',
              'Scores (0–100) come only from validated WiFi speed tests taken at a venue — '
                  'never from star reviews, and never from mobile-data tests.',
            ),
            para(
              'Six measurements',
              'Download ${pct(RatingConfig.downloadWeight)}, upload ${pct(RatingConfig.uploadWeight)}, '
                  'latency ${pct(RatingConfig.latencyWeight)}, jitter ${pct(RatingConfig.jitterWeight)}, '
                  'packet loss ${pct(RatingConfig.packetLossWeight)} and estimated stability '
                  '${pct(RatingConfig.stabilityWeight)}. Missing measurements are left out, never assumed perfect.',
            ),
            para(
              'Minimum data',
              'A venue needs at least ${RatingConfig.minValidTestsPerVenue} recent valid WiFi tests before it '
                  'gets a score. Until then it shows "Not enough data". Recent tests count more.',
            ),
            para(
              'Cities and areas',
              'Built from venue scores, so one venue with many tests can\'t dominate. City scores weight '
                  '${CategoryGroup.values.map((g) => '${g.label.toLowerCase()} ${pct(RatingConfig.categoryGroupWeights[g]!)}').join(', ')}. '
                  'Categories without data are excluded and the rest rebalanced.',
            ),
            para(
              'Confidence',
              'Shown separately from the score. It reflects how many recent valid tests exist, from how many '
                  'people and venues. A high score with low confidence may change as more tests arrive.',
            ),
            para(
              'Colours',
              'Green ${RatingConfig.goodMin}–100 · Amber ${RatingConfig.fairMin}–${RatingConfig.goodMin - 1} · '
                  'Red below ${RatingConfig.fairMin} · Grey not enough data.',
            ),
            para(
              'Nothing is for sale',
              'Venues cannot pay for a higher rating. "Verified" labels appear only after a venue passes '
                  'the verification process.',
            ),
          ],
        ),
      );
    },
  );
}
