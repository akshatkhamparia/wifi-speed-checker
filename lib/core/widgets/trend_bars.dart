import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/ratings.dart';
import '../constants/rating_config.dart';
import 'score_widgets.dart';

/// Simple vertical bar chart of scores. Buckets without enough samples are
/// drawn as dashed placeholders, never as zero.
class TrendBars extends StatelessWidget {
  const TrendBars({super.key, required this.points, this.height = 140});

  final List<TrendPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: height + 60,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final p in points)
            Expanded(
              child: Semantics(
                label: p.score == null
                    ? '${p.label}: not enough data'
                    : '${p.label}: score ${p.score}, ${p.sampleCount} tests',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(p.score?.toString() ?? '–', style: text.labelMedium!.copyWith(color: AppColors.navy)),
                      const SizedBox(height: 4),
                      _Bar(score: p.score, maxHeight: height),
                      const SizedBox(height: 6),
                      Text(p.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelSmall),
                      Text(
                        p.sampleCount == 0 ? 'no tests' : '${p.sampleCount} tests',
                        maxLines: 1,
                        style: text.labelSmall!.copyWith(color: AppColors.textMuted, fontSize: 9.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.score, required this.maxHeight});

  final int? score;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    if (score == null) {
      return Container(
        height: maxHeight * 0.35,
        decoration: BoxDecoration(
          color: AppColors.insufficientSoft,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.border),
        ),
      );
    }
    final band = RatingConfig.bandFor(score);
    return Container(
      height: (maxHeight * score! / 100).clamp(6, maxHeight),
      decoration: BoxDecoration(
        color: band == ScoreBand.insufficient ? AppColors.insufficient : band.color,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }
}

/// Small legend explaining dashed (insufficient) bars.
class TrendLegend extends StatelessWidget {
  const TrendLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: AppColors.insufficientSoft,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Grey = fewer than ${RatingConfig.minTestsPerTrendBucket} valid tests, not charted',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}
