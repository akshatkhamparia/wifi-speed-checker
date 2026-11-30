import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../constants/rating_config.dart';
import '../../data/models/enums.dart';
import 'common.dart';
import 'score_widgets.dart';

/// Score ring + band + confidence + a row of stats. Used by City, Area and Venue.
class RatingHeaderCard extends StatelessWidget {
  const RatingHeaderCard({
    super.key,
    required this.score,
    required this.confidence,
    required this.isSample,
    required this.stats,
    this.caption,
    this.noDataMessage,
  });

  final int? score;
  final ConfidenceLevel confidence;
  final bool isSample;
  final List<StatItem> stats;
  final String? caption;

  /// Shown instead of the band label when there is no score.
  final String? noDataMessage;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final band = RatingConfig.bandFor(score);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ScoreRing(score: score),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (caption != null) Text(caption!, style: text.labelMedium),
                    const SizedBox(height: 2),
                    Text(band.label, style: text.titleLarge!.copyWith(color: score == null ? null : band.color)),
                    const SizedBox(height: AppSpacing.sm),
                    ConfidenceChip(level: confidence),
                    if (isSample && score != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      const SampleTag(label: 'SAMPLE DATA'),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (score == null && noDataMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(noDataMessage!, style: text.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          Row(children: [for (final s in stats) Expanded(child: s)]),
        ],
      ),
    );
  }
}
