# Changelog

What changes in each version of Dumpling, from 0.1.0. The detail of each package is in the
changelogs of [`service/`](service/CHANGELOG.md) and [`console/`](console/CHANGELOG.md), which also
have the release candidates before 0.1.0 one by one.

## Unreleased

- Service: Winter 1.1.0; an unexpected error in the background is logged instead of stopping the
  service and the backups in progress.

## 0.5.0

- **Activity:** what happened in a workspace and who did it, live: sources, destinations, configs,
  alerts and API keys created, changed (before and after; a secret only as *changed*) and deleted,
  every connection check, the alerts sent and the backups a retention deleted. One screen with the
  run log, a switch at its top (the run log first); the detail of a source or destination lists its
  last checks. Events and the run log are kept 90 days, or what `KEEP_ACTIVITY_FOR` says (a run
  whose backup is still in the bucket stays). An API key can read it (`event.list`), without the
  alerts and keys. **The database is migrated** when the service starts (schema 5).
- Console: the rail has no count of failing backups (the workspace cards and Backups have it), and
  the run log moved to the Activity: old links to it still open it.
- Backups open sorted by hand (*Manual*), now the first option of the sort.

## 0.4.0

- **Retention:** a config can keep only its last backups, those of the last days, or both, and
  deletes the rest from the bucket after each backup that succeeds. Off by default. It only
  deletes backups Dumpling wrote from this version on, and never lists the bucket.
- **Download a backup** through the service, with its own permission for API keys.
- The test of a destination says whether its access key can write, delete (retention) and read
  (downloads). The database is migrated when the service starts.
- The placeholders of an object key and of the message of an alert are chips under the field,
  each with what it writes: a click adds it where the cursor is.

## 0.3.0

- **Alerts:** a workspace tells you when a backup fails, without anyone looking at the console.
  Each alert is a webhook (Slack, Discord, ntfy or your own) or an email through your SMTP server,
  with its own message (`{config}`, `{error}`…) and, for an email, the name of its sender, and can
  be tested before it is saved, disabled and reordered. The form of an email lists the settings of
  the mail services most used and fills them in. Every failed run of the workspace goes to every enabled alert. They are exported
  and imported with the workspace, their credentials encrypted. Only the admin manages them.
  **The database is migrated** when the service starts (schema 2): nothing is lost, and going back
  to 0.2.0 needs the database of before.
- **API keys limited to some configs** can no longer create, edit, delete or test sources and
  destinations, nor reorder the configs: a source or destination is shared with configs the key
  doesn't reach. A key stored with those permissions loses them when it is used; no schema change.
- **Import:** a file with a run `queued` or `running` (edited by hand) is refused, instead of
  showing a run that never ends.
- **Console:** the Run log is under the canvas in the rail; *Cancel* in the dialogs that import
  workspaces, create one and add a folder closes the dialog instead of leaving the page empty.

## 0.2.0

- **Live runs:** Backups, the run log, the dialog of a run and the canvas follow every run of the
  workspace as it happens, without Refresh: a backup started by its schedule or by a pipeline
  through the API shows up on its own, with its bytes, an estimated percentage (against the last
  backup of that config) and its log line by line. The times count on the clock of the service,
  so a browser with the wrong time shows the same. For scripts,
  [`GET /api/workspaces/{slug}/runs/events`](docs/api.md#follow-every-run-of-a-workspace) streams
  them as Server-Sent Events. No database change.
- **Console:** lists scroll only their rows, with the search and the column titles in place; in
  the pipeline editor a click on a folder of a destination selects the config that writes to it,
  or lights them all when there are several.

## 0.1.9

- **Dumpling as a source:** a source of type *Dumpling* backs up the workspace it is in. Its backup
  is the same file as *Export*, written to a destination on a schedule like any database, so the
  workspace can be imported again if the server is lost (see
  [Restoring a workspace](docs/restore.md#restoring-a-workspace)). No database change.
- **Imports that keep working between versions:** an export of an earlier version is imported by a
  newer Dumpling, so the files a Dumpling source leaves in a bucket stay restorable. A file of a
  newer Dumpling is refused, saying to update.

## 0.1.8

- Service: from this version on, a change of the database is migrated when the service starts,
  keeping its data: no more export before upgrading and import after (see
  [Upgrading](README.md#upgrading); still needed from a version before 0.1.6).
- Service: a stored password or secret key only goes where it was saved for; an edit, test or
  canvas save that points a source or destination elsewhere asks for it again (`422`).
- Service: a small backup, and the start and end of a big one, are tried again on a `503`
  like its parts; a queued run the database can't start no longer blocks its config.
- Console: when the service can't be reached, the errors say so with its URL (*Can't reach the
  Dumpling service at …*) instead of blaming the internet connection.
- Console: a sign-in locked after too many failures says how many minutes are left.
- Console: in Spanish the backups are *backups* everywhere, as in the rail (some texts said
  *respaldos*); the splash comes in the language chosen with the flag, like the console; the
  import says *1 destination*, not *1 destinations*; the object key is *clave del objeto*
  everywhere, as the service says it.
- Console: the warning of a long name only shows when the name would be cut on its node.
- Console: a run shows the duration the service measured (a short one said *0.0 s*), and the
  days of the run log say *1 correcta* in Spanish.
- Service: a source's last check is also the one of each run, so its detail says when a run
  couldn't connect; a server that refuses TLS says so plainly.
- Console: a run that wrote nothing shows no size instead of *0 B*.
- Service: every error and violation carries a stable `code` to decide on (`sources.inUse`).
- Service: `expire_at` of the sign-in is ISO 8601 UTC, like every other time (it was epoch
  milliseconds); the console reads it so.
- Service: `/api/health` answers `application/health+json` (`pass` / `fail`) instead of `up` / `down`.
- Service: creates answer with `Location`; a `limit` out of range in the run log is a `422`.
- Console: a start that fails shows what happened and «Try again», not an endless splash.
- Console: the lists reload when the canvas is saved or a run started from it ends; the
  password button speaks to a screen reader; four font files instead of eighteen.
- Console: *Run again* closes the dialog of the run for good; it could open again.

## 0.1.7

- Console: the dialog of a disabled config says *Disabled* in its *Output* and *Review* steps
  instead of its frequency and cron.

## 0.1.6

- 🔴 **The database changes** (a table `api_key`, and the label and key of each run): export your
  workspaces before upgrading and import them after (see [Upgrading](README.md#upgrading)).
- **API keys.** Each workspace has keys for other systems: a deploy pipeline that backs up its
  database before a migration, a script, a dashboard. A key has the permissions it was given (with
  templates: *Run backups*, *Read only*, *Full access*) and optionally only some configs (then it
  can't create configs nor use the canvas); it is sent as a Bearer token or with Basic auth, shown
  once, and doesn't expire. The new **API keys** screen lists, searches, filters, sorts, creates,
  edits and deletes them. Guide, with a pipeline that backs up before each deploy:
  [`docs/integrations.md`](docs/integrations.md).
- **The ids the API asks for are in the console**, each with a button to copy it: the slug of a
  workspace under its name, the id of a config in its row in Backups and in its dialog, and the id
  of a run in its details. The guide shows where.
- Backups: a column with the config and its id, the status as an icon (an hourglass while queued),
  and the type of each source under its name.
- **A run asked for while its config runs waits its turn** (*Queued*) instead of a 409, and starts
  when that one ends.
- **A label on each run** (`{"label": "v1.4.2"}` on Run now), and who started it: the run log shows
  *API · the key* with the label, filters by who started it and finds a run by its label.
- **Follow a run as it goes:** `GET …/runs/{id}/events` streams it (Server-Sent Events) until it
  ends.
- A session open across an upgrade keeps reaching the routes the new version adds.
- Console: the confirmations before deleting or discarding look as in the design, and so do the
  check boxes and the configs of the form of a key, each now with its id to copy and its source →
  destination; its three templates are the same height.
- Console: Backups keeps what it showed when the service stops answering, under a banner that tries
  again; what is made through the API lands on the canvas, each config between its ends; a dialog
  opened by its URL closes when another screen takes the URL; *Not found* and the detail of a run
  as in the design.
- The error of an S3 server is read as text, without XML entities.

## 0.1.5

- Console: a dragged row drops into place without a flicker of the old order.

## 0.1.4

- **A health check**: `GET /api/health` answers `{"status": "up"}` without a token, or a `503`
  when the database doesn't answer, for load balancers and container checks.

## 0.1.3

- 🔴 **The database changes** (a `position` column in four tables): export your workspaces
  before upgrading and import them after (see [Upgrading](README.md#upgrading)).
- **Order by hand.** Sources, destinations, the folders of a destination and backups drag by a
  handle (⠿) into the order you want, and the service keeps it: the lists, the canvas and an
  export follow it. In Backups it is the *Manual* sort. With a search or a filter on, the handles
  are dimmed.
- API: `PUT /api/workspaces/{slug}/sources/order`, `…/destinations/order` and `…/configs/order`,
  with every id of the workspace in the new order. The folders of a destination come back in the
  order they were sent, no longer alphabetical.

## 0.1.2

- **Export and import of workspaces.** Workspaces exports every workspace to a JSON file, and each
  card exports its own: the canvas (sources, destinations, configs and where they sit), the
  credentials encrypted as they are stored and the run log of the last month. *Import* opens a
  dialog where the file is dropped or chosen; it shows what it adds and adds it, a name already
  taken as `Prod (2)`. The credentials only decrypt with the same `SECRETS_ENCRYPTION_KEY` as the
  Dumpling that exported them. It is how the data crosses a version that changes the schema of
  the database (see [Upgrading](README.md#upgrading)).
- **The image is published** on each release, for amd64 and arm64:
  `ghcr.io/root-101/dumpling:<version>` (`latest`, the last one without `-rc`). The
  `docker-compose.yml` runs it instead of building the repo, so it and `.env.example` are all
  that is needed; `PG_VERSION` is only a build arg now (the published image carries 18).
- API: `GET /api/export` (`?workspace=<slug>` for one) and `POST /api/import`, with the
  permissions `workspace.export` and `workspace.import`.
- Console: the settings of a workspace behind a gear; in the delete confirmation the name to type
  stands out, and Enter deletes once it matches. In Backups, a next run days away reads
  `30 d 5 h`, and the clock at the foot of the table ticks on its own. In Spanish, the screens of
  sources and destinations say *origen* and *destino*. A disabled config shows *Disabled*
  instead of its cron, and its dialog turns the cron off with it.

## 0.1.1

- No changes in the service or the console: the README drops its Railway section, now that the
  [Railway template](https://railway.com/deploy/dumpling) explains the deploy in its overview.

## 0.1.0

The first version, built over the release candidates `0.1.0-rc.1` (2026-10-30) to `rc.8`. What it
has:

- **Foundations:** the service (Winter 1.0.0, drift + SQLite in WAL, slang, Problem Details) and
  the console (Flutter Web, flutter_bloc, go_router), in English and Spanish (the browser's
  language at first). Credentials encrypted with AES-GCM and never returned. `SourceDriver` and
  `DestinationDriver` contracts with a registry of types, the planned ones shown as disabled. CI
  with analyze and tests of both packages.
- **Release:** one image where the service serves the console, with the `pg_dump` of
  `PG_VERSION`; `docker-compose.yml` and `.env.example`; it deploys on Railway (a Volume on
  `/data`). A new console shows on reload (`Cache-Control: no-cache`).
- **Auth:** one admin from the environment, a JWT of 12 h, failed logins limited per IP; an
  expired session signs in again over the screen.
- **Workspaces:** create, edit, delete by typing the name (which cancels its schedules; the files
  in the buckets stay); defaults for new configs; health on each card.
- **Sources and destinations:** PostgreSQL (fields or URL, custom or plain dumps, TLS by default)
  and S3-compatible (our own SigV4, folders as connection points). Forms in steps: name and type,
  then the connection with its test (*Next* waits for it), then options or folders, each new
  folder tested before saving.
- **Canvas:** edited whole and saved in one transaction; configs with cron (UTC, with an ⓘ),
  object key placeholders, compression and enabled, starting with the workspace's defaults; Run
  now, a Test run of every flow, a guide for an empty workspace.
- **Backup engine:** cron scheduler; `pg_dump` → gzip → S3 multipart streamed without touching the
  disk; failed or cut uploads aborted; one run per config at a time, with its status, size, log and
  object key.
- **Backups and run log:** health summary, configs with last and next run, filters and sort, the
  next backup counting down by the second and reloading once due; the run log with filters and the
  detail of each run, its location, log and error selectable.
- **Quality of life:** a path per screen; warnings for long names and double compression; leaving
  an unsaved canvas asks first; a rail that expands from a notch; a splash, skeletons, Not found
  and Connection lost pages.
- **Checked:** restore guide (`docs/restore.md`), security model (`SECURITY.md`), end-to-end test
  in Docker, git history reviewed for secrets, every screen against the design, a manual test from
  scratch, and a code audit (18 findings) and a security audit (10 leads), all fixed.

Since `rc.8`:

- Service: Winter 1.0.0, its first stable version; deleting a workspace cancels the schedules of
  its backups at once; the route table is no longer logged at start.
- Console: the source and destination forms in steps, with the connection test next to its
  fields; an ⓘ by the cron of a config; the next backup counts down by the second and reloads once
  due; the splash of the design; it starts in the language of the browser when it is Spanish;
  locations, logs, errors and connection values can be selected and copied.
