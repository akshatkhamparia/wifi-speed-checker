import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/constants/rating_config.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/suitability.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/favorite_button.dart';
import '../../core/widgets/rating_header.dart';
import '../../core/widgets/score_widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/trend_bars.dart';
import '../../data/models/enums.dart';
import '../../data/models/ratings.dart';
import '../../data/models/summaries.dart';
import '../../data/models/user.dart';
import '../shell/shell_controller.dart';
import 'venue_controller.dart';
import 'widgets/metric_grid.dart';

class VenueView extends StatelessWidget {
  const VenueView({super.key, required this.venueId});

  final String venueId;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<VenueController>(tag: venueId);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Venue'),
        actions: [
          Obx(() {
            final s = c.state.data.value?.summary;
            if (s == null) return const SizedBox.shrink();
            return FavoriteButton(
              favorite: Favorite(
                type: FavoriteType.venue,
                entityId: s.venue.id,
                title: s.venue.name,
                subtitle: '${s.venue.category.label} · ${s.locationLabel}',
              ),
            );
          }),
        ],
      ),
      body: LoadStateView<VenueDetail>(
        state: c.state,
        onRetry: c.load,
        builder: (d) => _VenueBody(controller: c, detail: d),
      ),
      bottomNavigationBar: Obx(() {
        if (c.state.data.value == null) return const SizedBox.shrink();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.sm, AppSpacing.page, AppSpacing.sm),
            child: FilledButton.icon(
              onPressed: () => Get.find<ShellController>().openSpeedTest(venueId: venueId),
              icon: const Icon(Icons.speed),
              label: const Text('Test WiFi here'),
            ),
          ),
        );
      }),
    );
  }
}

class _VenueBody extends StatelessWidget {
  const _VenueBody({required this.controller, required this.detail});

  final VenueController controller;
  final VenueDetail detail;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = detail.summary;
    final v = s.venue;
    final r = s.rating;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        const SampleDataBanner(),
        // ---- Venue information
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryIcon(category: v.category, size: 52),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.name, style: text.headlineSmall),
                    const SizedBox(height: 2),
                    Text('${v.category.label} · ${s.locationLabel}', style: text.bodyMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [if (v.isSample) const SampleTag(label: 'FICTIONAL SAMPLE VENUE')],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
            child: Column(
              children: [
                InfoRow(icon: Icons.place_outlined, label: v.address, value: ''),
                InfoRow(
                  icon: Icons.wifi,
                  label: 'WiFi availability',
                  value: switch (v.wifiAvailable) {
                    true => 'Available',
                    false => 'Not available',
                    null => 'Not verified',
                  },
                ),
                InfoRow(icon: Icons.payments_outlined, label: 'Access', value: v.wifiAccessType.label),
              ],
            ),
          ),
        ),
        // ---- Rating
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
          child: RatingHeaderCard(
            caption: 'WiFi rating',
            score: r.score,
            confidence: r.confidence,
            isSample: r.isSample,
            noDataMessage: r.validTestCount == 0
                ? 'No valid WiFi tests yet. Be the first to test this venue.'
                : 'Only ${Fmt.count(r.validTestCount, 'valid test')} so far — '
                      '${RatingConfig.minValidTestsPerVenue} are needed for a score.',
            stats: [
              StatItem(value: '${r.validTestCount}', label: 'Valid tests'),
              StatItem(value: '${r.uniqueContributorCount}', label: 'Contributors'),
              StatItem(value: Fmt.relative(r.lastTestedAt), label: 'Last tested'),
            ],
          ),
        ),
        // ---- Technical measurements
        const SectionHeader(title: 'Measurements', subtitle: 'Median of recent valid WiFi tests'),
        Padding(
          padding: AppSpacing.pagePadding,
          child: MetricGrid(metrics: r.metrics),
        ),
        // ---- Suitability
        const SectionHeader(title: 'Good for'),
        Padding(
          padding: AppSpacing.pagePadding,
          child: _SuitabilityCard(metrics: r.metrics),
        ),
        // ---- History
        const SectionHeader(title: 'Historical performance', subtitle: 'Average score of valid tests, IST'),
        Padding(
          padding: AppSpacing.pagePadding,
          child: _HistoryCard(controller: controller, history: detail.history),
        ),
        // ---- Verification
        const SectionHeader(title: 'Verification'),
        Padding(
          padding: AppSpacing.pagePadding,
          child: _VerificationCard(summary: s),
        ),
      ],
    );
  }
}

class _SuitabilityCard extends StatelessWidget {
  const _SuitabilityCard({required this.metrics});

  final WifiMetrics metrics;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: Column(
        children: [
          for (final use in SuitabilityUse.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Icon(use.icon, size: 20, color: AppColors.textSecondary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(use.label, style: text.bodyLarge)),
                  _SuitabilityPill(value: suitabilityFor(use, metrics)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SuitabilityPill extends StatelessWidget {
  const _SuitabilityPill({required this.value});

  final Suitability value;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (value) {
      Suitability.suitable => ('Suitable', AppColors.success, AppColors.successSoft),
      Suitability.limited => ('Limited', AppColors.sampleText, AppColors.warningSoft),
      Suitability.notSuitable => ('Not suitable', AppColors.error, AppColors.errorSoft),
      Suitability.unknown => ('Unknown', AppColors.textSecondary, AppColors.insufficientSoft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: fg)),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.controller, required this.history});

  final VenueController controller;
  final VenueHistory history;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Obx(() {
        final view = controller.historyView.value;
        final points = switch (view) {
          HistoryView.daily => history.daily,
          HistoryView.weekly => history.weekly,
          HistoryView.timeOfDay => history.timeOfDay,
        };
        final hasData = points.any((p) => p.score != null);
        return Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<HistoryView>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: HistoryView.daily, label: Text('Daily')),
                  ButtonSegment(value: HistoryView.weekly, label: Text('Weekly')),
                  ButtonSegment(value: HistoryView.timeOfDay, label: Text('Peak hours')),
                ],
                selected: {view},
                onSelectionChanged: (s) => controller.historyView.value = s.first,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (hasData) ...[
              TrendBars(points: points, height: 110),
              const TrendLegend(),
            ] else
              const EmptyView(
                compact: true,
                icon: Icons.insights_outlined,
                title: 'Not enough data for this view',
                message: 'Charts only use real stored tests — nothing is estimated.',
              ),
          ],
        );
      }),
    );
  }
}

class _VerificationCard extends StatelessWidget {
  const _VerificationCard({required this.summary});

  final VenueSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final v = summary.venue;
    final r = summary.rating;
    final verified = v.verificationStatus.index >= VerificationStatus.venueAssociationVerified.index;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                verified ? Icons.verified_outlined : Icons.shield_outlined,
                color: verified ? AppColors.teal : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(v.verificationStatus.label, style: text.titleSmall)),
              if (v.isSample && v.verificationStatus != VerificationStatus.unverified) const SampleTag(),
            ],
          ),
          const SizedBox(height: 4),
          Text(v.verificationStatus.description, style: text.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          InfoRow(icon: Icons.check_circle_outline, label: 'Valid WiFi tests', value: '${r.validTestCount}'),
          InfoRow(icon: Icons.block, label: 'Excluded (mobile data / failed)', value: '${r.excludedTestCount}'),
          InfoRow(icon: Icons.people_outline, label: 'Distinct contributors', value: '${r.uniqueContributorCount}'),
          InfoRow(
            icon: Icons.event_outlined,
            label: 'Last test',
            value: r.lastTestedAt == null ? 'Never' : Fmt.date(r.lastTestedAt!),
          ),
          InfoRow(
            icon: Icons.signal_cellular_alt,
            label: 'Data confidence',
            value: '',
            trailing: ConfidenceChip(level: r.confidence, dense: true),
          ),
        ],
      ),
    );
  }
}
