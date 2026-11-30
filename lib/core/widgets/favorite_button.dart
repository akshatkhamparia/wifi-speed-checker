import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../data/models/user.dart';
import '../../services/favorites_service.dart';

/// Heart toggle. Prompts sign-in when the user is not logged in.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.favorite});

  final Favorite favorite;

  @override
  Widget build(BuildContext context) {
    final favorites = Get.find<FavoritesService>();
    return Obx(() {
      final saved = favorites.isSaved(favorite.type, favorite.entityId);
      return IconButton(
        tooltip: saved ? 'Remove from saved' : 'Save',
        icon: Icon(saved ? Icons.favorite : Icons.favorite_border, color: saved ? AppColors.error : AppColors.navy),
        onPressed: () {
          if (!favorites.toggle(favorite)) {
            _promptSignIn(context);
            return;
          }
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(saved ? 'Removed from Saved' : 'Saved ${favorite.title}'),
                duration: const Duration(seconds: 2),
              ),
            );
        },
      );
    });
  }

  void _promptSignIn(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Sign in to save places'),
          action: SnackBarAction(label: 'Sign in', textColor: AppColors.paleTeal, onPressed: AppNav.signIn),
        ),
      );
  }
}
