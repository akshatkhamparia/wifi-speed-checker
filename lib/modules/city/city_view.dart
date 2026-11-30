import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/constants/rating_config.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/entity_cards.dart';
import '../../core/widgets/favorite_button.dart';
import '../../core/widgets/rating_header.dart';
import '../../core/widgets/score_widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/trend_bars.dart';
import '../../data/models/enums.dart';
import '../../data/models/ratings.dart';
import '../../data/models/summaries.dart';
import '../../data/models/user.dart';
import 'city_controller.dart';

class CityView extends StatelessWidget {
  const CityView({super.key, required this.cityId});

  final String cityId;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<CityController>(tag: cityId);
    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final city = c.state.data.value?.summary.city;
          return city == null
              ? const Text('City')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(city.name),
                    Text(city.stateName, style: Theme.of(context).textTheme.bodySmall),
                  ],
                );
        }),
        actions: [
          Obx(() {
            final city = c.state.data.value?.summary.city;
            if (city == null) return const SizedBox.shrink();
            return FavoriteButton(
              favorite: Favorite(
                type: FavoriteType.city,
                entityId: city.id,
                title: city.name,
                subtitle: city.stateName,
              ),
            );
          }),
        ],
      ),
      body: LoadStateView<CityDetail>(
        state: c.state,
        onRetry: c.load,
        builder: (detail) => RefreshIndicator(
          color: AppColors.teal,
          onRefresh: c.load,
          child: _CityBody(controller: c, detail: detail),
        ),
      ),
    );
  }
}

class _CityBody extends StatelessWidget {
  const _CityBody({required this.controller, required this.detail});

  final CityController controller;
  final CityDetail detail;

  @override
  Widget build(BuildContext context) {
    final r = detail.summary.rating;
    final hasTrend = detail.timeOfDay.any((p) => p.score != null);
    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: SampleDataBanner()),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
          sliver: SliverToBoxAdapter(
            child: RatingHeaderCard(
              caption: 'City WiFi score',
              score: r.score,
              confidence: r.confidence,
              isSample: r.isSample,
              noDataMessage:
                  'Not enough valid measurements to rate ${detail.summary.city.name} yet. '
                  'A venue needs ${RatingConfig.minValidTestsPerVenue}+ valid WiFi tests to count.',
              stats: [
                StatItem(value: '${r.ratedVenueCount}/${detail.summary.venueCount}', label: 'Tested venues'),
                StatItem(value: '${r.validTestCount}', label: 'Valid tests'),
                StatItem(value: r.lastUpdatedAt == null ? Fmt.dash : Fmt.relative(r.lastUpdatedAt), label: 'Updated'),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(child: _CategoryCoverage(rating: r)),
        SliverToBoxAdapter(
          child: SectionHeader(
            title: 'Area-wise performance',
            subtitle: Fmt.count(detail.areas.length, 'locality', 'localities'),
          ),
        ),
        SliverPadding(
          padding: AppSpacing.pagePadding,
          sliver: SliverList.separated(
            itemCount: detail.areas.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (_, i) =>
                AreaListCard(summary: detail.areas[i], onTap: () => AppNav.area(detail.areas[i].area.id)),
          ),
        ),
        const SliverToBoxAdapter(
          child: SectionHeader(title: 'Performance by time of day', subtitle: 'Average score of valid tests, IST'),
        ),
        SliverPadding(
          padding: AppSpacing.pagePadding,
          sliver: SliverToBoxAdapter(
            child: AppCard(
              child: hasTrend
                  ? Column(
                      children: [
                        TrendBars(points: detail.timeOfDay),
                        const TrendLegend(),
                      ],
                    )
                  : const EmptyView(
                      compact: true,
                      icon: Icons.insights_outlined,
                      title: 'Not enough measurements for trends',
                      message: 'Time-of-day charts appear once there are enough valid tests.',
                    ),
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SectionHeader(title: 'Venues')),
        SliverToBoxAdapter(
          child: Obx(() => CategoryFilterBar(selected: controller.filter.value, onSelected: controller.filter.call)),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
        Obx(() {
          final venues = controller.filteredVenues;
          if (venues.isEmpty) {
            return SliverToBoxAdapter(
              child: Padding(
                padding: AppSpacing.pagePadding,
                child: AppCard(
                  child: EmptyView(
                    compact: true,
                    title: 'No ${controller.filter.value.label.toLowerCase()} listed here yet',
                  ),
                ),
              ),
            );
          }
          return SliverPadding(
            padding: AppSpacing.pagePadding,
            sliver: SliverList.separated(
              itemCount: venues.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, i) => VenueListCard(summary: venues[i], onTap: () => AppNav.venue(venues[i].venue.id)),
            ),
          );
        }),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
      ],
    );
  }
}

class _CategoryCoverage extends StatelessWidget {
  const _CategoryCoverage({required this.rating});

  final AggregateRating rating;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Category coverage',
          subtitle: 'Categories without data are excluded, not scored zero',
        ),
        Padding(
          padding: AppSpacing.pagePadding,
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            child: Column(
              children: [
                for (final g in CategoryGroup.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(child: Text(g.label, style: text.bodyLarge)),
                        Text(
                          '${(RatingConfig.categoryGroupWeights[g]! * 100).round()}% weight',
                          style: text.labelSmall,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        SizedBox(
                          width: 92,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: rating.groupScores[g] == null
                                ? Text('No data', style: text.labelLarge!.copyWith(color: AppColors.textMuted))
                                : Text(
                                    '${rating.groupScores[g]}/100',
                                    style: text.labelLarge!.copyWith(
                                      color: RatingConfig.bandFor(rating.groupScores[g]).color,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
