import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/utils/load_state.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/entity_cards.dart';
import '../../core/widgets/sheets.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/summaries.dart';
import 'explore_controller.dart';
import 'widgets/venue_map.dart';

class ExploreView extends GetView<ExploreController> {
  const ExploreView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _TopBar(controller: controller),
            Expanded(
              child: Obx(
                () => controller.showMap.value ? _MapMode(controller: controller) : _ListMode(controller: controller),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Obx(() {
        final map = controller.showMap.value;
        if (map && controller.selected.value != null) return const SizedBox.shrink();
        return FloatingActionButton.extended(
          heroTag: 'explore-toggle',
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          onPressed: controller.showMap.toggle,
          icon: Icon(map ? Icons.view_list : Icons.map_outlined),
          label: Text(map ? 'List' : 'Map'),
        );
      }),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller});

  final ExploreController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
      child: Column(
        children: [
          Padding(
            padding: AppSpacing.pagePadding,
            child: Row(
              children: [
                Expanded(
                  child: SearchLauncher(onTap: AppNav.search, hint: 'Search venues or areas'),
                ),
                const SizedBox(width: AppSpacing.sm),
                Obx(() {
                  final city = controller.city;
                  return OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      backgroundColor: AppColors.surface,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                    ),
                    onPressed: controller.cities.isEmpty
                        ? null
                        : () async {
                            final id = await showCityPicker(
                              context,
                              cities: controller.cities,
                              selectedId: controller.cityId.value,
                            );
                            if (id != null) controller.selectCity(id);
                          },
                    icon: const Icon(Icons.place_outlined, size: 18),
                    label: Text(city?.name ?? 'City'),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Obx(() => CategoryFilterBar(selected: controller.category.value, onSelected: controller.category.call)),
          SizedBox(
            height: 40,
            child: Obx(() {
              final current = controller.scoreFilter.value;
              return ListView(
                scrollDirection: Axis.horizontal,
                padding: AppSpacing.pagePadding,
                children: [
                  for (final f in ScoreFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: Center(
                        child: FilterChip(
                          label: Text(f.label),
                          selected: f == current,
                          showCheckmark: false,
                          avatar: f == ScoreFilter.any ? null : const Icon(Icons.star_border, size: 16),
                          onSelected: (_) => controller.scoreFilter.value = f,
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _MapMode extends StatelessWidget {
  const _MapMode({required this.controller});

  final ExploreController controller;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Obx(() {
            final venues = controller.state.data.value ?? const [];
            return VenueMap(
              controller: controller.mapController,
              center: controller.center,
              venues: controller.state.status.value == LoadStatus.success ? venues : const [],
              selectedId: controller.selected.value?.venue.id,
              onVenueTap: controller.selectVenue,
              onMapTap: () => controller.selectVenue(null),
              onReady: controller.onMapReady,
            );
          }),
        ),
        const Positioned(
          top: AppSpacing.sm,
          left: 0,
          right: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SampleDataBanner(margin: EdgeInsets.fromLTRB(AppSpacing.sm, 0, AppSpacing.sm, AppSpacing.sm)),
              Padding(
                padding: EdgeInsets.only(right: AppSpacing.sm),
                child: MapLegend(),
              ),
            ],
          ),
        ),
        Obx(() {
          final status = controller.state.status.value;
          return switch (status) {
            LoadStatus.loading => const Positioned(
              top: 64,
              left: 0,
              right: 0,
              child: Center(child: _Pill(child: LoadingView())),
            ),
            LoadStatus.error => Positioned(
              left: AppSpacing.page,
              right: AppSpacing.page,
              bottom: 96,
              child: AppCard(
                padding: EdgeInsets.zero,
                child: ErrorView(message: controller.state.error.value ?? '', onRetry: controller.load),
              ),
            ),
            LoadStatus.empty => const Positioned(
              left: AppSpacing.page,
              right: AppSpacing.page,
              bottom: 96,
              child: AppCard(
                child: EmptyView(
                  compact: true,
                  title: 'No venues match these filters',
                  message: 'Try another category or score filter.',
                ),
              ),
            ),
            LoadStatus.success => const SizedBox.shrink(),
          };
        }),
        Obx(() {
          final venue = controller.selected.value;
          if (venue == null) return const SizedBox.shrink();
          return Positioned(
            left: AppSpacing.page,
            right: AppSpacing.page,
            bottom: AppSpacing.lg,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Close',
                  onPressed: () => controller.selectVenue(null),
                  icon: const Icon(Icons.close),
                ),
                const SizedBox(height: AppSpacing.xs),
                VenueListCard(summary: venue, onTap: () => AppNav.venue(venue.venue.id)),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _ListMode extends StatelessWidget {
  const _ListMode({required this.controller});

  final ExploreController controller;

  @override
  Widget build(BuildContext context) {
    return LoadStateView<List<VenueSummary>>(
      state: controller.state,
      onRetry: controller.load,
      empty: const EmptyView(title: 'No venues match these filters', message: 'Try another category or score filter.'),
      builder: (venues) {
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, 96),
          itemCount: venues.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (_, i) {
            if (i == 0) return const SampleDataBanner(margin: EdgeInsets.zero);
            final v = venues[i - 1];
            return VenueListCard(summary: v, onTap: () => AppNav.venue(v.venue.id));
          },
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
