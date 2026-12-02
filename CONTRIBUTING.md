# Contributing

Thanks for helping. This is a monorepo with two packages that share nothing but the HTTP contract:
`service/` (Dart, on Winter) and `console/` (Flutter Web).

## Setup

Both packages pin their Flutter (and Dart) version with [FVM](https://fvm.app) in `.fvmrc`; the
`dart` on your PATH may be older, so prefix every command with `fvm`.

```bash
dart pub global activate fvm
cd service && fvm install && fvm dart pub get
cd ../console && fvm install && fvm flutter pub get
```

How to run each one locally is in the [README](README.md#locally). A `pg_dump` (any PostgreSQL
client) is needed to run backups locally, and Docker for the image and the end-to-end test.

## How the code is organized

Each package follows a house standard, a skill that also serves other projects:
`winter-service-standard` (the service) and `flutter-app-standard` (the console). Where Dumpling
differs on purpose, it says so in [Exceptions to the standards](#exceptions-to-the-standards).

- **Service**: a feature is `controller/` → `logic/service/` → `repo/` (drift), with its models in
  `logic/model/`, all registered in `lib/config/dependencies.dart`; only controllers know about
  HTTP, and repos take named values (never drift companions from outside). Errors are Problem
  Details (RFC 9457) with a stable `code` (`ErrorCode`, the i18n key without `errors.`) and a
  translated `detail` (`lib/i18n/*.i18n.yaml`, both languages; `fvm dart run slang` after editing
  them). Variables of the environment are read only in `lib/config/extended_env.dart`; times are
  `utcNow()` and written with `toJsonDate()`.
- **A change of the export file keeps old files importable**: a new field is optional or has a
  default. What an older import can't read (a rename, a new required field, another structure of
  `settings`, an enum value renamed or removed) raises `TransferFile.version`, with its step in
  `TransferFile.upgrades` (the JSON of the previous version as the new one writes it) and a real
  export of the new version in `test/features/transfer/exports/vN.json`, written with the key of
  the tests. The files already there are never regenerated: `versions_test.dart` imports each one.
- **A change of the tables is a migration**: bump `schemaVersion` in `lib/db/database.dart`, run
  `fvm dart run drift_dev make-migrations` (a snapshot per version in `drift_schemas/`,
  `lib/db/database.steps.dart` and the schema tests in `test/db/migrations/`) and add its
  `fromNToM` step to `AppDatabase.migration`, with a test that migrates data. A published step is
  never edited: a mistake is fixed by a new step.
- **Sources and destinations are drivers**: a new database is a `SourceDriver` (`testConnection`,
  `dump` as a byte stream) and a new storage a `DestinationDriver` (`testConnection`, `upload` from
  a stream), registered by type. Nothing else should need to change.
- **Console**: a feature is `data/rest` (client and DTOs) → `data/repo` → `logic/cubit` and
  `logic/model` → `view`, wired in its `<name>_init.dart`; views only call cubit methods, and open
  screens and dialogs through their `navigator`. The OK states of writes travel on the
  `GlobalEventBus`; what depends on them reloads there. No user-visible text is hardcoded
  (`lib/i18n/*.i18n.yaml`, both languages, then `fvm dart run slang`), and no size or color either
  where `app.styles` or `app.colors` has it.
- **Both**: JSON keys are `snake_case`, times are UTC. A field renamed in the service changes the
  console's DTO in the same change.
- Don't add a dependency for something Dart, Flutter or Winter already does.
- What a database or a bucket sends back is not trusted, even if the admin chose it: bound its size
  and its time, and don't let its bytes throw past a run (see [`DECISIONS.md`](DECISIONS.md#15-remote-servers-are-not-trusted)).
- A change to authentication, credentials, limits or what the logs show updates
  [`SECURITY.md`](SECURITY.md) in the same change.
- A non-obvious decision goes into [`DECISIONS.md`](DECISIONS.md), and a finished roadmap task is
  ticked (`[x]`) in [`ROADMAP.md`](ROADMAP.md), in the same change; it leaves the roadmap once its
  version is released.
- A route added or changed updates [`docs/api.md`](docs/api.md); a screen, URL or action of the
  console, [`docs/console.md`](docs/console.md).
- **Any change to what the console looks like**, in the same change: the design canvas first,
  then its export regenerated ([`docs/design/`](docs/design/README.md): the screens and the PDF),
  [`docs/console.md`](docs/console.md) updated, and what was built compared in the browser with
  the canvas, screen by screen (texts, steps, states), until they match.

## Exceptions to the standards

| Package | Rule of the standard                        | Here, and why                                                                                       |
|---------|---------------------------------------------|-----------------------------------------------------------------------------------------------------|
| Service | Repos are `XTableRepo`, one per table       | `CanvasRepo` keeps the positions of the nodes of three tables: the canvas is one document (DECISIONS) |
| Service | `HEALTHCHECK` in the image                  | The slim image has no HTTP client: the orchestrator or compose checks `/api/health`                 |
| Console | Web, mobile and desktop                     | Web only, on the origin of the service: no CORS, no base URL to configure in the release            |
| Console | Refresh token, `await auth.accessToken`     | The service gives one token per login: an expired session opens *Your session expired* over the screen, not the login |
| Console | `XInitialState` with no data                | Every state carries the `data` snapshot of its cubit: a reload or an error keeps the list on screen |
| Console | `on Exception catch` in repos               | Repos catch everything: a `TypeError` of a malformed answer becomes a `GlobalException` too        |
| Console | Forms in `AppDrawer` / `AppFormDialog`      | Dialogs of the Claude Design canvas (steps, detail); the form cubit is still created by the navigator |
| Console | Paddings from `app.space`                   | Paddings and the geometry of the canvas are the numbers of the Claude Design canvas, matched in the browser |
| Console | `GlobalExceptionType` of the standard       | Adds `conflict`, `notFound`, `offline` and `tooManyRequests`: the screens act on each (the 404 page, the offline banner, the sign-in lock) |
| Console | Version bump and CHANGELOG with each change | One version for both packages, set when it is released (`Version X.Y.Z` commit)                   |

## Tests

Every change comes with its tests (`service/test/` mirrors `service/lib/`; the API is tested in memory
with `test/support/test_app.dart`, and a test that needs a real socket listens on its own port).

| When                                                        | Run                                                                                                        | Time   |
|-------------------------------------------------------------|------------------------------------------------------------------------------------------------------------|--------|
| Every change                                                | `fvm dart analyze && fvm dart test` in `service/`, `fvm flutter analyze && fvm flutter test` in `console/` | ~1 min |
| Touching a run, a driver, the canvas save or the Dockerfile | also `service/tool/e2e/run.sh`: the image, PostgreSQL and S3 in Docker, a backup restored and compared     | ~3 min |

The unit tests run without Docker (an in-memory database, a fake S3); the end-to-end test is the
one that runs a real `pg_dump`, a real upload and a real `pg_restore`. A visual change is also
tried in the browser: the widget tests don't see what a user sees.

## Branches, commits and pull requests

- Work in a branch and open the pull request against `develop`; `main` gets the releases.
- Commit messages start with the part they touch, then what the change does, in the present:

  ```
  Service: the port comes from PORT
  Console: run log and run detail
  ```

- A user-visible change adds a line to the `CHANGELOG.md` of its package.
