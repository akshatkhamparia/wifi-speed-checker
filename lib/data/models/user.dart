class AppUser {
  const AppUser({required this.id, required this.name, required this.email});

  final String id;
  final String name;
  final String email;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

enum FavoriteType { city, area, venue }

class Favorite {
  const Favorite({required this.type, required this.entityId, required this.title, required this.subtitle});

  final FavoriteType type;
  final String entityId;
  final String title;
  final String subtitle;

  String get key => '${type.name}:$entityId';
}
