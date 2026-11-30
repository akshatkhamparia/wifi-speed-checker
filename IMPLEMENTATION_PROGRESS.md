# Implementation progress

Only items that are implemented **and** verified are ticked.

## Static frontend preview (current stage)

### Setup
- [x] Workspace inspected (empty folder; Flutter 3.47.3 / Dart 3.13.3 available)
- [x] Flutter project created (`wifi_india`, Android + iOS, org `in.wifiindia`)
- [x] Modular structure (`app/`, `core/`, `data/`, `modules/`, `services/`)
- [x] Lints (`flutter_lints`), formatting at 120 columns
- [x] Build-time config template (`dart_defines.example.json`); local config git-ignored
- [x] App display name "WiFi India"; Android INTERNET permission
- [ ] Git repository (deliberately skipped for now)

### Design system
- [x] Blueprint palette, Inter typeface, spacing and radius scale, Material 3 theme with no default purple
- [x] Reusable widgets: score badge/ring, confidence chip, SAMPLE tag, cards, section header, filter bar,
      trend bars, metric grid, favourite button, state views
- [x] Loading, empty, error and retry states via `LoadState` and `LoadStateView`

### Screens
- [x] Bottom navigation: Home, Explore, Test, Saved, Profile
- [x] Home: header, city picker, search, popular cities, ranking, unranked cities, four venue carousels,
      ratings explainer
- [x] City dashboard: score, confidence, stats, category coverage, localities, time-of-day trend, venues by
      category
- [x] Locality page
- [x] Explore: map with coloured markers, legend, city/category/score filters, map/list toggle, selected-venue card
- [x] Venue detail: info, WiFi availability and access, rating, six metrics, suitability, daily/weekly/peak-hour
      history, verification
- [x] Speed test: connection type, mobile-data warning, venue picker, location consent, live gauge, results,
      eligibility explanation
- [x] Saved: signed-out prompt, empty state, grouped list, remove
- [x] Profile: guest/account, contributions, notification preferences, preview settings, privacy, sign-out,
      delete-account notice
- [x] Search (cities, localities, PIN codes, venues)
- [x] Preview sign-in

### Data (sample only)
- [x] Real geography: 9 states, 10 cities, 36 localities with PIN codes
- [x] 43 fictional sample venues with generated tests, including mobile-data and failed tests that are excluded
- [x] Sample ratings computed from tests using the blueprint model (`RatingConfig`)
- [x] Launch-state mode (no measurements); expansion cities always show insufficient data
- [x] `DiscoveryRepository` interface, ready for an API implementation

### Verification
- [x] `flutter analyze`: no issues
- [x] `flutter test`: 42/42 passing (33 unit, 9 widget at 360×800)
- [x] `flutter build apk --debug`: builds successfully

## Test results

| Date | Command | Result |
|---|---|---|
| 2026-11-27 | `flutter analyze` | No issues found |
| 2026-11-27 | `flutter test` | 42 passed, 0 failed |
| 2026-11-27 | `flutter build apk --debug` | Built `build/app/outputs/flutter-apk/app-debug.apk` (before the manifest label/permission edit; re-run to include it) |

## Known limitations

- Speed test, connection type, location and sign-in are **simulated**; nothing is submitted anywhere.
- Favourites and notification preferences are in memory and reset when the app restarts.
- The map uses public OpenStreetMap tiles (development only), and the Explore map view needs network access.
- No dark theme yet (the blueprint specifies the light palette only).
- iOS build not verified on this machine (Windows); requires macOS/Xcode.
