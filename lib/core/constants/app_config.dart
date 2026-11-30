/// Build-time configuration, supplied with `--dart-define` or
/// `--dart-define-from-file=dart_defines.json` (see dart_defines.example.json).
///
/// Never hard-code secrets or environment URLs elsewhere in the app.
abstract final class AppConfig {
  static const environment = String.fromEnvironment('APP_ENV', defaultValue: 'development');

  /// Backend base URL. Empty until the FastAPI backend exists — the app then
  /// uses the bundled sample data source.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Map tiles. Defaults to OpenStreetMap for development only; switch to a
  /// licensed provider (Mappls / Google / MapTiler) before production, per
  /// the OSM tile usage policy.
  static const mapTileUrl = String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  );
  static const mapAttribution = String.fromEnvironment('MAP_ATTRIBUTION', defaultValue: 'OpenStreetMap contributors');

  /// Package name sent as User-Agent to tile servers.
  static const mapUserAgentPackage = 'in.wifiindia.wifi_india';

  static bool get hasBackend => apiBaseUrl.isNotEmpty;
}
