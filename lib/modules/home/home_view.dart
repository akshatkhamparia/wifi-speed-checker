import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/entity_cards.dart';
import '../../core/widgets/sheets.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/summaries.dart';
import '../shell/shell_controller.dart';
import 'home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.teal,
        onRefresh: controller.load,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _Header(controller: controller)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Find reliable WiFi.\nAnywhere in India.', style: text.headlineSmall),
                    const SizedBox(height: AppSpacing.lg),
                    SearchLauncher(onTap: AppNav.search),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SampleDataBanner(margin: EdgeInsets.fromLTRB(16, 12, 16, 0))),
            SliverToBoxAdapter(
              child: LoadStateView<HomeData>(
                state: controller.state,
                onRetry: controller.load,
                builder: (data) => _Body(data: data, cityName: controller.cityName),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final HomeController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.sm, 0),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: AppColors.navy, borderRadius: AppRadius.smRadius),
            child: const Icon(Icons.wifi, color: Colors.white, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text('WiFi India', maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleMedium),
          ),
          Obx(() {
            final cities = controller.state.data.value?.cities.map((c) => c.city).toList();
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: TextButton.icon(
                onPressed: cities == null
                    ? null
                    : () async {
                        final id = await showCityPicker(context, cities: cities, selectedId: controller.cityId);
                        if (id != null) controller.selectCity(id);
                      },
                icon: const Icon(Icons.place_outlined, size: 18),
                label: Text(controller.cityName, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            );
          }),
          IconButton(
            tooltip: 'Profile',
            onPressed: () => Get.find<ShellController>().select(AppTab.profile),
            icon: const CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.paleTeal,
              child: Icon(Icons.person_outline, size: 18, color: AppColors.teal),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data, required this.cityName});

  final HomeData data;
  final String cityName;

  @override
  Widget build(BuildContext context) {
    final ranked = data.ranked;
    final unranked = data.unranked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Popular cities'),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: AppSpacing.pagePadding,
            itemCount: data.cities.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (_, i) => CityCard(summary: data.cities[i], onTap: () => AppNav.city(data.cities[i].city.id)),
          ),
        ),
        const SectionHeader(title: 'Top WiFi cities', subtitle: 'Ranked by measured WiFi quality'),
        Padding(
          padding: AppSpacing.pagePadding,
          child: Column(
            children: [
              if (ranked.isEmpty)
                const AppCard(
                  child: EmptyView(
                    compact: true,
                    icon: Icons.leaderboard_outlined,
                    title: 'No city has enough data yet',
                    message: 'Rankings appear once venues have enough valid WiFi tests.',
                  ),
                ),
              for (var i = 0; i < ranked.length && i < 5; i++) ...[
                CityRankTile(rank: i + 1, summary: ranked[i], onTap: () => AppNav.city(ranked[i].city.id)),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (unranked.isNotEmpty) ...[const SizedBox(height: AppSpacing.xs), _UnrankedCities(cities: unranked)],
            ],
          ),
        ),
        _VenueCarousel(title: 'Top-rated cafés', venues: data.topCafes, emptyTitle: 'No rated cafés yet'),
        _VenueCarousel(
          title: 'Best hotels for remote work',
          subtitle: 'Fast upload, low latency and jitter',
          venues: data.remoteWorkHotels,
          emptyTitle: 'No hotels meet the remote-work bar yet',
        ),
        _VenueCarousel(title: 'Recently tested', venues: data.recentlyTested, emptyTitle: 'No tests yet'),
        _VenueCarousel(
          title: 'Reliable WiFi in $cityName',
          subtitle: 'Closest to the city centre · GPS coming later',
          venues: data.nearby,
          emptyTitle: 'No reliable venues rated in $cityName yet',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.page, AppSpacing.xxl),
          child: AppCard(
            color: AppColors.paleTeal,
            onTap: () => showHowRatingsWork(context),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: AppColors.teal),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('How ratings work', style: Theme.of(context).textTheme.titleSmall),
                      Text(
                        'Measured from validated WiFi tests. Confidence shown separately.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.teal),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _UnrankedCities extends StatelessWidget {
  const _UnrankedCities({required this.cities});

  final List<CitySummary> cities;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Not enough data yet', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final c in cities)
              ActionChip(
                label: Text(c.city.name),
                avatar: const Icon(Icons.hourglass_empty, size: 16, color: AppColors.textMuted),
                onPressed: () => AppNav.city(c.city.id),
              ),
          ],
        ),
      ],
    );
  }
}

class _VenueCarousel extends StatelessWidget {
  const _VenueCarousel({required this.title, required this.venues, required this.emptyTitle, this.subtitle});

  final String title;
  final String? subtitle;
  final List<VenueSummary> venues;
  final String emptyTitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title, subtitle: subtitle),
        if (venues.isEmpty)
          Padding(
            padding: AppSpacing.pagePadding,
            child: AppCard(
              child: EmptyView(
                compact: true,
                title: emptyTitle,
                message: 'Run a speed test at a venue to contribute.',
                actionLabel: 'Run a test',
                onAction: () => Get.find<ShellController>().select(AppTab.test),
              ),
            ),
          )
        else
          SizedBox(
            height: 168,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: AppSpacing.pagePadding,
              itemCount: venues.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, i) =>
                  VenueCarouselCard(summary: venues[i], onTap: () => AppNav.venue(venues[i].venue.id)),
            ),
          ),
      ],
    );
  }
}
