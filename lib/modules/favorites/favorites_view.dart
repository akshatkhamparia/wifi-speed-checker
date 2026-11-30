import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/user.dart';
import '../../services/auth_service.dart';
import '../../services/favorites_service.dart';
import '../shell/shell_controller.dart';

class FavoritesView extends StatelessWidget {
  const FavoritesView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthService>();
    final favorites = Get.find<FavoritesService>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: Obx(() {
        if (!auth.isSignedIn) {
          return EmptyView(
            icon: Icons.favorite_border,
            title: 'Save cities and venues',
            message: 'Sign in to keep your favourite places in one list.',
            actionLabel: 'Sign in',
            onAction: AppNav.signIn,
          );
        }
        final items = favorites.items;
        if (items.isEmpty) {
          return EmptyView(
            icon: Icons.favorite_border,
            title: 'Nothing saved yet',
            message: 'Tap the heart on a city, locality or venue to save it here.',
            actionLabel: 'Explore cities',
            onAction: () => Get.find<ShellController>().select(AppTab.home),
          );
        }
        return ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            for (final type in FavoriteType.values)
              if (items.any((f) => f.type == type)) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.lg, AppSpacing.page, AppSpacing.sm),
                  child: Text(_heading(type), style: text.labelMedium),
                ),
                for (final f in items.where((f) => f.type == type))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.sm),
                    child: Dismissible(
                      key: ValueKey(f.key),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => favorites.remove(f),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: AppSpacing.xl),
                        decoration: BoxDecoration(color: AppColors.errorSoft, borderRadius: AppRadius.cardRadius),
                        child: const Icon(Icons.delete_outline, color: AppColors.error),
                      ),
                      child: _FavoriteTile(favorite: f, onRemove: () => favorites.remove(f)),
                    ),
                  ),
              ],
          ],
        );
      }),
    );
  }

  static String _heading(FavoriteType t) => switch (t) {
    FavoriteType.city => 'CITIES',
    FavoriteType.area => 'LOCALITIES',
    FavoriteType.venue => 'VENUES',
  };
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.favorite, required this.onRemove});

  final Favorite favorite;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final icon = switch (favorite.type) {
      FavoriteType.city => Icons.location_city_outlined,
      FavoriteType.area => Icons.place_outlined,
      FavoriteType.venue => Icons.storefront_outlined,
    };
    return AppCard(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.xs, AppSpacing.sm),
      onTap: () => switch (favorite.type) {
        FavoriteType.city => AppNav.city(favorite.entityId),
        FavoriteType.area => AppNav.area(favorite.entityId),
        FavoriteType.venue => AppNav.venue(favorite.entityId),
      },
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: AppColors.paleTeal, borderRadius: AppRadius.mdRadius),
            child: Icon(icon, color: AppColors.teal, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(favorite.title, style: text.titleSmall),
                Text(favorite.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove',
            onPressed: onRemove,
            icon: const Icon(Icons.favorite, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
