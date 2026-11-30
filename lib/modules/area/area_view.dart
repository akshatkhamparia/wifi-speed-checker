import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/constants/rating_config.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/entity_cards.dart';
import '../../core/widgets/favorite_button.dart';
import '../../core/widgets/rating_header.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/summaries.dart';
import '../../data/models/user.dart';
import 'area_controller.dart';

class AreaView extends StatelessWidget {
  const AreaView({super.key, required this.areaId});

  final String areaId;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AreaController>(tag: areaId);
    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          final d = c.state.data.value;
          return d == null
              ? const Text('Locality')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.summary.area.name),
                    Text(d.cityName, style: Theme.of(context).textTheme.bodySmall),
                  ],
                );
        }),
        actions: [
          Obx(() {
            final d = c.state.data.value;
            if (d == null) return const SizedBox.shrink();
            return FavoriteButton(
              favorite: Favorite(
                type: FavoriteType.area,
                entityId: d.summary.area.id,
                title: d.summary.area.name,
                subtitle: d.cityName,
              ),
            );
          }),
        ],
      ),
      body: LoadStateView<AreaDetail>(
        state: c.state,
        onRetry: c.load,
        builder: (d) {
          final r = d.summary.rating;
          return ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
            children: [
              const SampleDataBanner(),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 0),
                child: RatingHeaderCard(
                  caption: 'Locality WiFi score',
                  score: r.score,
                  confidence: r.confidence,
                  isSample: r.isSample,
                  noDataMessage:
                      'Not enough valid measurements in ${d.summary.area.name} yet. '
                      'A venue needs ${RatingConfig.minValidTestsPerVenue}+ valid WiFi tests to count.',
                  stats: [
                    StatItem(value: '${r.ratedVenueCount}/${d.summary.venueCount}', label: 'Tested venues'),
                    StatItem(value: '${r.validTestCount}', label: 'Valid tests'),
                    StatItem(value: d.summary.area.pinCode ?? Fmt.dash, label: 'PIN code'),
                  ],
                ),
              ),
              SectionHeader(title: 'Venues', subtitle: Fmt.count(d.venues.length, 'listed venue')),
              if (d.venues.isEmpty)
                const Padding(
                  padding: AppSpacing.pagePadding,
                  child: AppCard(
                    child: EmptyView(
                      compact: true,
                      title: 'No venues listed in this locality yet',
                      message: 'Venues will appear here as they are added.',
                    ),
                  ),
                )
              else
                for (final v in d.venues)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.sm),
                    child: VenueListCard(summary: v, showLocation: false, onTap: () => AppNav.venue(v.venue.id)),
                  ),
            ],
          );
        },
      ),
    );
  }
}
