# Architecture (mobile app)

Flutter with **GetX** for state, dependency injection and routing. The UI depends only on interfaces, so the
sample data source can be replaced by the FastAPI backend without touching screens.

```text
lib/
├── main.dart                      # registerDependencies() + runApp
├── app/
│   ├── app.dart                   # GetMaterialApp
│   ├── bindings/initial_binding.dart   # app-wide services; the place to swap in real implementations
│   ├── routes/                    # route names, typed AppNav helpers, GetPage list + per-route bindings
│   └── theme/                     # colours, spacing/radius scale, ThemeData
├── core/
│   ├── constants/
│   │   ├── app_config.dart        # --dart-define values (API URL, map tiles)
│   │   └── rating_config.dart     # ALL rating thresholds & weights (single source of truth)
│   ├── utils/                     # formatters, IST helpers, LoadState, suitability rules
│   └── widgets/                   # reusable UI: score badge/ring, confidence chip, cards, state views, charts
├── data/
│   ├── models/                    # enums, geography, venue, wifi_test, ratings, summaries, user
│   ├── mock/                      # SAMPLE-ONLY: seed data, dataset generator, rating engine mirror
│   └── repositories/              # DiscoveryRepository interface + SampleDiscoveryRepository
├── modules/                       # one folder per screen: controller + view (+ widgets/)
│   ├── shell/  home/  explore/  speed_test/  favorites/  profile/
│   └── city/  area/  venue/  search/  authentication/
└── services/                      # app-wide state: auth, favorites, location, connectivity, speed test, demo
```

## Layers

| Layer | Rule |
|---|---|
| **Views** | Stateless widgets. Read controller state with `Obx`. No data access. |
| **Controllers** | One per screen. Call repositories/services and hold a `LoadState<T>` (loading, success, empty or error). |
| **Repositories** | `DiscoveryRepository` is the only way screens get cities, areas, venues and ratings. |
| **Services** | Long-lived app state (`GetxService`, registered `permanent`). |

Every data screen renders through `LoadStateView`, so loading, error with retry, empty and success states are
consistent across the app.

## Routing

| Route | Screen | Argument |
|---|---|---|
| `/` | Shell (bottom navigation, 5 tabs) | — |
| `/city` | City dashboard | city id |
| `/area` | Locality | area id |
| `/venue` | Venue detail | venue id |
| `/search` | Search | — |
| `/sign-in` | Sign-in (preview) | — |

Detail controllers are tagged with their entity id, so screens of the same type can be stacked. Shell tabs are
built on first visit and then kept alive in an `IndexedStack`.

## Ratings

The **backend will own rating calculation.** The app only needs display thresholds (`RatingConfig`) for marker
colours and suitability labels.

To make the sample data internally consistent, `data/mock/sample_rating_engine.dart` mirrors the blueprint's
model, using the weights and thresholds in `RatingConfig`:

- **Venue score:** six metrics, each normalised to 0–100 (log-scaled speeds, linear inverse for latency, jitter
  and loss), weighted 20/15/20/15/15/15. A missing metric is excluded and the remaining weights are renormalised.
  Download and latency are required.
- **Validity:** only `TestStatus.valid` WiFi tests from the last 90 days count, and a venue needs at least 3.
- **Recency:** per-test scores are averaged with a 30-day half-life weight.
- **City and area scores:** each rated venue counts once. Venue scores are averaged per category group, then
  weighted by hotels 35%, cafés & restaurants 35%, coworking 20%, public WiFi 10%. Missing groups are dropped and
  the weights renormalised. Untested venues are ignored.
- **Confidence:** computed separately from the score (test count, contributors and venue count).
- **Trends:** time-of-day buckets use IST. A bucket with fewer than 3 tests is not charted.

When the backend lands, delete `data/mock/` usage from `initial_binding.dart`. The engine file can serve as a
reference test oracle for the Python implementation.

## Plugging in the backend

1. Add `dio`, then create `data/providers/api_client.dart`, configured from `AppConfig.apiBaseUrl`.
2. Implement `ApiDiscoveryRepository implements DiscoveryRepository`, mapping `/api/v1/cities`, `/areas`,
   `/venues`, `/venues/{id}/history` and so on to the existing models.
3. In `registerDependencies()`, register it when `AppConfig.hasBackend` is true.
4. Replace `SimulatedSpeedTestService` with a real `SpeedTestService`: server-issued session, then download,
   upload, latency, jitter and packet loss against controlled endpoints.
5. Replace `ConnectivityService` (simulated) and `LocationService` (manual city) with platform implementations
   (`connectivity_plus`, `geolocator`) plus permission handling.
6. Replace `AuthService` with Firebase Authentication, and sync `FavoritesService` through `/api/v1/favorites`.

## Dependencies

| Package | Why |
|---|---|
| `get` | State management, DI and routing (blueprint requirement) |
| `google_fonts` (^8) | Inter typeface. Pinned to 8.x because 9.x uses `material_ui` types that are incompatible with this Flutter SDK's `TextTheme`. |
| `flutter_map` + `latlong2` | Interactive map with no API key. The tile source is configurable, so Mappls or Google tiles can be swapped in. |

Deferred until needed: `dio`, `get_storage`, `geolocator`, `connectivity_plus`, `firebase_*`.

## Testing

```bash
flutter test
```

- `test/sample_rating_engine_test.dart`: normalisation, missing metrics, exclusions, recency, anti-dominance,
  renormalisation, trends.
- `test/sample_data_test.dart`: dataset invariants (no scores in launch mode, sample flags, minimum tests) and
  repository sorting, filters, search and errors.
- `test/widget/app_flow_test.dart`: drives the real app at 360×800 (layout overflows fail the test). Covers all
  tabs, the detail screens scrolled end to end, empty and error states, the speed-test flow, Explore list and
  filters, and sign-in plus saving.
