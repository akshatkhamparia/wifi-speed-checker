# Backend and database specification

**Status: not built yet.** The mobile app currently runs on a bundled sample dataset (see
[ARCHITECTURE.md](ARCHITECTURE.md)). This document defines the FastAPI backend and PostgreSQL/PostGIS database
the existing frontend expects, so it can replace `SampleDiscoveryRepository` and the simulated services without
any screen changes.

Source of truth for product rules: the *WiFi India – Complete Product & Development Blueprint*. Where this
document and the blueprint disagree, the blueprint wins; update this file.

---

## 1. Goals and non-negotiable rules

The backend owns **all** rating calculation and test validation. The app only displays what the API returns.

| Rule (from the blueprint) | What the backend must do |
|---|---|
| No fabricated ratings | Ratings are only ever derived from stored, validated `wifi_tests`. No manual score fields, no seeded scores in production. |
| Missing data is not zero | Return `score: null` and `confidence: "insufficient"` when the minimums are not met. Never default to 0 or 100. |
| Score and confidence are separate | Every rating object carries both `score` and `confidence`. |
| Only valid WiFi tests count | A test counts only if `status = 'valid'` **and** `connection_type = 'wifi'`. Mobile-data and failed tests are stored but excluded. |
| No false "verified"/"certified" | `verification_status` is derived from evidence (section 6.4), never set by hand. There is no "certified" status at all. |
| Privacy | Never store WiFi passwords. Never store raw SSIDs or MAC/BSSID addresses. Location is optional and consented. |
| Secrets | All credentials come from environment variables / a secret manager. Nothing in source control. |
| No silent fakes | If a real integration (Firebase, test server) is not configured, the endpoint fails clearly; it never returns invented data. |

---

## 2. Technology stack

| Concern | Choice | Notes |
|---|---|---|
| API | **FastAPI** (Python 3.12) | Async; OpenAPI docs at `/docs` (disabled in production) |
| Validation | **Pydantic v2** | Request/response schemas, settings via `pydantic-settings` |
| Database | **PostgreSQL 16 + PostGIS 3.4** | `geography(Point, 4326)` for all coordinates |
| ORM / migrations | **SQLAlchemy 2.0** (async, `asyncpg`) + **Alembic** | One migration per schema change |
| Cache / rate limiting | **Redis 7** | Response cache for read endpoints, per-user rate limits, test-session nonces |
| Background jobs | **arq** (Redis-backed) | Rating recomputation, nightly recency refresh, data retention |
| Auth | **Firebase Authentication** | Backend verifies ID tokens with `firebase-admin` |
| Push | **Firebase Cloud Messaging** | Later phase (notification preferences already exist in the UI) |
| Speed-test endpoints | Separate lightweight service (FastAPI or Go) on dedicated hosts | Must not share CPU/bandwidth with the API |
| Tests | **pytest**, `pytest-asyncio`, `httpx`, **testcontainers** (real Postgres+PostGIS) | |
| Lint/format | **ruff**, **mypy** (strict on `app/services`) | |
| Local dev | **Docker Compose** (api, db, redis, worker) | |

---

## 3. Backend repository layout

```text
backend/
├── pyproject.toml
├── alembic.ini
├── docker-compose.yml           # api, db (postgis/postgis:16-3.4), redis, worker
├── .env.example                 # every variable, no real values
├── alembic/versions/            # migrations
├── app/
│   ├── main.py                  # FastAPI app, routers, middleware, exception handlers
│   ├── core/
│   │   ├── config.py            # Settings (pydantic-settings) — all env vars
│   │   ├── rating_config.py     # ALL weights/thresholds (mirror of lib/core/constants/rating_config.dart)
│   │   ├── security.py          # Firebase token verification, current_user dependency
│   │   ├── errors.py            # ApiError, NotFound, error envelope
│   │   └── time.py              # IST helpers (Asia/Kolkata)
│   ├── db/
│   │   ├── session.py           # async engine + session dependency
│   │   └── models/              # SQLAlchemy models (one file per aggregate)
│   ├── schemas/                 # Pydantic response/request models (match Dart models)
│   ├── api/v1/
│   │   ├── cities.py  areas.py  venues.py  search.py  home.py
│   │   ├── wifi_tests.py        # start session, submit result
│   │   ├── me.py  favorites.py  submissions.py  config.py
│   ├── services/
│   │   ├── scoring_service.py   # normalisation + venue score (port of sample_rating_engine.dart)
│   │   ├── aggregation_service.py  # area/city ratings
│   │   ├── trends_service.py    # daily / weekly / time-of-day
│   │   ├── validation_service.py   # test acceptance rules
│   │   ├── verification_service.py # verification_status derivation
│   │   └── search_service.py
│   ├── repositories/            # SQL queries (PostGIS, full-text search)
│   └── workers/
│       ├── tasks.py             # recompute_venue, recompute_area, recompute_city, nightly_refresh, retention
│       └── settings.py
├── seeds/
│   ├── geography.py             # states, cities, areas (real reference data)
│   └── dev_fixtures.py          # DEV ONLY: fictional venues + generated tests, is_sample = true
└── tests/
    ├── unit/                    # scoring, aggregation, validation (oracle cases from the Dart tests)
    ├── integration/             # API + real database
    └── fixtures/
```

---

## 4. Database schema

### 4.1 Entity overview

```text
states 1──* cities 1──* areas 1──* venues 1──* wifi_tests *──1 users
                │           │          │            │
                │           │          │            └──1 test_sessions *──1 test_servers
                │           │          └──1 venue_ratings        (computed cache)
                │           └──1 area_ratings                    (computed cache)
                └──1 city_ratings                                (computed cache)

users 1──* favorites            (entity_type + entity_id → city | area | venue)
users 1──1 notification_preferences
users 1──* device_tokens
users 1──* venue_submissions
```

`*_ratings` tables are **derived caches**. They can be dropped and rebuilt from `wifi_tests` at any time. Nothing
writes a score anywhere else.

### 4.2 Identifiers

| Entity | ID | Example | Why |
|---|---|---|---|
| State, city, area | Text slug (stable) | `mh`, `mumbai`, `mumbai-bandra` | Same IDs as the app's seed data; readable in URLs and favourites |
| Venue, test, user, session | UUID v7 (as string in JSON) | `0192f0c1-…` | Unguessable, time-ordered |

The app treats every ID as an opaque string, so this needs no frontend change.

### 4.3 Enumerated types

Stored as PostgreSQL enums, sent over the API as `snake_case` strings. The Dart client maps them to its enums
(section 8.2).

```sql
CREATE TYPE venue_category AS ENUM (
  'hotel', 'budget_hotel', 'luxury_hotel', 'cafe', 'restaurant',
  'coworking', 'library', 'airport_lounge', 'public_wifi'
);
CREATE TYPE category_group AS ENUM ('hotels', 'cafes_restaurants', 'coworking', 'public_wifi');
CREATE TYPE wifi_access_type AS ENUM ('free', 'paid', 'complimentary_with_conditions', 'unknown');
CREATE TYPE verification_status AS ENUM (
  'unverified', 'location_matched', 'wifi_confirmed',
  'venue_association_verified', 'independently_monitored'
);
CREATE TYPE confidence_level AS ENUM ('high', 'medium', 'low', 'insufficient');
CREATE TYPE connection_type AS ENUM ('wifi', 'mobile', 'none');
CREATE TYPE test_status AS ENUM ('valid', 'failed', 'excluded');
CREATE TYPE exclusion_reason AS ENUM (
  'mobile_data', 'no_venue', 'no_location', 'too_far_from_venue', 'low_location_accuracy',
  'session_invalid', 'session_expired', 'implausible_values', 'rate_limited', 'duplicate', 'incomplete'
);
CREATE TYPE favorite_type AS ENUM ('city', 'area', 'venue');
CREATE TYPE venue_state AS ENUM ('active', 'temporarily_closed', 'permanently_closed', 'hidden');
CREATE TYPE submission_kind AS ENUM ('new_venue', 'correction', 'closed');
CREATE TYPE submission_state AS ENUM ('pending', 'approved', 'rejected');
```

The category → group mapping lives in code (`rating_config.py`), matching `VenueCategory.group` in Dart:

| Group | Categories |
|---|---|
| `hotels` | `hotel`, `budget_hotel`, `luxury_hotel` |
| `cafes_restaurants` | `cafe`, `restaurant` |
| `coworking` | `coworking`, `library` |
| `public_wifi` | `airport_lounge`, `public_wifi` |

### 4.4 Tables (DDL)

```sql
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pg_trgm;   -- fuzzy search on names

-- ---------------------------------------------------------------- geography
CREATE TABLE states (
  id          text PRIMARY KEY,                 -- 'mh'
  name        text NOT NULL,                    -- 'Maharashtra'
  code        char(2) NOT NULL UNIQUE           -- 'MH'
);

CREATE TABLE cities (
  id              text PRIMARY KEY,             -- 'mumbai'
  state_id        text NOT NULL REFERENCES states(id),
  name            text NOT NULL,
  location        geography(Point, 4326) NOT NULL,
  is_launch_city  boolean NOT NULL DEFAULT false,
  is_listed       boolean NOT NULL DEFAULT true,
  created_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX cities_state_idx ON cities(state_id);
CREATE INDEX cities_name_trgm ON cities USING gin (name gin_trgm_ops);

CREATE TABLE areas (
  id          text PRIMARY KEY,                 -- 'mumbai-bandra'
  city_id     text NOT NULL REFERENCES cities(id),
  name        text NOT NULL,
  pin_code    char(6),                          -- primary PIN; NULL if unknown
  location    geography(Point, 4326) NOT NULL,  -- centroid
  boundary    geography(MultiPolygon, 4326),    -- optional, for point-in-area matching
  created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX areas_city_idx ON areas(city_id);
CREATE INDEX areas_pin_idx ON areas(pin_code);
CREATE INDEX areas_name_trgm ON areas USING gin (name gin_trgm_ops);
CREATE INDEX areas_boundary_gix ON areas USING gist (boundary);

-- ------------------------------------------------------------------- venues
CREATE TABLE venues (
  id                   uuid PRIMARY KEY,
  city_id              text NOT NULL REFERENCES cities(id),
  area_id              text NOT NULL REFERENCES areas(id),
  name                 text NOT NULL,
  category             venue_category NOT NULL,
  address              text NOT NULL,
  location             geography(Point, 4326) NOT NULL,
  -- NULL = not verified either way. Set to true only from WiFi test evidence.
  wifi_available       boolean,
  wifi_access_type     wifi_access_type NOT NULL DEFAULT 'unknown',
  -- Derived (section 6.4); written only by verification_service.
  verification_status  verification_status NOT NULL DEFAULT 'unverified',
  state                venue_state NOT NULL DEFAULT 'active',
  source               text NOT NULL,           -- 'admin', 'submission:<id>', 'import:<dataset>'
  external_ref         text,                    -- e.g. maps provider place id
  is_sample            boolean NOT NULL DEFAULT false,  -- dev fixtures only; must be false in production
  created_at           timestamptz NOT NULL DEFAULT now(),
  updated_at           timestamptz NOT NULL DEFAULT now(),
  UNIQUE (external_ref)
);
CREATE INDEX venues_city_idx ON venues(city_id) WHERE state = 'active';
CREATE INDEX venues_area_idx ON venues(area_id) WHERE state = 'active';
CREATE INDEX venues_category_idx ON venues(category);
CREATE INDEX venues_location_gix ON venues USING gist (location);
CREATE INDEX venues_name_trgm ON venues USING gin (name gin_trgm_ops);

-- -------------------------------------------------------------------- users
CREATE TABLE users (
  id            uuid PRIMARY KEY,
  firebase_uid  text NOT NULL UNIQUE,
  display_name  text,
  email         text,                           -- from the verified token; never sold or shown publicly
  created_at    timestamptz NOT NULL DEFAULT now(),
  last_seen_at  timestamptz
);

-- Stable pseudonymous contributor ID. Survives account deletion so contributor
-- counts stay correct, but cannot be linked back to a person once user_id is NULL.
CREATE TABLE contributors (
  id         uuid PRIMARY KEY,
  user_id    uuid UNIQUE REFERENCES users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------- speed tests
CREATE TABLE test_servers (
  id          text PRIMARY KEY,                 -- 'mum-1'
  label       text NOT NULL,                    -- 'Mumbai · Test server 1' (shown as testServer)
  region      text NOT NULL,
  base_url    text NOT NULL,
  location    geography(Point, 4326),
  is_active   boolean NOT NULL DEFAULT true
);

-- Server-issued session. A result without a valid, unused session never counts.
CREATE TABLE test_sessions (
  id              uuid PRIMARY KEY,
  contributor_id  uuid NOT NULL REFERENCES contributors(id),
  venue_id        uuid REFERENCES venues(id),
  server_id       text NOT NULL REFERENCES test_servers(id),
  nonce_hash      bytea NOT NULL,               -- SHA-256 of the nonce given to the client
  created_at      timestamptz NOT NULL DEFAULT now(),
  expires_at      timestamptz NOT NULL,         -- created_at + 5 minutes
  used_at         timestamptz
);
CREATE INDEX test_sessions_contributor_idx ON test_sessions(contributor_id, created_at DESC);

-- Raw measurements. Ratings are ALWAYS derived from these, never stored on them.
CREATE TABLE wifi_tests (
  id                    uuid PRIMARY KEY,
  session_id            uuid UNIQUE REFERENCES test_sessions(id),
  venue_id              uuid REFERENCES venues(id),          -- NULL = personal test
  contributor_id        uuid NOT NULL REFERENCES contributors(id),
  server_id             text NOT NULL REFERENCES test_servers(id),
  connection_type       connection_type NOT NULL,
  status                test_status NOT NULL,
  exclusion_reasons     exclusion_reason[] NOT NULL DEFAULT '{}',
  tested_at             timestamptz NOT NULL,                -- UTC, from the server session timeline
  received_at           timestamptz NOT NULL DEFAULT now(),

  download_mbps         real CHECK (download_mbps >= 0),
  upload_mbps           real CHECK (upload_mbps >= 0),
  latency_ms            real CHECK (latency_ms >= 0),
  jitter_ms             real CHECK (jitter_ms >= 0),
  packet_loss_pct       real CHECK (packet_loss_pct BETWEEN 0 AND 100),
  stability_score       real CHECK (stability_score BETWEEN 0 AND 100),
  test_score            real,                               -- per-test score (section 6.1), cached for trends

  -- Location: only with consent. Raw point is coarsened by the retention job (section 9).
  location              geography(Point, 4326),
  location_accuracy_m   real,
  distance_to_venue_m   real,

  -- Optional: HMAC-SHA256(server secret, BSSID). Lets us detect "same network" without storing the MAC.
  network_fingerprint   bytea,

  app_version           text NOT NULL,
  platform              text NOT NULL CHECK (platform IN ('android', 'ios')),
  is_sample             boolean NOT NULL DEFAULT false
);
CREATE INDEX wifi_tests_venue_time_idx ON wifi_tests(venue_id, tested_at DESC)
  WHERE status = 'valid' AND connection_type = 'wifi';
CREATE INDEX wifi_tests_contributor_idx ON wifi_tests(contributor_id, tested_at DESC);

-- ---------------------------------------------------------- computed ratings
CREATE TABLE venue_ratings (
  venue_id                  uuid PRIMARY KEY REFERENCES venues(id) ON DELETE CASCADE,
  score                     smallint CHECK (score BETWEEN 0 AND 100),   -- NULL = not enough data
  confidence                confidence_level NOT NULL,
  median_download_mbps      real,
  median_upload_mbps        real,
  median_latency_ms         real,
  median_jitter_ms          real,
  median_packet_loss_pct    real,
  median_stability_score    real,
  valid_test_count          integer NOT NULL,      -- recent window only
  unique_contributor_count  integer NOT NULL,
  excluded_test_count       integer NOT NULL,      -- all-time mobile-data/failed/excluded
  last_tested_at            timestamptz,
  rating_version            smallint NOT NULL,     -- bump when the formula changes
  computed_at               timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX venue_ratings_score_idx ON venue_ratings(score DESC NULLS LAST);

CREATE TABLE area_ratings (
  area_id            text PRIMARY KEY REFERENCES areas(id) ON DELETE CASCADE,
  score              smallint CHECK (score BETWEEN 0 AND 100),
  confidence         confidence_level NOT NULL,
  rated_venue_count  integer NOT NULL,
  valid_test_count   integer NOT NULL,
  group_scores       jsonb NOT NULL DEFAULT '{}',   -- {"hotels": 82, "coworking": 75}; missing key = no data
  last_updated_at    timestamptz,
  rating_version     smallint NOT NULL,
  computed_at        timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE city_ratings (
  city_id            text PRIMARY KEY REFERENCES cities(id) ON DELETE CASCADE,
  -- same columns as area_ratings
  score              smallint CHECK (score BETWEEN 0 AND 100),
  confidence         confidence_level NOT NULL,
  rated_venue_count  integer NOT NULL,
  valid_test_count   integer NOT NULL,
  group_scores       jsonb NOT NULL DEFAULT '{}',
  last_updated_at    timestamptz,
  rating_version     smallint NOT NULL,
  computed_at        timestamptz NOT NULL DEFAULT now()
);

-- Daily snapshot for long-term history (Phase 8). Optional at MVP.
CREATE TABLE rating_snapshots (
  entity_type  favorite_type NOT NULL,
  entity_id    text NOT NULL,
  day_ist      date NOT NULL,
  score        smallint,
  confidence   confidence_level NOT NULL,
  valid_test_count integer NOT NULL,
  PRIMARY KEY (entity_type, entity_id, day_ist)
);

-- ------------------------------------------------------------ user features
CREATE TABLE favorites (
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  entity_type  favorite_type NOT NULL,
  entity_id    text NOT NULL,                  -- city/area slug or venue uuid
  created_at   timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, entity_type, entity_id)
);

CREATE TABLE notification_preferences (
  user_id               uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  notify_saved_places   boolean NOT NULL DEFAULT true,   -- matches ProfileController defaults
  notify_nearby_venues  boolean NOT NULL DEFAULT false,
  updated_at            timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE device_tokens (
  token        text PRIMARY KEY,               -- FCM token
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  platform     text NOT NULL,
  updated_at   timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE venue_submissions (
  id            uuid PRIMARY KEY,
  user_id       uuid REFERENCES users(id) ON DELETE SET NULL,
  kind          submission_kind NOT NULL,
  venue_id      uuid REFERENCES venues(id),     -- for corrections/closures
  payload       jsonb NOT NULL,                 -- proposed name, category, address, location…
  state         submission_state NOT NULL DEFAULT 'pending',
  reviewed_by   text,
  reviewed_at   timestamptz,
  created_at    timestamptz NOT NULL DEFAULT now()
);
```

### 4.5 Seed data

| Data | Production | Development |
|---|---|---|
| States, cities, areas, PIN codes | **Yes.** Real reference data, ported from `lib/data/mock/sample_seed.dart` (9 states, 10 cities, 36 areas) | Yes |
| Test servers | Yes (real hosts) | One local server |
| Venues | Only real venues added through admin import or approved submissions, **with no ratings** | Fictional venues from `sample_seed.dart`, `is_sample = true` |
| WiFi tests | **Never seeded** | Generated by `dev_fixtures.py`, `is_sample = true` |

A startup check refuses to boot with `APP_ENV=production` if any row has `is_sample = true`.

---

## 5. API

Base path: `/api/v1`. JSON only, `snake_case` keys, ISO 8601 UTC timestamps (`2026-11-27T10:15:00Z`). The app
converts to IST for display.

### 5.1 Conventions

- **Authentication:** `Authorization: Bearer <Firebase ID token>`. Discovery endpoints are public; `/me/*`,
  favourites, submissions and test submission need a token.
- **Errors:** always this envelope, with an HTTP status that matches:

  ```json
  { "error": { "code": "not_found", "message": "City 'atlantis' not found." } }
  ```

  | Status | `code` | App mapping |
  |---|---|---|
  | 400 / 422 | `invalid_request` | `RepositoryException` |
  | 401 | `unauthenticated` | prompts sign-in |
  | 403 | `forbidden` | `RepositoryException` |
  | 404 | `not_found` | `NotFoundException` |
  | 429 | `rate_limited` | `RepositoryException` ("Too many requests, try again shortly") |
  | 5xx | `server_error` | `RepositoryException` → error view with Retry |

- **Pagination** (venue lists): `?limit=50&cursor=<opaque>` → `{ "items": [...], "next_cursor": "..." | null }`.
- **Caching:** public GETs send `Cache-Control: public, max-age=60` and an `ETag`. Ratings change only when the
  worker recomputes, so caches are safe.
- **Versioning:** breaking changes go to `/api/v2`. Every rating includes `rating_version`.

### 5.2 Shared objects

These map one-to-one to the Dart models in `lib/data/models/`.

**`City`** → `City`
```json
{ "id": "mumbai", "state_id": "mh", "state_name": "Maharashtra", "name": "Mumbai",
  "latitude": 19.076, "longitude": 72.8777, "is_launch_city": true }
```

**`Area`** → `Area`
```json
{ "id": "mumbai-bandra", "city_id": "mumbai", "name": "Bandra West",
  "latitude": 19.0596, "longitude": 72.8295, "pin_code": "400050" }
```

**`Venue`** → `Venue`
```json
{ "id": "0192f0c1-…", "city_id": "mumbai", "area_id": "mumbai-bandra", "name": "…",
  "category": "cafe", "address": "…", "latitude": 19.06, "longitude": 72.83,
  "wifi_available": true, "wifi_access_type": "free",
  "verification_status": "wifi_confirmed", "is_sample": false }
```

**`WifiMetrics`** → `WifiMetrics` (every field nullable)
```json
{ "download_mbps": 62.4, "upload_mbps": 21.0, "latency_ms": 18.5,
  "jitter_ms": 4.1, "packet_loss_pct": 0.0, "stability_score": 91.0 }
```

**`VenueRating`** → `VenueRating`
```json
{ "score": 84, "confidence": "medium", "metrics": { …WifiMetrics },
  "valid_test_count": 12, "unique_contributor_count": 6, "excluded_test_count": 3,
  "last_tested_at": "2026-11-26T14:02:00Z", "rating_version": 1, "is_sample": false }
```
Insufficient data: `"score": null, "confidence": "insufficient"`, metrics may be partly or fully null.

**`AggregateRating`** → `AggregateRating`
```json
{ "score": 78, "confidence": "high", "rated_venue_count": 14, "valid_test_count": 212,
  "group_scores": { "hotels": 81, "cafes_restaurants": 74, "coworking": 83 },
  "last_updated_at": "2026-11-27T09:00:00Z", "rating_version": 1, "is_sample": false }
```

**`TrendPoint`** → `TrendPoint`
```json
{ "label": "Evening", "score": null, "sample_count": 2 }
```
`score` is null when `sample_count < min_tests_per_trend_bucket`. Labels are produced server-side in English
(`Morning`/`Afternoon`/`Evening`/`Night`, `Mon`…`Sun`/`Today`, `This wk`/`Last wk`/`N wk ago`), matching the
current app.

**Summaries**
```json
// CitySummary
{ "city": { …City }, "rating": { …AggregateRating }, "venue_count": 31 }
// AreaSummary
{ "area": { …Area }, "rating": { …AggregateRating }, "venue_count": 7 }
// VenueSummary
{ "venue": { …Venue }, "rating": { …VenueRating }, "area_name": "Bandra West", "city_name": "Mumbai" }
```

### 5.3 Discovery endpoints (public)

Each maps to a `DiscoveryRepository` method, so `ApiDiscoveryRepository` is a thin adapter.

| Method & path | Repository method | Response |
|---|---|---|
| `GET /cities` | `getCities()` | `CitySummary[]`, every listed city (rated or not) |
| `GET /cities/{city_id}` | `getCity(id)` | `CityDetail` |
| `GET /areas/{area_id}` | `getArea(id)` | `AreaDetail` |
| `GET /venues` | `getVenues(...)` | `{ items: VenueSummary[], next_cursor }` |
| `GET /venues/{venue_id}` | `getVenue(id)` | `VenueDetail` |
| `GET /search?q=` | `search(q)` | `SearchResults` |
| `GET /home?city_id=` | *(new, see 5.4)* | `HomeFeed` |

**`GET /venues` query parameters**

| Param | Type | Notes |
|---|---|---|
| `city_id` | slug | optional |
| `area_id` | slug | optional |
| `category` | `all` \| `hotels` \| `cafes` \| `restaurants` \| `coworking` \| `public_wifi` | the app's `CategoryFilter`; server expands to categories |
| `min_score` | 0–100 | excludes unrated venues when set |
| `bbox` | `min_lng,min_lat,max_lng,max_lat` | for the Explore map viewport (later) |
| `near` + `radius_m` | `lat,lng` + metres | for "near me" once geolocation lands |
| `limit`, `cursor` | | default 50, max 200 |

**Sort order (must match the sample repository):** rated venues first by `score DESC`, then unrated venues by
name. Ties are broken by `valid_test_count DESC`, then `id`.

**`CityDetail`**
```json
{
  "summary": { …CitySummary },
  "areas": [ …AreaSummary ],                // rated first by score, then unrated by name
  "venues": [ …VenueSummary ],              // same sort as /venues; capped at 100
  "time_of_day": [ …TrendPoint ]            // 4 buckets, IST, recent window
}
```

**`AreaDetail`**
```json
{ "summary": { …AreaSummary }, "city_name": "Mumbai", "venues": [ …VenueSummary ] }
```

**`VenueDetail`**
```json
{
  "summary": { …VenueSummary },
  "history": {
    "daily":       [ …7 TrendPoint, oldest first, last = "Today" ],
    "weekly":      [ …4 TrendPoint, oldest first, last = "This wk" ],
    "time_of_day": [ …4 TrendPoint ]
  }
}
```

**`SearchResults`**
```json
{
  "cities": [ …CitySummary ],
  "areas":  [ { "area": { …AreaSummary }, "city_name": "Mumbai" } ],   // Dart: (AreaSummary, String)
  "venues": [ …VenueSummary ]
}
```
Search rules: case-insensitive; trigram similarity on names; a query of digits matches **PIN code prefixes**
(`4000` → all `4000xx` areas); at most 10 results per section; minimum query length 2.

### 5.4 `GET /home` (recommended)

Today `HomeController` downloads every city and every venue and builds the carousels on the device. That does not
scale. The backend should serve the Home screen in one call, using the same rules:

```json
{
  "cities": [ …CitySummary ],                 // app splits ranked / unranked
  "top_cafes": [ …VenueSummary ],             // category = cafe, rated, by score, max 10
  "remote_work_hotels": [ …VenueSummary ],    // hotel group, rated, remote-work suitability = suitable
  "recently_tested": [ …VenueSummary ],       // by last_tested_at DESC
  "reliable_nearby": [ …VenueSummary ]        // city_id, score >= fair_min, by distance from city centre (or user)
}
```

### 5.5 Speed-test endpoints (authenticated)

The flow replaces `SimulatedSpeedTestService`. It keeps the same five phases the UI already shows: preparing,
latency, download, upload, packet loss.

```text
App                               API                                Test server
 │ POST /wifi-tests/start ─────────▶ create test_session, pick server
 │ ◀──── session_id, nonce, server URLs, expires_at
 │ ── ping/download/upload (nonce in header) ─────────────────────────▶ measures, signs a receipt
 │ ◀──────────────────────────────────────────────── receipt (HMAC of session_id + server-side metrics)
 │ POST /wifi-tests  (metrics + receipt + context) ─▶ validate (6.3), store, enqueue recompute
 │ ◀──── test_id, status, counts, reasons[]
```

**`POST /wifi-tests/start`**
```json
// request
{ "venue_id": "0192…" | null, "connection_type": "wifi" }
// response 201
{ "session_id": "…", "nonce": "…", "expires_at": "…",
  "server": { "id": "mum-1", "label": "Mumbai · Test server 1",
              "ping_url": "…", "download_url": "…", "upload_url": "…" } }
```

**Test server** (separate service): `GET /ping`, `GET /download?bytes=N`, `POST /upload`. Each requires
`X-Test-Nonce`. It measures server-side throughput and returns a signed `receipt`, so client-reported numbers
can be cross-checked.

**`POST /wifi-tests`**
```json
// request
{
  "session_id": "…", "receipt": "…",
  "connection_type": "wifi",
  "venue_id": "0192…" | null,
  "metrics": { …WifiMetrics },
  "location": { "latitude": 19.06, "longitude": 72.83, "accuracy_m": 18 } | null,   // only with consent
  "network_fingerprint": "<client-side SHA-256 of BSSID>" | null,                      // server HMACs again
  "app_version": "0.2.0", "platform": "android"
}
// response 201
{
  "test_id": "…",
  "status": "valid" | "excluded" | "failed",
  "counts_toward_rating": false,
  "reasons": ["Taken on mobile data — only WiFi tests count toward venue ratings."],
  "result": { …WifiMetrics, "tested_at": "…", "test_server": "Mumbai · Test server 1" }
}
```
`reasons` uses the same wording as `SpeedTestController.eligibility`. The app should show the server's decision
and drop its local guess.

### 5.6 Account endpoints (authenticated)

| Method & path | Purpose |
|---|---|
| `GET /me` | `{ id, name, email }` → `AppUser`. Creates the `users` + `contributors` rows on first call |
| `DELETE /me` | Deletes the account (section 9.3). Returns 202 |
| `GET /me/contributions` | `{ total_tests, counted_tests, venues_tested, recent: [ {test_id, venue: VenueSummary?, status, tested_at, metrics} ] }` |
| `GET /me/notification-preferences` | `{ notify_saved_places, notify_nearby_venues }` |
| `PUT /me/notification-preferences` | same body |
| `POST /me/devices` | `{ token, platform }`, registers an FCM token |
| `DELETE /me/devices/{token}` | unregister on sign-out |
| `GET /me/favorites` | `Favorite[]` |
| `PUT /me/favorites/{type}/{entity_id}` | idempotent add, returns `Favorite` |
| `DELETE /me/favorites/{type}/{entity_id}` | idempotent remove, 204 |

**`Favorite`** → `Favorite`. The server resolves `title` and `subtitle` so the Saved tab needs no extra calls:
```json
{ "type": "venue", "entity_id": "0192…", "title": "…", "subtitle": "Bandra West, Mumbai" }
```

### 5.7 Other endpoints

| Method & path | Auth | Purpose |
|---|---|---|
| `GET /health` | – | liveness `{status:"ok"}` |
| `GET /ready` | – | readiness (DB + Redis reachable) |
| `GET /config/rating` | – | Current `RatingConfig` values and `rating_version`, so the app's display thresholds can be checked against the server |
| `POST /venue-submissions` | user | Suggest a new venue, a correction, or a closure. Goes to moderation. Never creates a rating. |

---

## 6. Rating engine

Port `lib/data/mock/sample_rating_engine.dart` to `app/services/scoring_service.py` and
`aggregation_service.py`. Both must produce **identical** results for the same inputs, and the Dart unit tests
become the Python test oracle. All constants live in `app/core/rating_config.py`, mirroring
`lib/core/constants/rating_config.dart`:

| Constant | Value |
|---|---|
| Metric weights | download 0.20, upload 0.15, latency 0.20, jitter 0.15, packet loss 0.15, stability 0.15 |
| Download / upload "excellent" | 100 Mbps / 50 Mbps |
| Latency best → worst | 20 → 300 ms |
| Jitter best → worst | 5 → 60 ms |
| Packet loss best → worst | 0 → 5 % |
| Score bands | good ≥ 80, fair ≥ 60, else poor |
| Min valid tests per venue | 3 |
| Recent window | 90 days |
| Recency half-life | 30 days |
| Min tests per trend bucket | 3 |
| Venue confidence | high: ≥ 20 tests **and** ≥ 5 contributors; medium: ≥ 8 tests; otherwise low |
| Aggregate confidence | high: ≥ 100 tests **and** ≥ 5 rated venues; medium: ≥ 30 tests; otherwise low |
| Category group weights | hotels 0.35, cafés & restaurants 0.35, coworking 0.20, public WiFi 0.10 |

Changing any value bumps `RATING_VERSION` and triggers a full recompute.

### 6.1 Per-test score

```text
norm_speed(x, target)      = 0 if x <= 0 else clamp(ln(1 + x) / ln(1 + target) * 100, 0, 100)
norm_inverse(x, best, worst) = 100 if x <= best; 0 if x >= worst; else (1 - (x - best)/(worst - best)) * 100
stability                  = clamp(stability_score, 0, 100)

test_score = Σ(wᵢ · normᵢ) / Σ(wᵢ)    over metrics that are present
```

- Missing metrics are **skipped and the remaining weights renormalised**, never treated as perfect.
- If `download_mbps` **or** `latency_ms` is missing → `test_score = NULL` (too little to score).
- Stored in `wifi_tests.test_score` at insert time, so trends don't recompute it.

### 6.2 Venue rating

```text
countable  = tests where status = 'valid' AND connection_type = 'wifi'
recent     = countable where tested_at > now() - 90 days
excluded   = all tests for the venue − countable           (all time)
metrics    = median of each metric over recent             (nulls ignored)
weight(t)  = 0.5 ^ (age_days(t) / 30)
score      = round( Σ weight·test_score / Σ weight )       over recent with test_score NOT NULL
             … only if |recent| >= 3, otherwise NULL
confidence = insufficient if score is NULL; else by the thresholds above (recent count, distinct contributors)
last_tested_at = latest tested_at over ALL tests for the venue
```

### 6.3 Area and city rating

```text
rated        = venues in the area/city with venue_ratings.score NOT NULL (each venue counts once)
group_mean   = round(mean(score)) per category group present in rated
score        = round( Σ group_weight·group_mean / Σ group_weight )   over groups present
valid_tests  = Σ valid_test_count over rated venues
confidence   = by aggregate thresholds (valid_tests, |rated|)
```
Untested venues are ignored, never counted as zero. With no rated venues the rating is insufficient.

### 6.4 Trends

All use countable tests and `test_score`, bucketed in **IST** (`Asia/Kolkata`). Each bucket's score is the
**mean** test score, or `NULL` if it has fewer than 3 tests.

| Trend | Window | Buckets |
|---|---|---|
| Time of day | recent 90 days | Morning 06–12, Afternoon 12–17, Evening 17–22, Night 22–06 |
| Daily | last 7 IST calendar days | `Mon`…`Sun`, last bucket `Today` |
| Weekly | last 4 rolling 7-day windows | `3 wk ago`, `2 wk ago`, `Last wk`, `This wk` |

City time-of-day uses all countable tests from venues in the city.

> The sample engine buckets time-of-day over all tests. The backend restricts it to the 90-day window. Align the
> Dart oracle tests when porting.

### 6.5 Verification status (derived, never manual)

| Status | Rule |
|---|---|
| `independently_monitored` | An active monitoring device is registered for the venue (future; no rows until it exists) |
| `venue_association_verified` | ≥ 20 recent valid WiFi tests from ≥ 5 distinct contributors |
| `wifi_confirmed` | ≥ 3 recent valid WiFi tests |
| `location_matched` | ≥ 1 recent valid WiFi test |
| `unverified` | otherwise |

`wifi_available` becomes `true` once there is ≥ 1 valid WiFi test at the venue. It is never set to `false`
automatically; only moderation can do that.

`wifi_access_type` stays `unknown` until it is confirmed by moderation or a reviewed submission.

### 6.6 When ratings are recomputed

| Trigger | Work |
|---|---|
| A test is stored with `status = 'valid'` | Enqueue `recompute_venue(venue_id)` → then its area → then its city (debounced 30 s per entity) |
| Nightly 02:00 IST | Recompute every venue with tests in the last 120 days (recency decay and window expiry), then all areas and cities; write `rating_snapshots` |
| `RATING_VERSION` changes | Full rebuild |
| Venue moved to another area, closed or hidden | Recompute old and new area and city |

Recomputes are idempotent, run in one transaction per entity, and invalidate the Redis cache keys for that
entity.

---

## 7. Test validation (`validation_service.py`)

A submitted test is always **stored**. Validation decides its `status` and `exclusion_reasons`.

| Check | Failure → |
|---|---|
| Session exists, belongs to the caller, not expired (5 min), not already used | `excluded` + `session_invalid` / `session_expired` |
| Receipt signature valid, and client throughput within ±30% of the server's measurement | `excluded` + `implausible_values` |
| Download and latency present | `failed` + `incomplete` |
| `connection_type = 'wifi'` | `excluded` + `mobile_data` |
| `venue_id` present | `excluded` + `no_venue` (personal test) |
| Location consented and present | `excluded` + `no_location` |
| `location_accuracy_m <= 100` | `excluded` + `low_location_accuracy` |
| Distance to venue ≤ 150 m (`ST_Distance`) | `excluded` + `too_far_from_venue` |
| Plausible ranges: download ≤ 2,000 Mbps, upload ≤ 2,000, latency 1–5,000 ms, jitter ≤ 2,000, loss 0–100 | `excluded` + `implausible_values` |
| ≤ 3 counted tests per contributor per venue per IST day; ≤ 30 submissions per contributor per hour | `excluded` + `rate_limited` |
| Same contributor, same venue, < 2 min after the previous test | `excluded` + `duplicate` |

Only tests that pass every check get `status = 'valid'`. All thresholds live in `Settings` so they can be tuned
without a deploy.

Each `exclusion_reason` has a user-facing sentence returned in `reasons[]` (section 5.5).

---

## 8. Frontend integration

The screens do not change. Work happens in `lib/data/` and `lib/services/`, following the steps in
[ARCHITECTURE.md → Plugging in the backend](ARCHITECTURE.md#plugging-in-the-backend).

### 8.1 Files to add in the app

```text
lib/data/providers/api_client.dart          # dio, base URL from AppConfig.apiBaseUrl, auth interceptor, error → RepositoryException
lib/data/models/json/*.dart                 # fromJson factories (or extensions) for every model in section 5.2
lib/data/repositories/api_discovery_repository.dart
lib/data/repositories/favorites_repository.dart
lib/services/api_speed_test_service.dart    # implements SpeedTestService against section 5.5
```

Register them in `registerDependencies()` when `AppConfig.hasBackend` is true. Keep `SampleDiscoveryRepository`
for offline development and widget tests.

### 8.2 Enum mapping (API ↔ Dart)

| API value | Dart |
|---|---|
| `budget_hotel`, `luxury_hotel`, `airport_lounge`, `public_wifi` | `VenueCategory.budgetHotel`, `.luxuryHotel`, `.airportLounge`, `.publicWifi` |
| other categories (`hotel`, `cafe`, `restaurant`, `coworking`, `library`) | same name |
| `cafes_restaurants`, `public_wifi` (group) | `CategoryGroup.cafesRestaurants`, `.publicWifi` |
| `complimentary_with_conditions` | `WifiAccessType.complimentaryWithConditions` |
| `location_matched`, `wifi_confirmed`, `venue_association_verified`, `independently_monitored` | `VerificationStatus.locationMatched`, … |
| `high` / `medium` / `low` / `insufficient` | `ConfidenceLevel.*` |
| `wifi` / `mobile` / `none` | `ConnectionType.*` |
| `valid` / `failed` / `excluded` | `TestStatus.*` |
| `city` / `area` / `venue` | `FavoriteType.*` |
| `CategoryFilter.publicWifi` | query value `public_wifi` |

An unknown enum value from the server maps to the safest option (`unknown`, `unverified`, `insufficient`) and is
logged. It never crashes the app.

### 8.3 Behaviour changes in the app once connected

- `SampleTag` and the sample banner appear only when `is_sample` is true, which should never happen in
  production.
- Speed-test result: show the server's `status` and `reasons`, not the local `eligibility` guess.
- Favourites: `FavoritesService` loads from `GET /me/favorites` on sign-in and updates optimistically.
- Notification preferences: `ProfileController` reads and writes `/me/notification-preferences`.
- Profile → Preview settings is hidden when `APP_ENV=production`.
- Home switches to `GET /home`.

---

## 9. Security and privacy

### 9.1 Data we never collect

WiFi passwords, raw SSIDs, raw BSSID/MAC addresses, contacts, advertising IDs, precise background location.

### 9.2 Data handling

| Data | Handling |
|---|---|
| Location on a test | Only with explicit per-test consent. Used to compute `distance_to_venue_m`. After **30 days** the retention job rounds `location` to 3 decimal places (~100 m) |
| Network fingerprint | Client sends SHA-256(BSSID); server stores HMAC-SHA256(`FINGERPRINT_SECRET`, value). Used only for duplicate and fraud checks |
| Email | From Firebase; never returned by public endpoints |
| IP address | Not stored in the database. Logs are kept for 14 days |
| Public outputs | Ratings and counts only. Never per-contributor data |

### 9.3 Account deletion (`DELETE /me`)

1. Delete `users` row → cascades favourites, notification preferences, device tokens.
2. `contributors.user_id` becomes `NULL`, so tests stay and counts stay correct, but they are no longer linked to
   a person.
3. Null out `location` and `network_fingerprint` on that contributor's tests.
4. Delete the Firebase user through the Admin SDK.
5. Finish within 24 hours (async job); return 202 immediately.

### 9.4 Hardening

- Verify Firebase tokens on every authenticated request (check revocation for `DELETE /me`).
- Rate limit by user and IP in Redis: 120 req/min for public reads, stricter for writes (section 7).
- Parameterised SQL only (SQLAlchemy). No raw string building.
- HTTPS only. HSTS. Docs UI disabled in production.
- Secrets from environment / secret manager. `.env` is git-ignored; `.env.example` holds names only.
- Least-privilege DB roles: `app_rw` (API/worker) and `app_ro` (analytics). No superuser at runtime.
- Daily encrypted backups with point-in-time recovery, and a tested restore.

---

## 10. Configuration (environment variables)

| Variable | Example | Purpose |
|---|---|---|
| `APP_ENV` | `development` \| `staging` \| `production` | Feature gates; blocks sample data in production |
| `DATABASE_URL` | `postgresql+asyncpg://app_rw:…@db:5432/wifi_india` | |
| `REDIS_URL` | `redis://redis:6379/0` | |
| `FIREBASE_PROJECT_ID` | `wifi-india-dev` | Token audience check |
| `GOOGLE_APPLICATION_CREDENTIALS` | `/run/secrets/firebase.json` | Admin SDK. Mounted file, never committed |
| `TEST_RECEIPT_SECRET` | *(secret)* | Shared HMAC key between API and test servers |
| `FINGERPRINT_SECRET` | *(secret)* | HMAC key for network fingerprints |
| `RATING_VERSION` | `1` | Bump to force a full recompute |
| `CORS_ORIGINS` | *(empty)* | Only needed for a future web admin |
| `LOG_LEVEL` | `INFO` | |
| `SENTRY_DSN` | *(optional)* | Error reporting |

Validation thresholds (section 7) have defaults in `Settings` and can be overridden through the environment.

App-side, nothing secret is added: `API_BASE_URL` already exists in `dart_defines.example.json`.

---

## 11. Testing

| Layer | What |
|---|---|
| Unit: scoring | Every case from `test/sample_rating_engine_test.dart`: normalisation edges, missing metrics, renormalisation, mobile-data and failed exclusions, the 3-test minimum, recency weighting, one-venue-one-vote, missing groups, trend thresholds and IST bucketing |
| Unit: validation | One test per row of section 7 |
| Unit: verification | Each status boundary (2/3 tests, 19/20 tests, 4/5 contributors) |
| Integration | Each endpoint against real Postgres+PostGIS (testcontainers): shapes match section 5, sort order, filters, PIN search, 404 envelope, auth required |
| Contract | A JSON fixture per endpoint, shared with the Flutter repo; the Dart `fromJson` tests parse the same files |
| Golden dataset | Run `dev_fixtures.py` with a fixed seed; Python ratings must equal the Dart `SampleDataset` ratings for every venue, area and city |
| Load | k6: 200 rps on `/home` and `/venues` with p95 < 200 ms (cached) |
| Security | Auth bypass attempts, rate limits, oversized payloads, SQL injection in `q`, ID enumeration |

---

## 12. Build order

Each milestone ends with tests passing and this document updated.

1. **Foundation:** Compose stack, settings, health checks, Alembic baseline, geography tables and seed, `GET /cities`
   (all insufficient) and `GET /config/rating`.
2. **Discovery:** venues table and admin import, `venue_ratings`/`area_ratings`/`city_ratings`, scoring and
   aggregation services with the oracle tests, all section 5.3 endpoints, search, `GET /home`.
3. **App wiring (read-only):** `api_client.dart`, JSON parsing, `ApiDiscoveryRepository`. Verify every screen
   against a dev backend running `dev_fixtures.py`.
4. **Auth and favourites:** Firebase in the app and API, `/me`, favourites, notification preferences, account
   deletion.
5. **Speed test:** test server, sessions and receipts, `POST /wifi-tests`, validation, the worker that recomputes
   ratings, `ApiSpeedTestService`, plus `connectivity_plus` and `geolocator` in the app.
6. **History and verification:** trends, verification derivation, nightly job, `rating_snapshots`, retention job.
7. **Contributions:** venue submissions and a minimal moderation tool.
8. **Hardening and deployment:** rate limits, monitoring, backups, load and security tests, staging then
   production.

---

## 13. Open decisions

| Decision | Options | Affects |
|---|---|---|
| Maps / places provider | Mappls vs Google Maps Platform | Venue import (`external_ref`), map tiles in the app |
| Hosting | AWS Mumbai (`ap-south-1`) vs GCP Mumbai (`asia-south1`) | Managed Postgres, Redis, test-server placement |
| Test-server footprint | One per launch city vs regional | Latency accuracy |
| Venue sourcing at launch | Provider import vs curated list vs submissions only | How many venues exist on day one (all start unrated) |
| Area matching | Nearest centroid vs boundary polygons | `areas.boundary` data needed |
