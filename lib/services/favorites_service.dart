import 'package:get/get.dart';

import '../data/models/user.dart';
import 'auth_service.dart';

/// Saved cities, areas and venues for the signed-in user.
///
/// Stored in memory for now; will sync via `/api/v1/favorites` once the
/// backend exists. Cleared on sign-out.
class FavoritesService extends GetxService {
  FavoritesService(this._auth);

  final AuthService _auth;
  final items = <Favorite>[].obs;

  @override
  void onInit() {
    super.onInit();
    ever(_auth.user, (user) {
      if (user == null) items.clear();
    });
  }

  bool isSaved(FavoriteType type, String entityId) => items.any((f) => f.type == type && f.entityId == entityId);

  /// Returns `false` if the user must sign in first.
  bool toggle(Favorite favorite) {
    if (!_auth.isSignedIn) return false;
    final index = items.indexWhere((f) => f.key == favorite.key);
    if (index >= 0) {
      items.removeAt(index);
    } else {
      items.insert(0, favorite);
    }
    return true;
  }

  void remove(Favorite favorite) => items.removeWhere((f) => f.key == favorite.key);
}
