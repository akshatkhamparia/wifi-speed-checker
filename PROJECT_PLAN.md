# Project plan

Source of truth: the *WiFi India – Complete Product & Development Blueprint*.

## Current scope: static frontend preview

As agreed, this stage delivers **only the Flutter mobile frontend**: no git repository setup, no backend, no
database. The goal is a complete, reviewable UI that is ready to connect to real services.

**In scope**

- Every MVP screen: Home, City, Locality, Explore (map and list), Venue, Speed Test, Saved, Profile, Search,
  Sign-in.
- The design system from the blueprint (navy/teal palette, Inter, consistent cards and states).
- Loading, empty, error and retry states on every data screen.
- A sample dataset that follows the blueprint's data rules, plus a switch to view the true empty launch state.
- Interfaces (repository and services) so real implementations can be dropped in.
- Automated unit and widget tests.

**Out of scope for now (later phases)**

| Blueprint phase | Status |
|---|---|
| 0 – Repo setup | Partly done: project structure, docs, config template. Git deliberately not initialised. |
| 1 – Backend & DB (FastAPI, PostgreSQL/PostGIS) | Deferred |
| 2 – Flutter foundation & UI | **Done in this preview** |
| 3 – Discovery APIs & real maps provider | UI done against sample data; API and licensed tiles deferred |
| 4 – Speed-test engine | UI and flow done with a simulated service; real engine deferred |
| 5 – Rating & aggregation | Sample mirror of the model done; backend engine deferred |
| 6 – Verification & contributions | UI messaging done; validation deferred |
| 7 – Auth & favourites | Preview sign-in and in-memory favourites; Firebase and sync deferred |
| 8 – Historical analytics | Charts done from sample tests; backend aggregation deferred |
| 9 – Testing & optimisation | Frontend tests in place; backend and security tests deferred |
| 10 – Deployment | Deferred |

## Next steps (suggested order)

The backend and database are specified in [BACKEND_AND_DATABASE.md](BACKEND_AND_DATABASE.md) (schema, API
contract, rating engine, validation, privacy, build order).

1. Decide on the maps provider (Mappls vs Google) and obtain keys.
2. Phase 1: backend foundation and schema.
3. Phase 3: wire `ApiDiscoveryRepository` (see ARCHITECTURE.md → "Plugging in the backend").
4. Phase 4: real speed test, `connectivity_plus` and `geolocator`.
5. Phase 7: Firebase Authentication and favourites sync.
