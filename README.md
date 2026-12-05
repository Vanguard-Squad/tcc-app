<div align="center">
  <h1>NavWay</h1>
  <p>A university transport platform for route operations, live trips, and student check-ins.</p>
  <p><a href="README.pt-BR.md">Português (Brasil)</a> · <strong>English</strong></p>
  <p>
    <a href="https://github.com/jconst-dev/tcc-app/actions/workflows/ci.yml"><img alt="CI status" src="https://github.com/jconst-dev/tcc-app/actions/workflows/ci.yml/badge.svg?branch=develop"></a>
    <img alt="Docker Compose" src="https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white">
    <img alt="Hotwire Turbo and Stimulus" src="https://img.shields.io/badge/Hotwire-Turbo%20%2B%20Stimulus-D33836?logo=hotwire&logoColor=white">
    <img alt="Ruby 4.0.10" src="https://img.shields.io/badge/Ruby-4.0.10-CC342D?logo=ruby&logoColor=white">
    <img alt="Rails 8.1.4.1" src="https://img.shields.io/badge/Rails-8.1.4.1-D30001?logo=rubyonrails&logoColor=white">
    <img alt="PostgreSQL 17" src="https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white">
    <img alt="Leaflet 1.9.4" src="https://img.shields.io/badge/Leaflet-1.9.4-199900?logo=leaflet&logoColor=white">
  </p>
</div>

NavWay is a Rails platform for university transport operations, connecting company teams, drivers, and students through route management, live trips, attendance check-ins, and contract review.

<table align="center">
  <tr>
    <td align="center"><strong>203 tests</strong><br>788 assertions · 0 failures<br><small>Docker, 4 Dec 2026</small></td>
    <td align="center"><strong>93.91%</strong><br>Ruby line coverage<br><small>58 loaded <code>app/</code> files</small></td>
    <td align="center"><strong>67% fewer queries</strong><br><code>live_trips</code>: 36 → 12<br><small>Synthetic dashboard scenario</small></td>
    <td align="center"><strong>Clean security scans</strong><br>Brakeman: 0 warnings in 80 checks<br><small>Bundler and Importmap audits: no vulnerable dependencies</small></td>
  </tr>
</table>

Coverage excludes JavaScript, templates, unloaded Ruby files, and system tests; query counts are not response-time measurements.

## Screenshots and demo

The screenshots use the repository's demo data. The dashboard is shown at desktop width; the student trip page is a responsive mobile-browser view.

<p align="center"><strong>Desktop · Management dashboard</strong></p>
<p align="center"><img src="docs/screenshots/management-dashboard.png" alt="Management dashboard with an active trip, fleet map, alerts, and today's check-ins" width="900"></p>

<p align="center"><strong>Mobile · Student trip</strong></p>
<p align="center"><img src="docs/screenshots/student-trip-mobile.png" alt="Student trip page with the next check-in action and route map" width="260"></p>

[Watch the existing demo video (MP4)](docs/screenshots/demo.mp4).

## Contents

- [Features](#features)
- [Technology and architecture](#technology-and-architecture)
- [Data model](#data-model)
- [Run with Docker](#run-with-docker)
- [Demo workflow](#demo-workflow)
- [Validation and performance](#validation-and-performance)
- [Security and operational limits](#security-and-operational-limits)
- [Credits](#credits)
- [Related projects and documentation](#related-projects-and-documentation)

## Features

| Role | Main workflows |
|---|---|
| Owner / manager | Manage company members, vehicles, routes, stops, and contracts; review dashboards, fleet activity, alerts, and audit events. |
| Driver | View assigned route and passengers, start or finish an outbound/return trip, share browser GPS, and display a rotating check-in QR. |
| Student | Follow an assigned vehicle, view trip location and route, submit ordered manual or QR check-ins, and upload a signed contract for review. |

### Check-ins

Manual check-ins can queue in account-scoped browser storage for up to seven days and retry on reconnect or app reopen. The server records receipt time and accepts a queued event only while its trip remains active. QR check-ins require an online connection; tokens expire after two minutes and the driver's screen refreshes them every 60 seconds. A daily record stores four check-in timestamps per student and vehicle.

Student tracking/check-ins require an eligible account and an approved contract. Drivers need an assigned vehicle and route to start a trip.

## Technology and architecture

| Area | Stack |
|---|---|
| Backend | Ruby **4.0.10**, Rails **8.1.4.1**, PostgreSQL **17**; server-rendered MVC monolith. |
| Frontend | ERB, Hotwire Turbo, Stimulus, Importmap, Leaflet **1.9.4**, and `uqr` for QR rendering. |
| Realtime and jobs | Action Cable/WebSockets; Solid Cable, Solid Queue, and Solid Cache in production configuration. |
| Files and runtime | Active Storage on local disk; Dockerfile and Docker Compose. |
| Quality | Minitest, Capybara, Selenium, RuboCop, Brakeman, Bundler Audit, and Importmap Audit. |
| External services | OpenStreetMap tiles, public OSRM routing, Nominatim geocoding, and ViaCEP. |

Rails serves the web interface and live trip updates. The related Android and iOS apps use the same server-rendered experience through Hotwire Native; see [Related projects](#related-projects-and-documentation).

```mermaid
flowchart LR
  People[Company staff, drivers, students] --> Browser[Responsive browser UI<br/>ERB, Turbo, Stimulus]
  Native[Android and iOS companion apps] -->|Hotwire Native WebView| Rails[Rails monolith<br/>controllers, models, views]
  Native -->|/configurations/android and /ios| Rails
  Browser -->|HTTP forms and pages| Rails
  Browser <-->|WebSocket trip updates| Cable[Action Cable]
  Rails --> Primary[(PostgreSQL<br/>application data)]
  Rails --> Files[Active Storage<br/>local disk]
  Rails --> Cache[(Solid Cache<br/>production configuration)]
  Rails --> Queue[(Solid Queue<br/>production configuration)]
  Queue --> Worker[Separate jobs container<br/>production-like Compose]
  Cable --> CableDB[(Solid Cable<br/>production configuration)]
  Browser --> Maps[OpenStreetMap tiles<br/>Leaflet]
  Browser --> Routing[Public OSRM route services]
  Browser --> CEP[ViaCEP lookup]
  Rails --> Geocoder[Nominatim via Geocoder]
  Browser --> CDN[Importmap packages<br/>JSPM and jsDelivr]
```

Development uses one PostgreSQL database and Action Cable's async adapter. The production-like Compose setup separates primary, cache, queue, and cable databases and runs web and worker containers separately. Company isolation is enforced by application authorization and scoping.

## Data model

The diagram focuses on transport-domain records and omits Rails-internal tables. It reflects the associations in the current models and schema.

```mermaid
erDiagram
  COMPANY ||--o{ USER : employs
  USER ||--o| STUDENT : profile
  USER ||--o| DRIVER : profile
  COMPANY ||--o{ ADDRESS : scopes
  ADDRESS ||--o| COLLEGE : locates
  ADDRESS ||--o| STUDENT : residence
  COMPANY ||--o{ ROUTE : owns
  ROUTE ||--o{ STOP : contains
  ADDRESS ||--o{ STOP : locates
  COMPANY ||--o{ VEHICLE : owns
  ROUTE o|--o{ VEHICLE : assigned_to
  VEHICLE ||--o{ VEHICLE_DRIVER : schedule
  DRIVER ||--o{ VEHICLE_DRIVER : schedule
  VEHICLE ||--o{ VEHICLE_STUDENT : assigned
  STUDENT ||--o{ VEHICLE_STUDENT : assigned
  COLLEGE ||--o{ STUDENT : enrolls
  STUDENT ||--o| CONTRACT : submits
  USER o|--o{ CONTRACT : reviews
  VEHICLE ||--o{ TRIP : runs
  DRIVER ||--o{ TRIP : drives
  VEHICLE ||--o{ CHECKIN : receives
  STUDENT ||--o{ CHECKIN : records
  USER ||--o{ LOG : performs
  COMPANY o|--o{ LOG : groups
```

`VehicleStudent.is_return` records the assigned direction. `Trip` stores its active/finished state and most recent location. A check-in is unique per student, vehicle, and date when its date is present. See [the data-model notes](docs/data-model.md) for the fuller relationship diagram and details about auxiliary Rails databases.

## Run with Docker

### Requirements

- Git
- Docker Engine and the Docker Compose plugin

The supported local setup uses Docker Compose.

### Start the development app

```sh
git clone https://github.com/jconst-dev/tcc-app.git
cd tcc-app

# On Linux, match the container's bind-mount user to your host user.
export HOST_UID="$(id -u)"
export HOST_GID="$(id -g)"

docker compose up --build -d
docker compose exec web bin/rails db:seed
```

The web container runs `db:prepare` on startup. `db:seed` is idempotent and uses fictional records; its demo accounts appear in local container logs. Keep them private and never reuse them in production.

Open [http://localhost:3000](http://localhost:3000). If you set `APP_PORT`, use that port instead; the Compose default is `3000`. The app's timezone is `America/Sao_Paulo`.

To stop the stack while preserving its local volumes:

```sh
docker compose down
```

See [docs/operations.md](docs/operations.md) for Compose modes, environment variables, and reset instructions.

### Run tests and checks in Docker

The Rails test command uses a separate test database hosted by the development PostgreSQL service; it does not use the development database itself:

```sh
docker compose up -d db
docker compose run --rm --no-deps \
  -e RAILS_ENV=test \
  -e PARALLEL_WORKERS=1 \
  -e DATABASE_URL=postgresql://tcc:tcc_dev_password@db:5432/tcc_app_test \
  web bin/rails db:test:prepare test
```

Run static checks in the app container with:

```sh
docker compose run --rm --no-deps web bin/rubocop -f simple
docker compose run --rm --no-deps web bin/brakeman --no-pager
docker compose run --rm --no-deps web bin/bundler-audit
docker compose run --rm --no-deps web bin/importmap audit
```

System tests use `bin/rails test:system` and require Chromium, which is not included in the default Docker image. CI runs them in a separate browser-enabled job.

## Demo workflow

1. Run the seed and use a fictional account printed in the local container logs.
2. Sign in as a manager to review demo routes, vehicles, and members.
3. As the driver, allow browser location access and start an outbound or return trip.
4. As the student, follow the trip and submit the next manual check-in or scan the driver's QR while online.
5. Finish the trip from the driver screen.

Use demo accounts only in the isolated local database. Do not publish their credentials or enter real student data.

## Validation and performance

The Docker build, development startup, `/up` health endpoint, seed task, Rails tests, and static checks were rerun on **4 December 2026** against source commit `0e478a1`; this branch changes documentation only. The isolated Compose startup returned HTTP 200 and the seed task completed.

| Check rerun for this README | Result |
|---|---|
| Development Compose | Image built; web and PostgreSQL started; `/up` returned HTTP 200; `db:seed` completed in the isolated database. |
| Rails tests | 203 tests, 788 assertions, 0 failures, 0 errors, 0 skips with `PARALLEL_WORKERS=1`. |
| RuboCop | 166 files inspected, no offenses. |
| Brakeman | 8.1.1, Rails 8.1.4.1; 80 checks, 0 warnings. |
| Bundler Audit | No vulnerable Ruby dependencies found. |
| Importmap Audit | No vulnerable JavaScript packages found. |

The last recorded system snapshot reports 6 headless-Chromium tests / 28 assertions and 93.91% Ruby line coverage for 58 loaded `app/` files at `45a7bda`, plus a production-like Compose smoke test at `db73078`; see [docs/validation.md](docs/validation.md). Coverage excludes JavaScript, templates, unloaded Ruby files, and system tests. The default Docker image lacks Chromium.

The CI workflow at `.github/workflows/ci.yml` runs the same test, browser, lint, and security checks on GitHub-hosted runners. Consult it for current status.

The performance report records measurements from a synthetic Docker scenario on **4 December 2026**: one company, vehicle, active trip, route with 25 stops, 30 students, and 30 check-ins. SQL was counted through `sql.active_record` with query caching disabled. The “before” figures use one sample; “after” uses three samples. Query counts are more stable than the reported times and do not by themselves prove a response-time improvement.

| Flow | SQL queries before → after | Observed change |
|---|---:|---|
| `Management#live_trips` | 36 → 12 | 67% fewer queries; address reads fell from 26 to 2. |
| `Management#alerts` | 10 → 8 | 20% fewer queries. |
| Dashboard counts and six recent check-ins | 10 → 7 | 30% fewer queries; measured time did not improve in this sample. |
| `Student#active_trip` | 3 → 2 | One fewer query. |
| `Trip#update_position!` and Solid Cable broadcast | 7 → 7 | No query reduction. |

See [docs/performance.md](docs/performance.md) for methodology, timings, GPS thresholds, and measurement limits. This synthetic scenario is not a production-load benchmark.

## Security and operational limits

The app applies role and company checks in Rails, authorizes trip subscriptions, and includes CSRF protection, a Content Security Policy, filtered parameters, PDF validation, database constraints, and locks for check-in and contract transitions. Fresh scans found no Brakeman warnings or vulnerable Ruby/JavaScript dependencies; these results are snapshots, not a guarantee of security.

GPS requires browser permission and connectivity. Geocoding is synchronous; map, routing, and CEP features use external providers. Contract approval is a human review workflow, not cryptographic signature validation.

The checked-in Compose production-like setup uses local file storage and one PostgreSQL service. A hosted operation still needs deployment, durable backup, monitoring, and privacy policies. Do not use real student data in the demo.

## Credits

NavWay was developed in the context of a Brazilian undergraduate capstone (TCC). Software implementation: **Alex Constantino** ([GitHub: `jconst-dev`](https://github.com/jconst-dev)).

No `LICENSE` file is present in this repository.

## Related projects and documentation

### Native apps

The companion repository [jconst-dev/tcc-app-native](https://github.com/jconst-dev/tcc-app-native) contains Android (Kotlin) and iOS (Swift) Hotwire Native shells. They load the Rails app and request `/configurations/android` or `/configurations/ios` for navigation rules. Android development uses `adb reverse` with the local Rails server; iOS builds require macOS and Xcode tooling. The repository and integration were inspected, but native builds and device behavior were not tested for this README update.

| Document | What it covers |
|---|---|
| [Data model](docs/data-model.md) | Domain relationships and auxiliary Rails databases. |
| [Operations](docs/operations.md) | Development Compose, demo seeds, production-like simulation, and environment variables. |
| [Validation](docs/validation.md) | Dated test, coverage, lint, security-scan, and smoke-test results with their limits. |
| [Baseline validation](docs/baseline-validation.md) | Earlier diagnostic snapshot before the improvement work. |
| [Performance](docs/performance.md) | Query measurements, GPS behavior, and UX feedback checks. |

---

[Português (Brasil)](README.pt-BR.md) · [Project repository](https://github.com/jconst-dev/tcc-app) · [CI workflow](https://github.com/jconst-dev/tcc-app/actions/workflows/ci.yml)
