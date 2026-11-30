# WiFi India

*Find reliable WiFi. Anywhere in India.*

A city-first mobile app (Android & iOS) for discovering measured WiFi quality across Indian cities, localities,
hotels, cafés, restaurants and coworking spaces.

> **Status: static frontend preview.** The app runs entirely on a bundled, clearly labelled sample dataset.
> There is no backend, database, authentication provider or real speed-test server yet — those are later phases
> (see [PROJECT_PLAN.md](PROJECT_PLAN.md)). Sample venues are fictional and every sample score is tagged **SAMPLE**.

## Quick start

Requires Flutter 3.47+ (Dart 3.13+).

```bash
flutter pub get
flutter run                 # on a connected device or emulator
flutter test                # unit + widget tests
flutter analyze
```

Optional build-time configuration:

```bash
cp dart_defines.example.json dart_defines.json   # git-ignored
flutter run --dart-define-from-file=dart_defines.json
```

| Key | Purpose | Default |
|---|---|---|
| `APP_ENV` | Environment label shown in Profile → About | `development` |
| `API_BASE_URL` | FastAPI backend base URL (unused until the backend exists) | empty |
| `MAP_TILE_URL` | Map tile template | OpenStreetMap (development only) |
| `MAP_ATTRIBUTION` | Attribution shown on the map | `OpenStreetMap contributors` |

No API keys are needed to run the preview. OpenStreetMap's public tiles are for development only; switch to a
licensed provider (Mappls, Google, MapTiler) before release.

## What's in the preview

| Tab | What works |
|---|---|
| **Home** | City picker, search, popular cities, ranked "Top WiFi cities", unranked cities, top cafés, remote-work hotels, recently tested, reliable WiFi in your city, "How ratings work" |
| **Explore** | Interactive map with score-coloured markers (green/amber/red/grey), city picker, category & score filters, map/list toggle, venue preview card |
| **Test** | Connection type (simulated WiFi / mobile data), venue selection, location consent, animated **simulated** test, results with an explanation of whether it would count toward a rating |
| **Saved** | Sign-in prompt, saved cities/localities/venues, swipe or tap to remove |
| **Profile** | Guest/preview account, contributions, notification preferences, preview settings, privacy, sign-out |

Plus City dashboard (score, confidence, category coverage, localities, time-of-day trend, venues by category),
Locality page, Venue detail (measurements, suitability, daily/weekly/peak-hour history, verification), Search and
a preview Sign-in screen.

### Preview settings (Profile tab)

- **Show sample data**: turn off to see the real launch state, where nothing is measured yet and every score
  reads "Not enough data".
- **Simulate network errors**: every data request fails, so you can review the error and retry states.

## Data honesty rules

These come from the product blueprint and the code enforces them:

- No fabricated ratings for real places. Sample venues are fictional and labelled; geography (states, cities,
  localities, PIN codes) is real reference data.
- Missing data reads "Not enough data" or "--/100", never zero and never perfect.
- The score and its confidence are always shown separately.
- Only valid WiFi tests count. Mobile-data and failed tests are recorded but excluded.
- Nothing is labelled verified or certified unless that status exists.

## Documentation

- [ARCHITECTURE.md](ARCHITECTURE.md): code structure, layers, and how to plug in the backend
- [BACKEND_AND_DATABASE.md](BACKEND_AND_DATABASE.md): spec for the FastAPI backend and PostgreSQL/PostGIS schema
  the app expects
- [PROJECT_PLAN.md](PROJECT_PLAN.md): scope of this preview and the remaining phases
- [IMPLEMENTATION_PROGRESS.md](IMPLEMENTATION_PROGRESS.md): checklist and test results
