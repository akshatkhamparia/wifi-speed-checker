import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/widgets/entity_cards.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/summaries.dart';
import 'search_controller.dart';

class SearchView extends GetView<AppSearchController> {
  const SearchView({super.key});

  static const _suggestions = ['Bandra', 'Koramangala', 'Café', 'Coworking', 'Pune', '400050'];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: AppSpacing.page),
          child: TextField(
            controller: controller.textController,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: controller.setQuery,
            onSubmitted: (_) => controller.search(),
            decoration: InputDecoration(
              hintText: 'Search city, locality, hotel, café…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: Obx(
                () => controller.hasQuery
                    ? IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close),
                        onPressed: () => controller.setQuery(''),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
      body: Obx(() {
        if (!controller.hasQuery) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              Text('Try searching for', style: text.labelMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final s in _suggestions) ActionChip(label: Text(s), onPressed: () => controller.setQuery(s)),
                ],
              ),
            ],
          );
        }
        return LoadStateView<SearchResults>(
          state: controller.state,
          onRetry: controller.search,
          empty: EmptyView(
            icon: Icons.search_off,
            title: 'No matches for "${controller.query.value.trim()}"',
            message: 'Try a city, locality, PIN code or venue type.',
          ),
          builder: (r) => ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.xxl),
            children: [
              if (r.cities.isNotEmpty) ...[
                _Heading('Cities'),
                for (final c in r.cities) ...[
                  CityRankTile(rank: null, summary: c, onTap: () => AppNav.city(c.city.id)),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
              if (r.areas.isNotEmpty) ...[
                _Heading('Localities'),
                for (final (a, _) in r.areas) ...[
                  AreaListCard(summary: a, onTap: () => AppNav.area(a.area.id)),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
              if (r.venues.isNotEmpty) ...[
                _Heading('Venues'),
                for (final v in r.venues) ...[
                  VenueListCard(summary: v, onTap: () => AppNav.venue(v.venue.id)),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ],
          ),
        );
      }),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(label.toUpperCase(), style: Theme.of(context).textTheme.labelMedium),
    );
  }
}
