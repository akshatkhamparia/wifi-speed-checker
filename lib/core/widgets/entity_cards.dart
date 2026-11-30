import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../data/models/summaries.dart';
import '../constants/rating_config.dart';
import '../utils/formatters.dart';
import 'common.dart';
import 'score_widgets.dart';

/// Full-width venue row used in lists.
class VenueListCard extends StatelessWidget {
  const VenueListCard({super.key, required this.summary, required this.onTap, this.showLocation = true});

  final VenueSummary summary;
  final VoidCallback onTap;
  final bool showLocation;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final v = summary.venue;
    final r = summary.rating;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          CategoryIcon(category: v.category),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(v.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                    ),
                    if (v.isSample) ...[const SizedBox(width: 6), const SampleTag()],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  showLocation ? '${v.category.label} · ${summary.locationLabel}' : v.category.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (r.metrics.downloadMbps != null)
                      _Meta(icon: Icons.arrow_downward, text: Fmt.mbps(r.metrics.downloadMbps)),
                    _Meta(
                      icon: Icons.schedule,
                      text: r.lastTestedAt == null ? 'Not tested yet' : 'Tested ${Fmt.relative(r.lastTestedAt)}',
                    ),
                    ConfidenceChip(level: r.confidence, dense: true),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ScoreBadge(score: r.score, isSample: r.isSample),
        ],
      ),
    );
  }
}

/// Fixed-width venue card for horizontal carousels on Home.
class VenueCarouselCard extends StatelessWidget {
  const VenueCarouselCard({super.key, required this.summary, required this.onTap});

  final VenueSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final v = summary.venue;
    final r = summary.rating;
    return SizedBox(
      width: 220,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryIcon(category: v.category, size: 40),
                const Spacer(),
                ScoreBadge(score: r.score, isSample: r.isSample, size: 46),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(v.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
            const SizedBox(height: 2),
            Text(summary.locationLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: _Meta(icon: Icons.arrow_downward, text: Fmt.mbps(r.metrics.downloadMbps)),
                ),
                ConfidenceChip(level: r.confidence, dense: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Popular-city card for the Home carousel.
class CityCard extends StatelessWidget {
  const CityCard({super.key, required this.summary, required this.onTap});

  final CitySummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = summary.rating;
    return SizedBox(
      width: 156,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(summary.city.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                ),
                if (r.isSample) const SampleTag(),
              ],
            ),
            Text(summary.city.stateName, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
            const Spacer(),
            if (r.hasScore) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('${r.score}', style: text.headlineSmall!.copyWith(color: RatingBandColor.of(r.score))),
                  Text(' /100', style: text.labelSmall),
                ],
              ),
              Text(Fmt.count(r.ratedVenueCount, 'tested venue'), style: text.bodySmall),
            ] else ...[
              Text('--/100', style: text.titleMedium!.copyWith(color: AppColors.textMuted)),
              Text('Not enough data', style: text.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ranked city row (Home "Top WiFi cities").
class CityRankTile extends StatelessWidget {
  const CityRankTile({super.key, required this.rank, required this.summary, required this.onTap});

  final int? rank;
  final CitySummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = summary.rating;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(rank == null ? '–' : '$rank', style: text.titleMedium!.copyWith(color: AppColors.textMuted)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(summary.city.name, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  r.hasScore
                      ? '${Fmt.count(r.ratedVenueCount, 'tested venue')} · Updated ${Fmt.relative(r.lastUpdatedAt)}'
                      : 'Not enough data yet',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 4),
                ConfidenceChip(level: r.confidence, dense: true),
              ],
            ),
          ),
          ScoreBadge(score: r.score, isSample: r.isSample),
        ],
      ),
    );
  }
}

class AreaListCard extends StatelessWidget {
  const AreaListCard({super.key, required this.summary, required this.onTap});

  final AreaSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = summary.rating;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: AppColors.paleTeal, borderRadius: AppRadius.mdRadius),
            child: const Icon(Icons.place_outlined, color: AppColors.teal),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(summary.area.name, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  '${Fmt.count(r.ratedVenueCount, 'tested venue')} of ${summary.venueCount}'
                  '${summary.area.pinCode != null ? ' · ${summary.area.pinCode}' : ''}',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 4),
                ConfidenceChip(level: r.confidence, dense: true),
              ],
            ),
          ),
          ScoreBadge(score: r.score, isSample: r.isSample),
        ],
      ),
    );
  }
}

abstract final class RatingBandColor {
  static Color of(int? score) => score == null ? AppColors.textMuted : RatingConfig.bandFor(score).color;
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textMuted),
        const SizedBox(width: 3),
        Flexible(
          child: Text(text, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
        ),
      ],
    );
  }
}
