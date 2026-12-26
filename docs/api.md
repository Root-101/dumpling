# The API

A tour of the HTTP API of the service, with real requests and responses (taken from a running
service). The console uses exactly these calls; [`console.md`](console.md) says which one each
screen makes.

Everything is under `/api`, on the same port as the console (8080 by default). Any other path is
the console; an unknown path under `/api` is a `404`. The API is always JSON: keys in
`snake_case`, times in ISO 8601 and UTC (`2026-10-30T05:16:13.000Z`), cron schedules in UTC too.

Most things live in a workspace, so most paths start with `/api/workspaces/{slug}`. Ids carry
their kind: `src_…` for sources, `dst_…` for destinations, `cfg_…` for configs, `run_…` for runs,
`key_…` for API keys.

Creating a workspace, source, destination, config or key answers `201` with it and a `Location`
header with its path (`/api/workspaces/production/sources/src_…`).

## Authentication

| Who                                          | How                                                                                          |
|----------------------------------------------|----------------------------------------------------------------------------------------------|
| The console (and anything else that logs in) | `Authorization: Bearer <access_token>`, from [`POST /api/auth/login`](#log-in)              |
| A pipeline, a script, an integration         | An [API key](#api-keys): `Authorization: Bearer dmp_…`, or Basic auth with its id and secret |
| Nobody                                       | Only `POST /api/auth/login`, [`GET /api/health`](#health) and the console's own files       |

There is one user, the admin of the environment (`DUMPLING_ADMIN_USER`, `DUMPLING_ADMIN_PASSWORD`).
Its token lasts 12 hours, has every permission, and there is no refresh: then the console asks to
sign in again. The token goes in a header, never in a cookie, so CORS accepts any origin.

Each route needs a permission (`workspace.list`, `config.run`…). The admin has all of them, also
those a newer version adds after its token was signed. An API key has the ones it was given, and
only in its own workspace: another workspace, or a route it has no permission for, is a `403`.
Without a token, or with an expired one, or a wrong key:

```json
{"type": "about:blank", "title": "Unauthorized", "status": 401, "instance": "/api/workspaces"}
```

## Errors

Every error is a Problem Details (RFC 9457). The `detail` is in English, or in Spanish with
`Accept-Language: es`, and the `instance` is the path of the request. The errors of Dumpling itself
carry a `code` that never changes: decide on it, never on the text.

```http
GET /api/workspaces/nope
Accept-Language: es
```

```json
{
  "type": "about:blank",
  "title": "Not Found",
  "status": 404,
  "detail": "El workspace \"nope\" no existe.",
  "instance": "/api/workspaces/nope",
  "code": "workspaces.notFound"
}
```

| `code`                       | Status | When                                                         |
|------------------------------|--------|--------------------------------------------------------------|
| `auth.invalidCredentials`    | 401    | Wrong username or password                                   |
| `auth.tooManyLoginAttempts`  | 429    | Sign-in locked after too many failures (`Retry-After`)       |
| `workspaces.notFound`        | 404    | No workspace with that slug                                  |
| `sources.notFound`           | 404    | No such source in the workspace                              |
| `sources.inUse`              | 409    | Deleting a source that configs back up                       |
| `destinations.notFound`      | 404    | No such destination in the workspace                         |
| `destinations.inUse`         | 409    | Deleting a destination that configs write to                 |
| `destinations.folderInUse`   | 409    | Removing a folder (or the root) a config writes to           |
| `configs.notFound`           | 404    | No such config in the workspace (or out of an API key's reach) |
| `apiKeys.notFound`           | 404    | No such API key in the workspace                             |
| `runs.notFound`              | 404    | No such run in the workspace (or out of an API key's reach)  |
| `runs.backupUnavailable`     | 409    | Downloading a backup that can't be read (see its `backup`)   |
| `runs.backupMissing`         | 409    | The backup is no longer in the destination (deleted by hand) |
| `runs.credentialsUnreadable` | 409    | A download whose destination has credentials that don't decrypt (another `SECRETS_ENCRYPTION_KEY`) |
| `runs.downloadExpired`       | 404    | A download link unknown, already used or older than a minute |
| `runs.backupUnreadable`      | 502    | The destination refused or failed to give the backup         |

A compressed body (`Content-Encoding`), or one in a charset the service can't decode, is a `415`.
A body that can't be read is a `400` naming the field, and one that breaks a rule a `422` with its
`violations` (the console shows each one under its field):

```json
{"type": "about:blank", "title": "Bad Request", "status": 400, "detail": "$.username: expected a string, got an integer", "instance": "/api/auth/login"}
```

```json
{
  "violations": [
    {"fieldName": "name", "message": "The minimum is 1", "code": "size.min", "params": {"value": 1}},
    {"fieldName": "defaults.schedule", "message": "Not a valid cron expression (minute hour day month weekday)", "code": "validations.cron"},
    {"fieldName": "defaults.compression", "message": "The value must be one of: gzip, none", "code": "isEnum", "params": {"values": ["gzip", "none"]}}
  ],
  "type": "about:blank",
  "title": "Unprocessable Content",
  "status": 422,
  "instance": "/api/workspaces"
}
```

Every violation has a `code`: Winter's own rules (`size.min`, `isEnum`, `notNull`…) and those of
Dumpling (`validations.cron`, `validations.folderPath`, `transfer.notAnExport`…).

Other common answers: `404` for a workspace, source, destination, config or run that doesn't exist
(in that workspace), `409` when something is in use, and `429` above the rate
limit, with `Retry-After`. Every response carries the rate limit headers of the IETF draft
(`RateLimit-Policy: "default";q=600;w=60`, the limit and its window in seconds, and
`RateLimit: "default";r=599;t=60`, the requests left and the seconds until the window frees one).

---

## Log in

```http
POST /api/auth/login
Content-Type: application/json

{"username": "admin", "password": "<password>"}
```

```json
{"access_token": "eyJ…", "expires_in": 43200000, "expire_at": "2026-10-30T17:26:20.834Z"}
```

The token lasts 12 hours (`expires_in` in milliseconds, `expire_at` in UTC, like every time of the API). Wrong
credentials:

```json
{"type": "about:blank", "title": "Unauthorized", "status": 401, "detail": "Wrong username or password", "instance": "/api/auth/login", "code": "auth.invalidCredentials"}
```

Every failure waits a second, and 10 in a row lock the IP for 15 minutes, even with the right
password afterward (`429` with `Retry-After`). A body without `username` or `password` is a `422`
naming the field, like any other body.

## Session

```http
GET /api/auth/session
```

```json
{"username": "admin", "expire_at": "2026-10-30T17:26:20.000Z"}
```

Who the token belongs to and when it expires (epoch milliseconds, to the second). A quick way to
check that a token still works; the console itself doesn't call it.

## Health

```http
GET /api/health
```

```json
{"status": "pass", "checks": {"database": [{"status": "pass"}]}}
```

For load balancers and container checks: no token. It answers in the format of the draft *Health
Check Response Format for HTTP APIs* (`application/health+json`): `pass` means the service answers
and so does its database; if the database doesn't, it is a `503` with `"status": "fail"` (and `fail`
in its check), and the reason goes to the log.

## Types of sources and destinations

The kinds the service knows, the disabled ones too (the console shows them as coming soon). Only an
enabled type can be created.

```http
GET /api/source-types
```

```json
[
  {"type": "postgres", "enabled": true},
  {"type": "dumpling", "enabled": true},
  {"type": "mysql", "enabled": false},
  {"type": "mariadb", "enabled": false},
  {"type": "mongodb", "enabled": false},
  {"type": "redis", "enabled": false}
]
```

```http
GET /api/destination-types
```

```json
[
  {"type": "s3", "enabled": true},
  {"type": "gdrive", "enabled": false},
  {"type": "azure", "enabled": false},
  {"type": "dropbox", "enabled": false},
  {"type": "sftp", "enabled": false}
]
```

```http
GET /api/alert-types
```

```json
[
  {"type": "webhook", "enabled": true},
  {"type": "email", "enabled": true}
]
```

Only for the admin, as every route of [the alerts](#alerts).

## Workspaces

Separate canvases, each one with its sources, destinations, configs and runs. A workspace is named
by its `slug`, made from its name when it is created and never changed after.

### List workspaces

```http
GET /api/workspaces
```

```json
[
  {
    "slug": "e2e",
    "name": "E2E",
    "description": null,
    "color": null,
    "defaults": {"schedule": "0 2 * * *", "compression": "none", "object_key": "{db}/{yyyy}-{MM}-{dd}-{run_id}"},
    "created_at": "2026-10-30T05:16:13.000Z",
    "updated_at": "2026-10-30T05:16:13.000Z",
    "stats": {
      "sources": 3, "destinations": 1, "configs": 3, "failing": 1, "running": 0,
      "last_run_at": "2026-10-30T05:16:17.000Z",
      "preview": [
        {"source": "src_2jk3yrajcjupgams", "destination": "dst_pohrlldk36tlyjd6", "failing": false},
        {"source": "src_qdih6ehueggett6m", "destination": "dst_pohrlldk36tlyjd6", "failing": true}
      ]
    }
  }
]
```

`stats` is only in the list: what the cards of the console show. `failing` counts the configs whose
last run failed, `running` the runs in progress, and `preview` holds the first three configs (the
oldest) with what they connect (trimmed here to two).

### Get a workspace

```http
GET /api/workspaces/e2e
```

The same as in the list, without `stats`.

### Create a workspace

```http
POST /api/workspaces
Content-Type: application/json

{"name": "Docs tour", "description": "Examples of api.md", "color": 4280391411, "defaults": {"schedule": "30 1 * * *"}}
```

`201`:

```json
{
  "slug": "docs-tour", "name": "Docs tour", "description": "Examples of api.md", "color": 4280391411,
  "defaults": {"schedule": "30 1 * * *", "compression": "none", "object_key": "{db}/{yyyy}-{MM}-{dd}-{run_id}"},
  "created_at": "2026-10-30T05:27:24.000Z", "updated_at": "2026-10-30T05:27:24.000Z"
}
```

`color` is an ARGB integer (`0xFF2196F3`), or `null`. The `defaults` are what a new config of the
workspace starts with; a missing one takes the service's: every day at 02:00 UTC, no compression
(the default dump is compressed already) and `{db}/{yyyy}-{MM}-{dd}-{run_id}`. A name whose slug is
taken gets `-2`, `-3`… (`docs-tour-2`).

### Edit a workspace

```http
PUT /api/workspaces/docs-tour
Content-Type: application/json

{"name": "Docs tour (renamed)", "color": null, "defaults": {"schedule": "0 3 * * *", "compression": "gzip", "object_key": "{db}/{run_id}"}}
```

Answers the workspace with the new values. The body replaces everything: a missing `description`
or `color` clears it, and a missing default goes back to the service's. The slug stays. Changing
the defaults doesn't change the configs that already exist.

### Delete a workspace

```http
DELETE /api/workspaces/docs-tour
```

`204`. Deletes the workspace with its sources, destinations, configs and runs. The backup files
already in the buckets stay where they are.

### Export workspaces

```http
GET /api/export?workspace=docs-tour
```

Without `workspace`, every workspace. The file an import reads back:

```json
{
  "format": "dumpling",
  "version": 1,
  "exported_at": "2026-11-05T16:12:40.000Z",
  "workspaces": [
    {
      "workspace": {"name": "Docs tour", "description": "Examples of api.md", "color": 4280391411, "defaults": {"schedule": "30 1 * * *", "compression": "none", "object_key": "{db}/{yyyy}-{MM}-{dd}-{run_id}"}},
      "canvas": {"sources": […], "destinations": […], "configs": […]},
      "secrets": {"src_qnr4bf2dwuxtg3uz": "q1Zk…", "dst_6zzbgd4gbnfidygl": "Rw0C…"},
      "runs": […],
      "alerts": [{"id": "alr_c5m2xkq7hd3wfz4a", "name": "ops-channel", "type": "webhook", "settings": {"host": "hooks.slack.com", "message": null}, "enabled": true}]
    }
  ]
}
```

`canvas` is what [Get the canvas](#get-the-canvas) answers (each node with its `position`).
`secrets` holds the credentials of each source, destination and alert as they are stored: encrypted with
`SECRETS_ENCRYPTION_KEY` and bound to the id of their row, never in clear. `runs` are the runs of
the last 30 days that ended, with their log, oldest first. `alerts` are [the alerts](#alerts) of
the workspace; a file without them (of 0.2.0 or before) is imported the same. `version` is the version of the format,
not of Dumpling: it goes up only when a newer Dumpling writes something an older import can't read.

### Import workspaces

```http
POST /api/import
Content-Type: application/json

{"format": "dumpling", "version": 1, "workspaces": […]}
```

`201` with the workspaces created, as in [Create a workspace](#create-a-workspace). The body is an
export as it came out, of this `version` or any older one: an older file is converted before it is
read, so the file a Dumpling left in a bucket is imported by a newer one. A file of a newer
`version` is refused: update Dumpling to import it. Each workspace is added, never merged: a name already taken gets the first
free `Name (2)`, `Name (3)`…, and its nodes and runs get new ids (the same file can be imported
twice). Everything is checked before the first workspace is written, and a failure deletes the
ones already added: all or none. Its runs are finished ones: a `status` other than `success` or
`failed` is a `400`.

A `422` names what failed: `format` when it isn't an export, `version` when it is one of a newer
Dumpling,
`workspaces[0].secrets.src_…` when a credential doesn't decrypt (another `SECRETS_ENCRYPTION_KEY`),
a field under `workspaces[0].canvas` as in [Save the canvas](#save-the-canvas), or one under
`workspaces[0].alerts[0]` as in [Create an alert](#create-an-alert). The configs come
back enabled or disabled as they were, and their schedules start.

## Sources

The databases to back up. The `password` is write-only: it is stored encrypted and **never
returned**, neither here nor in the canvas. The types are `postgres` and `dumpling`
([the workspace itself](#a-dumpling-source)).

### List sources

```http
GET /api/workspaces/e2e/sources
```

```json
[
  {
    "id": "src_2jk3yrajcjupgams",
    "workspace": "e2e",
    "name": "shop-custom",
    "type": "postgres",
    "settings": {
      "host": "e2e-postgres", "port": 5432, "database": "shop", "username": "dumpling_backup",
      "dump_format": "custom", "ssl_mode": "disable"
    },
    "last_check": {
      "status": "connected", "server_version": "18.6", "tool_version": "pg_dump 18.6", "message": null,
      "duration_ms": 52, "checked_at": "2026-10-30T05:16:13.373091Z"
    },
    "created_at": "2026-10-30T05:16:13.000Z",
    "updated_at": "2026-10-30T05:16:13.000Z"
  },
  …
]
```

They come in the order set by hand ([Reorder sources](#reorder-sources)), a new one last.
`last_check` is the last check of its connection: a [test of the saved source](#test-a-saved-source)
or the one each run makes before dumping, `null` until the first one. `dump_format` is `custom` (`pg_dump -Fc`, for `pg_restore`) or `plain` (SQL); `ssl_mode` is
`require` (the default: TLS without checking the certificate) or `disable`.

### A Dumpling source

A source of type `dumpling` backs up the workspace it is in: its dump is the file of
[Export workspaces](#export-workspaces) for that workspace (the canvas, the credentials encrypted as
they are stored and the runs of the last month), so it goes through a config like any database, to
a destination, on a schedule. [Import workspaces](#import-workspaces) restores it
([`restore.md`](restore.md#restoring-a-workspace)).

```http
POST /api/workspaces/e2e/sources
```

```json
{"name": "this-dumpling", "type": "dumpling", "settings": {}}
```

It has no settings and no secrets (`settings` is `{}`), and a workspace can have several. Its test
always answers `connected`, with the version of Dumpling as `server_version` and no `tool_version`.
The file it writes is indented, as the console downloads an export, and ends in `.json` (`.json.gz`
with gzip); `{db}` in the object key is the slug of the workspace. The file includes the source itself and its configs, so a workspace imported from
it keeps backing itself up.

### Get a source

```http
GET /api/workspaces/e2e/sources/src_2jk3yrajcjupgams
```

One source, as in the list.

### Test a source before saving

What the form's **Test connection** does: the service connects with the data of the form, without
saving anything.

```http
POST /api/workspaces/docs-tour/sources/test
Content-Type: application/json

{"name": "shop", "type": "postgres", "settings": {"connection_url": "postgresql://dumpling_backup:<password>@e2e-postgres:5432/shop?sslmode=disable"}}
```

```json
{"status": "connected", "server_version": "18.6", "tool_version": "pg_dump 18.6", "message": null, "duration_ms": 65, "checked_at": "2026-10-30T05:27:39.632540Z"}
```

The connection goes by fields (`host`, `port`, `database`, `username`, `password`, `ssl_mode`) or
by a `connection_url` (`sslmode` in its query); a field given apart wins over the one of the URL.
The URL is never stored.

A test that doesn't connect is still a `200`; its `status` says what happened, and `message` has
the raw error of the server:

```json
{
  "status": "failed", "server_version": null, "tool_version": "pg_dump 18.6",
  "message": "password authentication failed for user \"dumpling_backup\"",
  "duration_ms": 26, "checked_at": "2026-10-30T05:27:39.860019Z"
}
```

`status` is `connected`, `incompatible` (the server is newer than the `pg_dump` of the image, which
would refuse it), `toolMissing` (no `pg_dump` where the service runs) or `failed`. The console waits
up to 90 seconds for an answer.

When editing a saved source, `?source=src_…` uses its stored password if the form sends none
(`POST /api/workspaces/docs-tour/sources/test?source=src_qnr4bf2dwuxtg3uz`), only while the host,
port, database, user and `ssl_mode` are the saved ones; otherwise a `422` asks for it
(`settings.password`). The same goes for an update, a destination (its endpoint, region, bucket,
access key and path style) and the canvas save.

### Create a source

```http
POST /api/workspaces/docs-tour/sources
Content-Type: application/json

{
  "name": "shop",
  "type": "postgres",
  "settings": {
    "host": "e2e-postgres", "port": 5432, "database": "shop", "username": "dumpling_backup",
    "password": "<password>", "dump_format": "custom", "ssl_mode": "disable"
  }
}
```

`201` with the source, without its password and with `"last_check": null` (saving doesn't test).
Without a password:

```json
{"violations": [{"fieldName": "settings.password", "message": "The field cannot be null", "code": "notNull"}], "type": "about:blank", "title": "Unprocessable Content", "status": 422, "instance": "/api/workspaces/docs-tour/sources"}
```

A disabled type answers `422` too, on `type`: `"This type of source is not available yet"`.

### Edit a source

```http
PUT /api/workspaces/docs-tour/sources/src_qnr4bf2dwuxtg3uz
Content-Type: application/json

{"name": "shop (plain)", "type": "postgres", "settings": {"host": "e2e-postgres", "database": "shop", "username": "dumpling_backup", "dump_format": "plain", "ssl_mode": "disable"}}
```

Answers the source. The body replaces it, except the password: without one, the saved one stays. An
edit that changes the connection clears `last_check`.

### Test a saved source

```http
POST /api/workspaces/docs-tour/sources/src_qnr4bf2dwuxtg3uz/test
```

Answers a check as [before saving](#test-a-source-before-saving), with the stored data, and keeps
it as the source's `last_check`.

### Delete a source

```http
DELETE /api/workspaces/docs-tour/sources/src_qnr4bf2dwuxtg3uz
```

`204`, only when no config backs it up:

```json
{"type": "about:blank", "title": "Conflict", "status": 409, "detail": "Configs back up this source (1): delete them or connect them to another source first.", "instance": "/api/workspaces/docs-tour/sources/src_qnr4bf2dwuxtg3uz", "code": "sources.inUse"}
```

### Reorder sources

```http
PUT /api/workspaces/docs-tour/sources/order
Content-Type: application/json

{"ids": ["src_edygitml5at7vlev", "src_qnr4bf2dwuxtg3uz"]}
```

Answers the sources in their new order. `ids` is every source of the workspace, each once: one
missing, repeated or of another workspace is a `422` on `ids` (`"List every id of the workspace,
each once and nothing else"`), so no source is left without a place. It takes the permission
`source.update`.

`PUT /api/workspaces/{slug}/destinations/order` and `PUT /api/workspaces/{slug}/configs/order` do
the same with the destinations and the configs. The folders of a destination are kept in the order
its `folders` come in a create, an edit or a canvas save.

## Destinations

Where the backups go: an S3-compatible bucket. The `secret_access_key` is write-only: stored
encrypted and **never returned**.

### List destinations

```http
GET /api/workspaces/e2e/destinations
```

```json
[
  {
    "id": "dst_pohrlldk36tlyjd6",
    "workspace": "e2e",
    "name": "bucket",
    "type": "s3",
    "settings": {
      "endpoint": "http://e2e-s3:9000", "region": "us-east-1", "bucket": "e2e-backups",
      "access_key_id": "e2e-access", "path_style": true
    },
    "folders": ["nightly"],
    "last_check": {
      "status": "connected", "server_version": null, "tool_version": null, "message": null,
      "duration_ms": 6, "checked_at": "2026-10-30T05:16:13.474536Z"
    },
    "created_at": "2026-10-30T05:16:13.000Z",
    "updated_at": "2026-10-30T05:16:13.000Z"
  }
]
```

`folders` are the connection points of the destination on the canvas. With none, the root of the
bucket is the only one; once it has folders, configs write to one of them and the root is not a
choice. `path_style` puts the bucket in the path (`http://host/bucket/key`), as MinIO and most
self-hosted storage need.

### Get a destination

```http
GET /api/workspaces/e2e/destinations/dst_pohrlldk36tlyjd6
```

One destination, as in the list.

### Test a destination before saving

```http
POST /api/workspaces/docs-tour/destinations/test
Content-Type: application/json

{
  "name": "backups",
  "type": "s3",
  "settings": {"endpoint": "http://e2e-s3:9000", "bucket": "e2e-backups", "access_key_id": "e2e-access", "secret_access_key": "<secret>", "path_style": true},
  "folders": ["daily", "weekly"]
}
```

```json
{"status": "connected", "server_version": null, "tool_version": null, "message": null, "duration_ms": 24, "checked_at": "2026-10-30T05:28:07.676130Z", "permissions": {"write": "allowed", "delete": "allowed", "read": "unknown"}}
```

The test starts a multipart upload in each folder (or the root) and aborts it: it proves the
endpoint, the keys, the bucket and the permission to write where the backups will go, and leaves no
object. Only that decides `status`. Once connected, `permissions` says what else the access key may
do, each `allowed`, `denied` or `unknown`:

| Permission | Needed for                         | How it is checked                                                                                   |
|------------|------------------------------------|-----------------------------------------------------------------------------------------------------|
| `delete`   | [Retention](#retention)            | Deleting an object that doesn't exist: S3 refuses it without the permission, and nothing is deleted |
| `read`     | [Downloads](#download-a-backup)    | Reading the first byte of the newest backup written there; `unknown` until there is one             |

A run also updates them in the last check of its destination: its first backup checks `read`, and
a retention or a download that is refused sets `denied`. A failure is a `200` with
`"status": "failed"` and the error of the storage:

```json
{"status": "failed", "server_version": null, "tool_version": null, "message": "NoSuchBucket: The specified bucket does not exist", "duration_ms": 4, "checked_at": "2026-10-30T05:28:14.896160Z"}
```

As for sources, `?destination=dst_…` uses the stored secret key of the destination being edited
when the form sends none.

### Create a destination

```http
POST /api/workspaces/docs-tour/destinations
Content-Type: application/json

{
  "name": "backups",
  "type": "s3",
  "settings": {"endpoint": "http://e2e-s3:9000", "bucket": "e2e-backups", "access_key_id": "e2e-access", "secret_access_key": "<secret>", "path_style": true},
  "folders": ["/daily/", "weekly"]
}
```

`201`:

```json
{
  "id": "dst_6zzbgd4gbnfidygl",
  "workspace": "docs-tour",
  "name": "backups",
  "type": "s3",
  "settings": {"endpoint": "http://e2e-s3:9000", "region": "us-east-1", "bucket": "e2e-backups", "access_key_id": "e2e-access", "path_style": true},
  "folders": ["daily", "weekly"],
  "last_check": null,
  "created_at": "2026-10-30T05:28:07.000Z",
  "updated_at": "2026-10-30T05:28:07.000Z"
}
```

`region` defaults to `us-east-1` and `path_style` to `false`. Folders lose the slashes around them
and come back sorted; they take lowercase letters, digits, `-`, `.`, `_` and `/` between them,
never `.` or `..` as a segment (`422` on `folders` otherwise).

### Edit a destination

```http
PUT /api/workspaces/docs-tour/destinations/dst_6zzbgd4gbnfidygl
Content-Type: application/json

{"name": "backups", "type": "s3", "settings": {"endpoint": "http://e2e-s3:9000", "bucket": "e2e-backups", "access_key_id": "e2e-access", "path_style": true}, "folders": ["daily", "weekly", "monthly"]}
```

Answers the destination (here with `"folders": ["daily", "weekly", "monthly"]`, in the order sent). The body replaces
it, `folders` included, except the secret key: without one, the saved one stays. Removing a folder a config writes to is refused:

```json
{"type": "about:blank", "title": "Conflict", "status": 409, "detail": "The config \"Shop daily\" writes to \"daily\": move it before removing that folder.", "instance": "/api/workspaces/docs-tour/destinations/dst_6zzbgd4gbnfidygl", "code": "destinations.folderInUse"}
```

### Test a saved destination

```http
POST /api/workspaces/docs-tour/destinations/dst_6zzbgd4gbnfidygl/test
```

Answers a check as [before saving](#test-a-destination-before-saving), with the stored data and
folders, and keeps it as its `last_check`.

### Delete a destination

```http
DELETE /api/workspaces/docs-tour/destinations/dst_6zzbgd4gbnfidygl
```

`204`, only when no config writes to it (`409` otherwise: `"Configs write to this destination (2):
delete them or connect them to another destination first."`). The backups already in the bucket
stay.

## Canvas

The whole workspace as the canvas draws it: every source, destination and config, each one with
its `position`.

### Get the canvas

```http
GET /api/workspaces/docs-tour/canvas
```

```json
{
  "sources": [
    {
      "id": "src_qnr4bf2dwuxtg3uz",
      "workspace": "docs-tour",
      "name": "shop (plain)",
      "type": "postgres",
      "settings": {"host": "e2e-postgres", "port": 5432, "database": "shop", "username": "dumpling_backup", "dump_format": "plain", "ssl_mode": "disable"},
      "last_check": {"status": "connected", "server_version": "18.6", "tool_version": "pg_dump 18.6", "message": null, "duration_ms": 37, "checked_at": "2026-10-30T05:27:58.379267Z"},
      "created_at": "2026-10-30T05:27:40.000Z",
      "updated_at": "2026-10-30T05:27:49.000Z",
      "position": {"x": 0.0, "y": 0.0}
    }
  ],
  "destinations": [ … ],
  "configs": [ … ],
  "ids": {}
}
```

Each node is what its own endpoint answers, plus `position` (world coordinates; `null` is off the
canvas, waiting in the toolbar). `ids` is only filled after a save.

### Save the canvas

```http
PUT /api/workspaces/docs-tour/canvas
Content-Type: application/json

{
  "sources": [
    {"id": "src_qnr4bf2dwuxtg3uz", "position": {"x": 0, "y": 0}, "name": "shop (plain)", "type": "postgres",
     "settings": {"host": "e2e-postgres", "database": "shop", "username": "dumpling_backup", "dump_format": "plain", "ssl_mode": "disable"}},
    {"id": "new_1", "position": {"x": 0, "y": 160}, "name": "shop (custom)", "type": "postgres",
     "settings": {"host": "e2e-postgres", "database": "shop", "username": "dumpling_backup", "password": "<password>", "ssl_mode": "disable"}}
  ],
  "destinations": [
    {"id": "dst_6zzbgd4gbnfidygl", "position": {"x": 480, "y": 80}, "name": "backups", "type": "s3",
     "settings": {"endpoint": "http://e2e-s3:9000", "bucket": "e2e-backups", "access_key_id": "e2e-access", "path_style": true},
     "folders": ["daily", "weekly"]}
  ],
  "configs": [
    {"id": "cfg_2revrjwd2kgwtv2d", "position": {"x": 240, "y": 0}, "name": "Shop daily", "source_id": "src_qnr4bf2dwuxtg3uz",
     "destination_id": "dst_6zzbgd4gbnfidygl", "folder": "daily", "schedule": "0 */6 * * *", "compression": "gzip",
     "object_key": "{db}/{yyyy}/{MM}/{dd}-{run_id}", "enabled": true},
    {"id": "new_2", "position": {"x": 240, "y": 160}, "name": "Shop weekly", "source_id": "new_1",
     "destination_id": "dst_6zzbgd4gbnfidygl", "folder": "weekly", "schedule": "0 4 * * 0"}
  ]
}
```

Answers the saved canvas, as [Get the canvas](#get-the-canvas), with the id each new node got:

```json
{
  "sources": [ … ],
  "destinations": [ … ],
  "configs": [
    …,
    {
      "id": "cfg_ad5z7chl3vvif6g4",
      "name": "Shop weekly",
      "source_id": "src_edygitml5at7vlev",
      "destination_id": "dst_6zzbgd4gbnfidygl",
      "folder": "weekly",
      "schedule": "0 4 * * 0",
      "next_run": "2026-11-01T04:00:00.000Z",
      …,
      "position": {"x": 240.0, "y": 160.0}
    }
  ],
  "ids": {"new_1": "src_edygitml5at7vlev", "new_2": "cfg_ad5z7chl3vvif6g4"}
}
```

The body is the whole workspace, saved in one transaction (a save that fails changes nothing).
The order of each list is the order the workspace keeps ([Reorder sources](#reorder-sources)):
the console sends them back in the order it got them.

- A node with a saved id replaces it, with the same body as its own `PUT` (a missing secret keeps
  the stored one while it connects to the same place).
- A node whose id starts with `new_` is created. The console makes those ids up, so a config can
  point at a source or destination that isn't saved yet (`"source_id": "new_1"`).
- What the body leaves out is deleted.

Each node is validated as in its own endpoint, with the path of the node in the field
(`configs[0].source_id`). A config must point at a source and a destination of the body, and a
saved id that isn't of the workspace is refused (`"Not a node of this workspace: a new one has an
id that starts with new_"`):

```json
{
  "violations": [
    {"fieldName": "configs[0].source_id", "message": "There is no such source in this workspace"},
    {"fieldName": "configs[0].destination_id", "message": "There is no such destination in this workspace"}
  ],
  "type": "about:blank", "title": "Unprocessable Content", "status": 422, "instance": "/api/workspaces/docs-tour/canvas"
}
```

### Test run

There is no endpoint of its own. The canvas's **Test run** calls, for the complete flows, the
[test of each saved source](#test-a-saved-source) and the
[test before saving of each destination](#test-a-destination-before-saving) with
`?destination=dst_…`, so the folders drawn on the canvas are the ones tested. Nothing is backed up.

## Configs

A config is a backup: a source, a destination (and one of its folders), a schedule and how the
file is named.

### List configs

```http
GET /api/workspaces/e2e/configs
```

```json
[
  {
    "id": "cfg_b2n23owtlcev45ue", "workspace": "e2e", "name": "Nightly custom",
    "source_id": "src_2jk3yrajcjupgams", "destination_id": "dst_pohrlldk36tlyjd6", "folder": "nightly",
    "schedule": "0 3 * * *", "compression": "gzip", "object_key": "{db}/{yyyy}-{MM}-{dd}-{run_id}", "enabled": true,
    "next_run": "2026-10-31T03:00:00.000Z",
    "last_run": {
      "id": "run_gmvky2okdbylpthe", "status": "success",
      "location": "e2e-backups/nightly/shop/2026-10-30-run_gmvky2okdbylpthe.dump.gz", "size_bytes": 140260,
      "error": null, "started_at": "2026-10-30T05:16:13.000Z", "finished_at": "2026-10-30T05:16:13.000Z", …
    },
    "created_at": "2026-10-30T05:16:13.000Z", "updated_at": "2026-10-30T05:16:13.000Z"
  },
  …
]
```

`next_run` is when its schedule runs next (UTC), `null` while it is disabled. `last_run` is its
newest run, as in the [run log](#run-log) (trimmed here), or `null` until it runs: the console tells
healthy from failing configs by it. `folder` is `null` for the root of the destination.

### Get a config

```http
GET /api/workspaces/e2e/configs/cfg_b2n23owtlcev45ue
```

One config, as in the list.

### Create a config

```http
POST /api/workspaces/docs-tour/configs
Content-Type: application/json

{"name": "Shop daily", "source_id": "src_qnr4bf2dwuxtg3uz", "destination_id": "dst_6zzbgd4gbnfidygl", "folder": "daily", "compression": "gzip", "enabled": true}
```

`201`:

```json
{
  "id": "cfg_2revrjwd2kgwtv2d", "workspace": "docs-tour", "name": "Shop daily",
  "source_id": "src_qnr4bf2dwuxtg3uz", "destination_id": "dst_6zzbgd4gbnfidygl", "folder": "daily",
  "schedule": "30 1 * * *", "compression": "gzip", "object_key": "{db}/{yyyy}-{MM}-{dd}-{run_id}", "enabled": true,
  "keep_last": null, "keep_days": null,
  "next_run": "2026-10-31T01:30:00.000Z", "last_run": null,
  "created_at": "2026-10-30T05:28:23.000Z", "updated_at": "2026-10-30T05:28:23.000Z"
}
```

A missing `schedule`, `compression` or `object_key` takes the [defaults of the
workspace](#create-a-workspace) (here its `30 1 * * *`), and a missing `folder` is the root. The
`object_key` is relative to the folder, with placeholders (`{db}`, `{yyyy}`, `{MM}`, `{dd}`,
`{run_id}`) and without extension: the service adds `.dump` or `.sql`, plus `.gz` with gzip. The
folder must be one of the destination's, or the root when it has none:

```json
{"violations": [{"fieldName": "folder", "message": "Choose one of the folders of the destination"}], "type": "about:blank", "title": "Unprocessable Content", "status": 422, "instance": "/api/workspaces/docs-tour/configs"}
```

### Retention

`keep_last` (1 to 10000) and `keep_days` (1 to 36500) of a config, both optional: without them
every backup is kept. After each run that succeeds, the older backups of the config that are
neither among its last `keep_last` nor of the last `keep_days` days are deleted from their
destination; a rule that is missing keeps nothing by itself, and the newest backup always stays.
The run says it in its log (`Retention: deleted 2 backups`) and each run whose file went gets its
`deleted_at`. A backup that can't be deleted (`s3:DeleteObject` denied, the storage down) doesn't
fail the run: its log says why and the next run tries again.

Only backups written since 0.4.0 are deleted, each found by its run: the bucket is never listed, so
older backups and files of anything else stay. Runs that wrote the same object key count as one
backup, and a backup is left alone when its destination was deleted or now points to another
bucket.

```http
GET /api/workspaces/docs-tour/configs/cfg_2revrjwd2kgwtv2d/retention?keep_last=7&keep_days=30
```

```json
{"deletes": 3}
```

How many backups the next run would delete with that retention, before it is saved (permission
`config.get`).

### Edit a config

```http
PUT /api/workspaces/docs-tour/configs/cfg_2revrjwd2kgwtv2d
Content-Type: application/json

{
  "name": "Shop daily", "source_id": "src_qnr4bf2dwuxtg3uz", "destination_id": "dst_6zzbgd4gbnfidygl", "folder": "daily",
  "schedule": "0 */6 * * *", "compression": "gzip", "object_key": "{db}/{yyyy}/{MM}/{dd}-{run_id}", "enabled": false
}
```

Answers the config; disabled, its `next_run` is `null`. The body replaces it, with the same
defaults as on create.

### Delete a config

```http
DELETE /api/workspaces/docs-tour/configs/cfg_2revrjwd2kgwtv2d
```

`204`.

### Run now

```http
POST /api/workspaces/e2e/configs/cfg_b2n23owtlcev45ue/run
Content-Type: application/json

{"label": "v1.4.2"}
```

The body is optional. `label` names what asked for the run (a version, a commit): up to 64 letters,
digits, `.`, `_` or `-`, a `422` otherwise; the run log shows it and
[finds runs by it](#run-log). `202` with the run just started; it goes on in the background:

```json
{
  "id": "run_nxp6zspfy62edr5k", "workspace": "e2e",
  "config_id": "cfg_b2n23owtlcev45ue", "config_name": "Nightly custom",
  "source_name": "shop-custom", "source_type": "postgres",
  "destination_name": "bucket", "destination_type": "s3",
  "trigger": "manual", "status": "running", "label": "v1.4.2", "key_id": null, "key_name": null,
  "location": null, "size_bytes": 0, "error": null,
  "started_at": "2026-10-30T05:26:56.000Z", "finished_at": null, "duration_ms": null
}
```

It runs the config as it is saved, enabled or not. A config runs once at a time: asked for while
one of it runs, the run comes back `queued` and starts on its own when that one (and those queued
before it) end; its `started_at` is then when it really started. A scheduled run that finds its
config running is skipped, as before. With an API key, `trigger` is `api` and `key_id` and
`key_name` say which key; the key needs `config.run`, and one limited to some configs gets a `404`
for the others. The console follows a run with [its detail](#a-run-and-its-log) every 2 seconds; a
pipeline can follow [its events](#follow-a-run) instead.

## Runs

Every run of the workspace, scheduled (`"trigger": "schedule"`), Run now of the console
(`"manual"`) or asked for with an API key (`"api"`, with `key_id` and `key_name`). A run
keeps the names of its config, source and destination as they were, so it reads the same after
they change; deleting its config keeps the run, with `config_id` set to `null`. There is no list of
backups apart: the successful runs are it, and their `location` (bucket and key) is where each
backup is.

### Run log

```http
GET /api/workspaces/e2e/runs?status=failed&config=cfg_hleo4cvfwnc6tmtp&limit=1
```

```json
[
  {
    "id": "run_ity2nnvvzj62r7tf", "workspace": "e2e",
    "config_id": "cfg_hleo4cvfwnc6tmtp", "config_name": "Broken",
    "source_name": "shop-broken", "source_type": "postgres",
    "destination_name": "bucket", "destination_type": "s3",
    "trigger": "manual", "status": "failed",
    "location": null, "size_bytes": 0,
    "error": "Could not connect: password authentication failed for user \"dumpling_backup\"",
    "started_at": "2026-10-30T05:16:17.000Z", "finished_at": "2026-10-30T05:16:17.000Z", "duration_ms": 41
  }
]
```

`started_at` and `finished_at` are stored to the second; `duration_ms` is measured by the run itself
(a run cut by a stop of the service gets it from those times). Newest first. Every filter is
optional: `status` (`queued`, `running`, `success`, `failed`), `trigger` (`schedule`, `manual`,
`api`), `label` (exact), `source_type`, `destination_type`, `config` (an id) and `limit` (1 to 200,
200 by default). An API key limited to some configs only sees their runs. A filter that is none of
its values (or a `limit` that is not a number) is a `400`; a `limit` out of 1–200, a `422` naming
`limit`:

```json
{"type": "about:blank", "title": "Bad Request", "status": 400, "detail": "The query param status must be one of: queued, running, success, failed", "instance": "/api/workspaces/e2e/runs"}
```

### A run and its log

```http
GET /api/workspaces/e2e/runs/run_nxp6zspfy62edr5k
```

```json
{
  "id": "run_nxp6zspfy62edr5k", "config_name": "Nightly custom", "status": "success",
  "location": "e2e-backups/nightly/shop/2026-10-30-run_nxp6zspfy62edr5k.dump.gz", "size_bytes": 140259,
  "error": null, "started_at": "2026-10-30T05:26:56.000Z", "finished_at": "2026-10-30T05:26:56.000Z", "duration_ms": 0,
  …,
  "log": [
    {"at": "2026-10-30T05:26:56.473057Z", "message": "Checking the connection to shop-custom"},
    {"at": "2026-10-30T05:26:56.540295Z", "message": "Connected: 18.6, pg_dump 18.6"},
    {"at": "2026-10-30T05:26:56.540858Z", "message": "Dumping into bucket: e2e-backups/nightly/shop/2026-10-30-run_nxp6zspfy62edr5k.dump.gz (gzip)"},
    {"at": "2026-10-30T05:26:56.732572Z", "message": "Uploaded 140259 bytes in 0 s"}
  ]
}
```

The run as in the log (trimmed here: it also has `destination_id` and `object_key`, where its
file is, `deleted_at`, when its retention deleted it, and `missing_at`, when a download found it
gone), plus `backup` when it succeeded and its
`log`. `backup` says what can be done with the file:

| `backup`              | The file                                                             |
|-----------------------|----------------------------------------------------------------------|
| `available`           | Can be [downloaded](#download-a-backup)                              |
| `deleted`             | Was deleted by the [retention](#retention) of its config             |
| `replaced`            | A later run wrote the same object key over it                        |
| `missing`             | A download found it gone: deleted or moved outside Dumpling          |
| `old`                 | Was written before 0.4.0: Dumpling doesn't know its object           |
| `destination_changed` | Its destination was deleted or now points to another bucket          |
| `read_denied`         | The last check of its destination says it can't read (`s3:GetObject`) |

The `log` has technical lines, in English, like the tools
it runs. The log is written when the run ends; while it runs, `size_bytes` and `location` already
show the progress. A failed run keeps the error of `pg_dump` or of the storage in `error`, which
names hosts and databases but never passwords:

```json
"log": [
  {"at": "2026-10-30T05:16:17.067286Z", "message": "Checking the connection to shop-broken"},
  {"at": "2026-10-30T05:16:17.086963Z", "message": "Failed: Could not connect: password authentication failed for user \"dumpling_backup\""}
]
```

### Download a backup

```http
POST /api/workspaces/e2e/runs/run_nxp6zspfy62edr5k/download
```

`201`:

```json
{"url": "/api/downloads/dl_k3xq…", "expires_at": "2026-10-30T05:27:56.000Z"}
```

A link to the file of the run, for a browser: it works once, for a minute, and without a token
(the ticket in it is the credential). Permission `run.download`, which a key limited to some configs
has only for their runs. A `409` (`runs.backupUnavailable`) unless `backup` is `available`. The
service opens the object before it answers: a `409` (`runs.backupMissing`) when it is no longer in
the destination (the run is `missing` from then on), a `502` (`runs.backupUnreadable`) when the
storage refuses.

```http
GET /api/downloads/dl_k3xq…
```

The file as the destination gives it, streamed through the service (`Content-Disposition:
attachment`, `Content-Length` when the storage says it). A `404` (`runs.downloadExpired`) for a
link unknown, used or expired; a `502` (`runs.backupUnreadable`) with the error of the storage when
it refuses, which also sets `read` to `denied` in the last check of the destination.

### Follow a run

```http
GET /api/workspaces/e2e/runs/run_nxp6zspfy62edr5k/events
Authorization: Bearer dmp_…
```

The run as [Server-Sent Events](https://html.spec.whatwg.org/multipage/server-sent-events.html)
(`text/event-stream`, permission `run.get`), until it ends: an event `run` with it at once and on
each change (queued → running, the bytes uploaded), a comment `: …` every 15 s so no proxy closes
the connection, and an event `end` with the run as [its detail](#a-run-and-its-log) once it is no
longer queued or running. Then the service closes the stream. A run that already ended answers
`end` at once, so a dropped connection just asks again.

```text
event: run
data: {"id":"run_nxp6zspfy62edr5k","status":"queued",…}

event: run
data: {"id":"run_nxp6zspfy62edr5k","status":"running","size_bytes":0,…}

event: end
data: {"id":"run_nxp6zspfy62edr5k","status":"success","location":"e2e-backups/…","log":[…],…}
```

[`integrations.md`](integrations.md) has a pipeline that starts a backup and waits for it with
`curl`.

### Follow every run of a workspace

```http
GET /api/workspaces/e2e/runs/events
Authorization: Bearer …
```

Every run of the workspace as it changes, as Server-Sent Events (permission `run.get`), while the
client listens: the service never closes it. What the console follows. A key limited to some
configs gets only their runs.

- `hello` first, with `now`: the time of the service.
- `run` with each run queued or running right now, and then on each change of any run: queued,
  started, a line of its log, the bytes of its dump (once a second at most) and its end.

```text
event: hello
data: {"now":"2026-12-02T20:39:04.894Z"}

event: run
data: {"now":"2026-12-02T20:39:05.120Z","next_run":"2026-12-03T02:00:00.000Z","run":{"id":"run_k7kilvjrrilpno5q","status":"running","size_bytes":1048576,"log":[…],"expected_bytes":52428800,…}}
```

| Field                | What it is                                                                                       |
|----------------------|--------------------------------------------------------------------------------------------------|
| `now`                | The time of the service when it sent the event: count with it, not with the clock of the client   |
| `next_run`           | When the config of the run runs next; `null` while it is disabled                                 |
| `run`                | The run as in [its detail](#a-run-and-its-log), with the lines of `log` written so far            |
| `run.size_bytes`     | While it runs, what the dump gave so far (the detail only counts the parts already uploaded)      |
| `run.expected_bytes` | The size of the last run of its config that succeeded, to estimate how far it is; `null` if none  |

A connection that drops just asks again: the runs in progress come first.

## API keys

Keys another system uses the API of one workspace with: a deploy pipeline that backs up before a
migration, a script, a dashboard. Each key has a name, the permissions it was given (from those of
the routes of a workspace: never the session, the other workspaces, export, import nor the keys
themselves, so a key can't make another) and, optionally, the only configs it reaches: then it only
runs those, and only sees them and their runs. Only the admin manages them (`apikey.list`,
`apikey.create`, `apikey.update`, `apikey.delete`). They are not part of an
[export](#export-workspaces), and deleting the workspace deletes them.

A key is `dmp_<16 characters>_<secret>`. Send it as `Authorization: Bearer dmp_…`, or with Basic
auth: the user is the key's id (`key_<the same 16 characters>`) and the password its secret. A
wrong key is a `401` and counts as a failed login of its IP: the same wait, and the same lock after
10 in a row.

### List API keys

```http
GET /api/workspaces/e2e/keys
```

```json
[
  {
    "id": "key_7h2k9q4mxcd5fe3a", "workspace": "e2e", "name": "deploy-key",
    "permissions": ["config.list", "config.run", "run.list", "run.get"],
    "config_ids": ["cfg_b2n23owtlcev45ue"],
    "created_at": "2026-11-06T18:02:11.000Z", "updated_at": "2026-11-06T18:02:11.000Z",
    "last_used_at": "2026-11-07T02:06:40.000Z",
    "last_run": {"id": "run_nxp6zspfy62edr5k", "config_name": "Nightly custom", "label": "v1.4.2", "status": "success", "started_at": "2026-11-07T02:06:40.000Z"}
  }
]
```

In their order. `config_ids` empty: every config of the workspace, new ones too. `last_used_at` is
the last request it made (written at most once a minute), and `last_run` the last run it started.

### Create an API key

```http
POST /api/workspaces/e2e/keys
Content-Type: application/json

{"name": "deploy-key", "permissions": ["config.run", "run.get"], "config_ids": ["cfg_b2n23owtlcev45ue"]}
```

`201` with the key as in the list, plus the key itself in `key`, the only time it comes: the
service keeps only its hash.

```json
{"id": "key_7h2k9q4mxcd5fe3a", "name": "deploy-key", …, "key": "dmp_7h2k9q4mxcd5fe3a_4fKq9ZtR2wLx8NvB1cHs6YpJ0eMa3UdG"}
```

A permission a key can't have, none, or a config of another workspace is a `422` on `permissions`
or `config_ids`. The limit to some configs applies to `config.list`, `config.get`, `config.update`,
`config.delete`, `config.run`, `run.list` and `run.get`: `config_ids` without one of them is a
`422`, and so is a limited key with `config.create`, `canvas.get`, `canvas.save` or the `create`,
`update`, `delete` and `test` of sources and destinations (the canvas reads and saves every config,
a config it created would be out of its reach, and a source or destination is shared with the
other configs). A limited key gets a `403` from `PUT …/configs/order`. Keys don't expire: to renew one, create another and delete the old one.

### Edit an API key

```http
PUT /api/workspaces/e2e/keys/key_7h2k9q4mxcd5fe3a
```

The same body as to create it: the name, the permissions and the configs change, the secret never.

### Reorder API keys

```http
PUT /api/workspaces/e2e/keys/order
Content-Type: application/json

{"ids": ["key_7h2k9q4mxcd5fe3a", "key_m3x8p1raw2c4vd6q"]}
```

As [the sources](#reorder-sources): every key of the workspace, each once, in the new order.

### Delete an API key

```http
DELETE /api/workspaces/e2e/keys/key_7h2k9q4mxcd5fe3a
```

`204`. Whatever uses it gets a `401` from its next request; the runs it started stay, with its name.

## Alerts

Who is told, outside the console, when a backup fails. A workspace has any number of alerts, each
of a type (`webhook`, `email`) with the settings of that type. Every run of the workspace that ends
`failed` (by its schedule, by hand or by a key) is sent to every enabled alert: three tries, and a
send that fails changes nothing of the run. Only the admin manages them (`alert.list`, `alert.get`,
`alert.create`, `alert.update`, `alert.delete`, `alert.test`): no API key can have those
permissions. Deleting the workspace deletes them.

### List alerts

```http
GET /api/workspaces/e2e/alerts
```

```json
[
  {
    "id": "alr_c5m2xkq7hd3wfz4a", "workspace": "e2e", "name": "ops-channel", "type": "webhook",
    "settings": {"host": "hooks.slack.com", "message": null},
    "enabled": true,
    "last_send": {"status": "sent", "message": null, "test": false, "duration_ms": 214, "sent_at": "2026-12-04T03:00:12.000Z"},
    "created_at": "2026-12-03T18:02:11.000Z", "updated_at": "2026-12-03T18:02:11.000Z"
  },
  {
    "id": "alr_w7d3p9nb2k5vxe6r", "workspace": "e2e", "name": "dba-mail", "type": "email",
    "settings": {"host": "smtp.example.com", "port": 587, "security": "starttls", "username": "dumpling", "from": "dumpling@example.com", "from_name": null, "to": ["dba@example.com"], "subject": null, "message": null},
    "enabled": false, "last_send": null, …
  }
]
```

In their order. The secrets never come back: the URL of a webhook (only its `host` is kept in
clear) and the password of an email. `last_send` is the last thing it sent, a failed run or a test
(`test`), with `status` `sent` or `failed` and, when it failed, why in `message`
(`hooks.slack.com answered HTTP 404`). It is kept in memory: `null` until it sends something after
the service starts. `GET …/alerts/{id}` answers one.

### Create an alert

```http
POST /api/workspaces/e2e/alerts
Content-Type: application/json

{"name": "ops-channel", "type": "webhook", "settings": {"url": "https://hooks.slack.com/services/T0/B0/x", "message": "Backup failed: {config} · {error}"}}
```

`201` with the alert as in the list, enabled.

| Type      | `settings`                                                                                                                                         |
|-----------|----------------------------------------------------------------------------------------------------------------------------------------------------|
| `webhook` | `url` (`http://` or `https://`, write-only), `message`                                                                                               |
| `email`   | `host`, `port` (by default the one of `security`), `security` (`starttls` 587, the default; `tls` 465; `none` 25), `username` and `password` (write-only; both or none), `from`, `from_name` (the name beside it; `Dumpling` without one), `to` (1 to 20 addresses), `subject`, `message` |

`message` and `subject` are optional templates. Without them: `Backup failed: {config} ({source} →
{destination}) · {error}` and `Backup failed: {config}`. They take `{workspace}`, `{config}`,
`{source}`, `{destination}`, `{error}`, `{run_id}`, `{started_at}` and `{duration}`; any other
`{name}` is a `422`. The subject is one line. What is sent is in English, as the errors of a run.

A webhook gets a `POST` with this JSON (`run` as in [the run log](#run-log)); `text` and `content`
are the message, for Slack and Discord. Its answer is not read beyond the status: any `2xx` is
sent, a redirect is not followed.

```json
{
  "event": "run.failed",
  "workspace": "e2e",
  "run": {"id": "run_nxp6zspfy62edr5k", "config_id": "cfg_b2n23owtlcev45ue", "config_name": "Nightly custom", "status": "failed", "error": "pg_dump: connection refused", …},
  "text": "Backup failed: Nightly custom (orders-db → r2-backups) · pg_dump: connection refused",
  "content": "Backup failed: Nightly custom (orders-db → r2-backups) · pg_dump: connection refused"
}
```

### Edit an alert

```http
PUT /api/workspaces/e2e/alerts/alr_c5m2xkq7hd3wfz4a
```

The same body as to create it. A secret left out keeps the stored one; the password of an email
only while `host`, `port`, `security` and `username` stay the same, otherwise it is a `422` asking
for it. Another `type` needs its own secrets.

### Enable or disable an alert

```http
PUT /api/workspaces/e2e/alerts/alr_c5m2xkq7hd3wfz4a/enabled
Content-Type: application/json

{"enabled": false}
```

The alert as in the list. A disabled one keeps everything and sends nothing but tests.

### Test an alert

```http
POST /api/workspaces/e2e/alerts/test
POST /api/workspaces/e2e/alerts/test?alert=alr_c5m2xkq7hd3wfz4a
POST /api/workspaces/e2e/alerts/alr_c5m2xkq7hd3wfz4a/test
```

The first two take the body of [Create an alert](#create-an-alert) and save nothing: the form
before it is saved, and with `?alert=` the stored secrets of the alert being edited fill the ones
left out. The third sends with a saved alert and keeps the result as its `last_send`. All send a
fixed test message in the language of the request (`Accept-Language`), not the alert's own; a
webhook gets `"event": "test"`. `200` with what happened, at most 10 s later:

```json
{"status": "failed", "message": "hooks.slack.com answered HTTP 404", "test": true, "duration_ms": 187, "sent_at": "2026-12-04T15:02:11.000Z"}
```

### Reorder alerts

```http
PUT /api/workspaces/e2e/alerts/order
```

As [the sources](#reorder-sources): every alert of the workspace, each once, in the new order.

### Delete an alert

```http
DELETE /api/workspaces/e2e/alerts/alr_c5m2xkq7hd3wfz4a
```

`204`.

## Activity

What happened in a workspace and who did it, kept 90 days unless [`KEEP_ACTIVITY_FOR`](../README.md#how-long-the-activity-is-kept) says
otherwise (permission `event.list`): sources,
destinations, configs, alerts and API keys created, changed and deleted (from their routes, the
canvas or an import), the workspace changed or imported, every connection check, the alerts sent
and the backups a retention deleted. An API key never sees the events of the alerts nor of the
keys. Events are not exported.

### List the activity

```http
GET /api/workspaces/e2e/events?kind=check&subject=src_4f7k2m9q1x8c3v6b&limit=5
```

Newest first. All filters are optional: `kind` (`change`, `check`, `alert`, `retention`), `actor`
(`admin`, `key`, `system`), `subject_type` (`source`, `destination`, `config`, `alert`, `apikey`,
`workspace`), `subject` (its id), `limit` (1 to 200, the default) and `before` (the id of the last
event of the page before: only older ones).

```json
[{
  "id": "evt_q2w7e9r4t1y6u3i8",
  "workspace": "e2e",
  "kind": "change",
  "type": "source.updated",
  "actor": {"kind": "key", "id": "key_n4b8v2c6x1z9m3l7", "name": "deploy"},
  "subject": {"type": "source", "id": "src_4f7k2m9q1x8c3v6b", "name": "orders-db"},
  "data": {"changes": [
    {"field": "settings.host", "before": "pg.internal", "after": "pg2.internal"},
    {"field": "settings.password", "secret": true}
  ]},
  "created_at": "2026-12-06T14:16:02.000Z"
}]
```

| Field     | What it is                                                                                     |
|-----------|------------------------------------------------------------------------------------------------|
| `type`    | `<subject>.created`, `.updated`, `.deleted`; `alert.enabled`, `alert.disabled`, `alert.sent`; `source.checked`, `destination.checked`; `workspace.updated`, `workspace.imported`; `retention.deleted` |
| `actor`   | The admin (`id` `null`), an API key, or Dumpling itself (`system`): a run, with its id and config |
| `subject` | What it is about, with its name at that moment                                                 |
| `data`    | A change: `changes`, each field with `before` and `after`; a secret only says `"secret": true`, never its value. A change from the canvas has `"via": "canvas"`. A check: `check` and the `previous` one. An alert: `send`, `to` (the host or the addresses) and the `run`. A retention: `keep_last`, `keep_days` and the `backups` deleted |

Every test of a saved source or destination is recorded; a run records its source's check only
when its result differs from the one before. The test of a form not saved is not.

### Follow the activity

```http
GET /api/workspaces/e2e/events/stream
```

Server-Sent Events (permission `event.list`) while the client listens: `hello` with `now` first,
then an `event` with each one as it is recorded, as in the list. A connection that drops misses
what happened meanwhile: list again.

```text
event: hello
data: {"now":"2026-12-06T14:16:00.000Z"}

event: event
data: {"id":"evt_q2w7e9r4t1y6u3i8","kind":"change","type":"workspace.updated",…}
```
