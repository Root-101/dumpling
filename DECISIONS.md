# Design decisions

Why Dumpling behaves the way it does where that is not obvious from the code. When a decision
changes, update it here.

## 1. One image, one server

The service serves the console's web build as static files, on the same origin as the API
(`/api/…`; any other path answers the console's `index.html`, so its routes survive a reload).

| Decision                                  | Why                                                                                                                      |
|-------------------------------------------|--------------------------------------------------------------------------------------------------------------------------|
| No separate server for the console        | One container, one port, one thing to update. Unlike feather-io, nothing else is served that must be kept off its origin |
| The console calls the origin it came from | No URL to configure in the release; in development `web/env.js` points it to the service                                 |
| `pg_dump` inside the image, from PGDG     | The official packages of PostgreSQL, with fixes for every supported major; `PG_VERSION` (a build arg) chooses which one  |

## 2. The service connects, never the console

Connection tests, dumps and uploads all run in the service. The browser only talks to the API.

The databases worth backing up usually live in a private network the browser can't reach, and
credentials that never travel to the browser can't leak from it.

## 3. Credentials encrypted, bound to their row

Database passwords and S3 secret keys are stored with AES-256-GCM, the key derived from
`SECRETS_ENCRYPTION_KEY`, a random nonce per value and the id of the source or destination as
associated data.

| Decision                      | Why                                                                                                  |
|-------------------------------|------------------------------------------------------------------------------------------------------|
| Encrypted, not hashed         | They are needed back in plain text to connect                                                        |
| The row id as associated data | A value copied onto another row (by hand in SQLite, or a bug) fails to decrypt instead of being used |
| Never returned by the API     | The console only needs to know there is one; an edit without a new password keeps the saved one      |
| Kept only for the same place  | An edit or a test that changes where it connects (host, user, bucket…) gets the secret typed again: whoever may edit or test (an API key) can't send the stored one to its own server |

## 4. `pg_dump` gets its connection in the environment

`pg_dump` runs with `PGHOST`, `PGPORT`, `PGUSER`, `PGDATABASE` and `PGPASSWORD`, and only
`--format`, `--no-password` and `--lock-wait-timeout` (1 minute: a table locked by a migration
fails the run instead of leaving it running forever) as arguments. Its environment is the service's without its secrets
and without any other `PG*` variable; `PGSSLMODE` comes from the source (§14).

- The arguments of a process are visible to every user of the machine (`ps`); the environment is
  not.
- libpq reads a `--dbname` that contains `=` as a whole connection string, so a database name could
  change the host or the TLS files. `PGDATABASE` is always just a name.
- A `PGSERVICE` or `PGPASSFILE` of the machine must not change where a backup goes, and `pg_dump`
  has no reason to see `JWT_SECRET`.

## 5. Compatibility of `pg_dump` and the server

The test of a source reads `server_version_num` and compares its major with the `pg_dump` of the
image: a server **newer** than `pg_dump` is reported as not compatible, before any run tries. The
check is repeated before every run.

`pg_dump` refuses servers newer than itself, and its error says little to someone who only sees a
failed backup. Older servers are fine: `pg_dump` dumps them all.

## 6. A run streams from end to end

`pg_dump` → gzip (when the config asks for it) → parts of 16 MiB → S3 multipart upload; a dump that
fits in one part is a single `PutObject`.

| Decision                                 | Why                                                                                                                                 |
|------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------|
| Never on disk                            | A database can be bigger than the free disk of the container, and a dump on disk is one more copy of the data to protect            |
| 16 MiB parts                             | Memory stays at a few parts. S3 allows 10 000 parts, so a backup can reach ~156 GiB; bigger ones would need bigger parts            |
| A failed run aborts its multipart upload | No half file stays in the bucket looking like a backup, nor parts that cost storage                                                 |
| Our own S3 client (SigV4)                | Only `PutObject`, multipart, `DeleteObject` and `GetObject` are needed; `minio` (the package) can't abort an upload by its id, which the previous point requires |
| The extension comes from the engine      | `.dump` or `.sql` by the dump format, plus `.gz` by the compression: an object key with its own extension could lie about the file  |
| No compression by default                | The default dump (`-Fc`) is compressed already: gzip on top costs CPU for almost nothing. A plain SQL dump can still ask for gzip     |
| No `.` or `..` folders in an object key  | The URL drops them after signing, so S3 would reject every upload; `{db}` always renders as one folder                              |
| A call that fails for a moment is retried | Three tries on a 5xx, a 429 or a network error, for the single upload, the start, each part and the completion: one `SlowDown` shouldn't throw away a backup nor the parts already sent |

## 7. Tests that leave nothing behind

The test of a destination starts a multipart upload in each of its folders (or the root) and aborts
it. That proves the endpoint, the credentials, the bucket and the **write** permission where the
backups will go, and leaves no object: a bucket used for backups shouldn't fill with test files.

The **Test run** of the canvas does the same for every complete flow, without backing anything up.

## 8. The canvas is saved whole

`PUT /api/workspaces/{slug}/canvas` receives every source, destination and config of the workspace
and saves them in one transaction; what it leaves out is deleted. New nodes carry an id made up by
the console (`new_…`), which the response maps to the saved one.

- The canvas is edited as a whole (move, connect, delete, undo by not saving) and one **Save**
  is what the user expects; saving node by node would leave half-edited pipelines live.
- One transaction: a save that fails changes nothing.
- Only complete flows (source → config → destination) are sent: an orphan config can't run, and
  the service rejects it.

## 9. Folders of a destination

A bucket without folders has one connection point, its root. Once it has a folder, each folder is a
connection point and the root is not; adding the first one disconnects the configs on the root.

Mixing both would make it easy to scatter backups at the root of a bucket meant to be organized
by folders; the object key of a config is relative to the folder it writes to.

## 10. Time is UTC

Every time is stored and sent in UTC, and schedules are cron expressions in UTC. The console shows
the UTC time with the local one smaller next to it.

A server, its database and its users can be in three time zones; a schedule in UTC means the same
for all of them and has no daylight-saving jumps (a local 02:30 can happen twice, or never).

## 11. Runs

| Decision                                                  | Why                                                                                                       |
|-----------------------------------------------------------|-----------------------------------------------------------------------------------------------------------|
| One run per config at a time (`409` for a second Run now) | Two dumps of the same database at once double its load and race to write the same key                     |
| Runs left running by a stop are marked failed at start-up | Their process is gone: "running" forever would hide that the backup didn't happen                         |
| Their multipart upload is aborted at start-up             | The run keeps its upload id (`pending_upload`): parts left behind are billed until aborted                 |
| The log of a run is written when it ends                  | One write per run instead of one per line; while it runs, its size and location already show the progress |
| The run log lists the 200 newest runs                     | Enough for months of daily backups in a workspace, in one request; paging when someone needs more         |
| The error of a run or a connection check is kept in English | A run has no request to take a language from, a check is kept for runs too, and PostgreSQL or S3 answer in their own words |
| An error in the background that nobody awaits is logged, the service goes on (`Winter.run`) | A failed write of the progress of one run would otherwise end the process, with every other backup in progress |

## 12. Authentication: one admin, a 12 h token

The only user is the admin from the environment (`DUMPLING_ADMIN_USER`, `DUMPLING_ADMIN_PASSWORD`).
The login returns a JWT of 12 hours, with no refresh: then the console asks to sign in again.

| Decision                                                                                             | Why                                                                                                                                            |
|------------------------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------|
| One user from the environment                                                                        | Dumpling is run by whoever runs the databases; users and roles are out of 0.1.0                                                                |
| The token in a header, never a cookie                                                                | No CSRF, and CORS can accept any origin (the console in development runs on another one)                                                       |
| No refresh token                                                                                     | One less secret to store and rotate; signing in twice a day is acceptable for an admin tool                                                    |
| 1 s per failed login, 10 failures lock the IP for 15 minutes, even with the right password afterward | Slows guessing to about one try per second and connection, and stops parallel attacks; a lock that ends on success would invite waiting it out |

## 13. General request limit: 600 per minute and IP

Winter's `RateLimiterFilter` is the first global filter (`RATE_LIMIT_REQUESTS`,
`RATE_LIMIT_WINDOW_SECONDS`; `0` disables it).

Only the console calls the service, a few requests per screen and one every 2 seconds while a Run
now is followed: far below 600. Above it, something is wrong, and stopping it before bodies are
read or tokens checked is cheap. Behind your own proxies, `TRUSTED_PROXIES` makes it count the
client's IP, not the proxy's.

| Decision                                                  | Why                                                                                                                       |
|-----------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------|
| `X-Forwarded-For` counts only from private addresses      | A client that reaches the port from outside would otherwise pick its own IP: no login lock, and the admin's IP locked at will |
| A request lasts at most 2 minutes                         | A client that sends its body slowly can't hold a request forever; above the slowest route, a connection test (90 s)        |
| The login limiter forgets old IPs at most once a minute   | With many recent IPs (a whole IPv6 range) nothing is forgotten, and a scan on every failure made each failed login costly |

## 14. PostgreSQL over TLS by default

A source has `ssl_mode` `require` (the default) or `disable`. `require` encrypts the connection
without checking the certificate, like libpq's `sslmode=require`.

- Without TLS, a server (or anyone on the way, impersonating it) can ask for the password in clear
  and get it, and the dump travels readable. `require` never sends the password in clear.
- Not checking the certificate keeps it working with the self-signed ones most databases have;
  `verify-full` with a CA is next (ROADMAP).
- A database without TLS must be marked `disable` by hand: the risk is a choice, not a default.

## 15. Remote servers are not trusted

A PostgreSQL or S3 server is chosen by the admin, but it is still another machine, and with
`disable` or an `http://` endpoint anyone on the way can answer for it. What it sends is bounded:

| Decision                                                              | Why                                                                                                                              |
|-----------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------|
| The connection test talks to PostgreSQL in its own isolate, killed after 35 s | The server picks how many times the client hashes the password (SCRAM); that loop would freeze every request and run of the service |
| Errors, versions and messages cut to 2000 characters                  | They are kept in every check and failed run, and the run log is never pruned                                                     |
| S3 answers read up to 1 MiB, never compressed                         | S3 answers with a few hundred bytes of XML; a small gzip could grow to gigabytes in memory                                       |
| An UploadId over 2000 characters or an ETag over 1024 refused        | S3 sends tens of characters; a server could send 1 MiB each, kept in the run and, per part, in memory                            |
| The connection test bounded by time, not by bytes                     | package:postgres has no public hook on the bytes it reads: a server can make one test hold a big message for up to 35 s. Known limit, until the package has one |
| Only the end of `pg_dump`'s stderr is kept, decoded leniently         | A server can make it write without end, and in the encoding of the database (a non-UTF-8 byte used to end the service)          |

## 16. The service runs as `dumpling`, `/data` is given to it at start

The image starts as root only to `chown -R dumpling:dumpling /data` and then runs the service as
`dumpling` (uid 10001) with `setpriv`. Started as another user (`docker run --user`), it runs as
is and the volume must already be writable by that user.

| Decision                                         | Why                                                                                                                                  |
|--------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------|
| The service never runs as root                   | It talks to remote servers chosen by the admin and runs `pg_dump`: a flaw in either doesn't get root of the container                 |
| `/data` is given to `dumpling` when it starts    | A Railway Volume is mounted owned by root, and `dumpling` couldn't create the database (`SqliteException(14)`, rc.4)                 |
| It runs with `HOME=/app`, the home of `dumpling` | `setpriv` keeps the `HOME` of root; `pg_dump` looks there for client certificates and, unable to enter `/root`, fails over TLS (rc.5) |
| Not `RAILWAY_RUN_UID=0` on the service           | It would run the whole service as root, and only on Railway; the fix in the image works on any platform that mounts the volume as root |
| No `VOLUME` in the Dockerfile                    | Railway rejects it; the volume is mounted where it runs (`-v`, compose or a Railway Volume on `/data`)                               |

## 17. The order set by hand

Sources, destinations, the folders of a destination and configs keep a `position`: the order the
user dragged them to. The lists answer in it, a new one goes last.

| Decision                                                   | Why                                                                                                                                         |
|------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------|
| The position is the index in the list that is saved        | The canvas save, the import and the folders of a destination already send whole lists: their order is the order, no field in the JSON       |
| `PUT …/order` takes every id of the workspace, each once   | A partial order leaves the rest without a defined place; a 422 is clearer than guessing where they go                                      |
| Dragging only with no search or filter on                  | Dropping a row among some of them has several readings for the ones hidden (before it, in its place, first): each moves rows you can't see |
| It reuses the permission `*.update`                        | Reordering edits the list; a key of its own would add nothing until there are users with fewer permissions                                 |
| The canvas sends the nodes in the order it loaded them     | It splits them into placed and off the canvas; concatenating both would reorder them on every save                                         |

## 18. API keys

A pipeline that backs up its database before a migration, or any other system, uses the API with a
key of the workspace instead of the admin's password. The run log says which key started a run and
with which label.

| Decision                                                         | Why                                                                                                                                                         |
|------------------------------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------|
| A key is a Bearer token with its id inside (`dmp_<id>_<secret>`) | One header for `curl`; the id finds the row and shows in the console and the logs without the secret. Signing each request (as S3) would ask every client to implement it, for nothing over HTTPS |
| Basic auth too, with the id as the user                          | Some tools only know a user and a password                                                                                                                  |
| Only the sha256 of the secret                                    | The secret is random and long: a slow hash adds nothing, and the key is shown once                                                                         |
| A key is a set of the permissions of the routes, plus a workspace | Every route already has its permission: a key is no special case, so the same mechanism serves a deploy, a dashboard or an integration                     |
| Templates over loose permissions                                 | *Run backups* covers the common case in one click; the permissions stay editable one by one                                                                |
| Never the session, other workspaces, export, import nor the keys | A key can't escape its workspace nor make another key                                                                                                     |
| Optionally only some configs (run, see, edit, delete them)       | A deploy key reaches only the backup of its database                                                                                                       |
| A limited key can't create configs, use the canvas, change or test sources and destinations, nor reorder the configs | The canvas reads and saves every config at once, a config the key created would be out of its reach, and a source or destination is shared with the configs it doesn't reach (a new one or a test also makes the service connect where the key says): allowing them would make the limit a lie |
| Keys don't expire; renewing is creating another                  | An expiry nobody watches breaks a pipeline at night; deleting cuts a key at once                                                                           |
| A key can run a Dumpling source, though it never gets the export | The run sends the file where the admin chose, inside the workspace; the export route would hand it to the caller. A key with `config.update` or `canvas.save` could point it to a bucket of its own, as it already can with a whole database, and it only adds credentials useless without `SECRETS_ENCRYPTION_KEY` |
| Keys are not exported                                            | A key is a credential for one Dumpling; moved with the data it would grant access on another one                                                           |
| A wrong key counts as a failed login                             | Guessing keys can't be faster than guessing the password                                                                                                   |
| A run asked for while its config runs waits, queued              | A pipeline wants a backup from right before its migration: a 409 would make it retry, and a run already going may have started before the last writes      |
| The run follows as Server-Sent Events                            | One connection instead of polling; `curl -N` reads it, and a comment every 15 s keeps proxies from closing it |
| Two streams: one run (from the database) and a whole workspace (from memory) | A pipeline follows the run it started, and its stream survives as it is. The console wants every run of the workspace with its log and bytes as they happen, which are only in the engine until the run ends: one connection per tab, not one per run |
| The percentage is an estimate against the last successful backup | A dump doesn't know its size until it ends. The size of the last one is close enough to draw a bar, so it shows with `~`, and is left out without a previous backup and once the run wrote more than it: a bar full for minutes would say it is ending |
| The console counts on the clock of the service                   | Every event carries the time of the service: countdowns and *started 5 min ago* are right in a browser with the wrong time |
| The console reads the stream with `fetch`, not `EventSource`     | `EventSource` can't send `Authorization`, and the token in the URL would end in logs |
| The admin's token gets every permission of the running version    | A token signed before an upgrade added a permission would get 403 on the new routes until signing in again                                                |

## 19. The database is migrated

Since 0.1.8 a version that changes the schema migrates the SQLite file when the service starts.
Before, the file was created again and the data crossed with an export and an import.

| Decision                                                              | Why                                                                                                                                         |
|-----------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------|
| Migrations with Drift's `make-migrations` (`stepByStep`, a snapshot per version), as in feather-io | Each step sees the schema of its own version, so old steps keep compiling, and the generated tests migrate every old version and compare the result with a new database |
| Schema 1 is the one of 0.1.6 to 0.2.0                                 | The versions before changed the tables without a version number: their file can't be told apart, so they still export and import            |
| A published step is never edited                                      | A database that already ran it wouldn't run it again: a mistake is fixed by a new step                                                      |
| No way back                                                           | An older version can't open a migrated file: the README says to copy `/data` before upgrading                                               |

## 20. Dumpling as a source

A workspace backs itself up with a source of type `dumpling`, to recover it when the server is lost.

| Decision                                                   | Why                                                                                                                                      |
|------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------|
| A source like the others, with its own driver              | The schedule, the compression, the destination and the run log are already there: nothing new to configure, watch or document             |
| Its dump is the export, and restoring is the import        | One file format and one way back, already tested; the file includes the source itself, so an imported workspace keeps backing itself up  |
| Only its own workspace                                     | A source lives in a workspace, and so does whoever may run it (an API key): the file never carries another one                           |
| The engine tells the driver its workspace (`dump(…, workspace)`) | Kept in `settings`, an import into `Production (2)` would go on exporting the old workspace                                        |
| No settings and no limit per workspace                     | There is nothing to connect to; two of them to two buckets is a valid setup                                                              |
| Its test always connects, with the version of Dumpling     | The form, the detail and each run keep the same steps as a database; the version is `dumplingVersion`, kept equal to `pubspec.yaml` by a test |
| Readable in the bucket until dumps are encrypted           | Hosts, users, bucket names and run logs; the credentials stay encrypted. Accepted, and said in the form, `SECURITY.md` and `restore.md`  |
| The version of the file is not raised lightly              | A new field is optional or has a default and `version` stays; it goes up only for what an older import can't read, and then the import still reads the older ones (§21) |

## 21. Imports between versions

The files a Dumpling source leaves in a bucket are restored by a newer Dumpling: the import reads
an export of any earlier version of the file.

| Decision                                                        | Why                                                                                                                                        |
|-----------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------|
| A pure function per version, JSON in and JSON out (`TransferFile.upgrades`) | It converts the file of version N into the one N+1 writes, before `ImportRequest.fromJson`: the models only know the current format |
| They chain                                                      | A file of version 1 goes straight into a Dumpling of version 4, through each step: no step knows more than the next version               |
| Apart from the migrations of the SQLite file                    | One is a file of the user in a bucket, the other the database of a running server: they change at different times and for different reasons |
| A real export of each version in `test/features/transfer/exports/` | The tests exported and imported with the same code, so a field renamed passed them. The file is written by the released code of that version and never regenerated: a break fails in CI |
| A version without its file, or its step, fails the tests        | Raising `version` can't be forgotten half way                                                                                              |
| A file of a newer version is refused, saying to update          | An older Dumpling can't know what a newer one wrote; guessing would import a workspace with pieces missing                                 |

## 22. Alerts

An alert tells someone outside the console that a backup failed. Built like sources and
destinations (a type with its driver and its settings as JSON), but apart from them.

| Decision                                                              | Why                                                                                                                                  |
|-----------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------|
| A driver per type (`AlertDriver`), with one method that sends         | A new way to tell (Telegram, ntfy) is one more enum value with its driver, as a new database is                                      |
| Their own table and section, not nodes of the canvas                  | They are not part of what is backed up nor where: `CanvasService.save` stays as it is                                                |
| The message and the subject live in the settings JSON, not in columns | A later type without a message would leave a column unused                                                                           |
| The URL of a webhook is the secret; only its host is stored in clear  | The URLs of Slack or Discord carry their token. The host is enough to recognize it in the list and in an error                       |
| `AlertService` listens to `BackupEngine.events`                       | The engine doesn't know alerts exist, and a send that fails can't change a run                                                       |
| Only failed runs, of the whole workspace                              | The least that is useful. Which events and which configs each alert covers can come later without changing the table                 |
| The last send is kept in memory                                       | A column or a table that the events feed would replace is not worth a migration; a restart forgets it                                |
| The test sends a fixed text in the language of the request            | The test proves the connection; a run has no request to take a language from, so the real message is in English (§11)                |
| "No saving without a test" is a rule of the form, not of the API      | As sources and destinations: the API saves what is valid, and a script may create an alert for a server that is not up yet           |
| Only the admin, no `alert.*` for API keys                             | An alert makes the service connect and send data wherever it says                                                                    |
| 10 s per answer, no redirects, the answer of a webhook never read, 3 tries | §15: the server is another machine. A failed webhook can only say `host answered HTTP 404`                                      |
| `mailer` for SMTP, the one dependency added                           | SMTP with STARTTLS and its sign-in is not in Dart nor in Winter, and writing it by hand is where mistakes with credentials are made  |
| Exported with the workspace, in an optional field                     | A Dumpling source backs them up too; files without them stay importable, so `TransferFile.version` doesn't change                    |

## 23. Retention and downloads

| Decision                                            | Why                                                                                                                                                                             |
|-----------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Retention deletes from the run log, never by listing | Dumpling only deletes what one of its runs wrote: a bucket shared with other files, or a wrong prefix, can't lose anything else. And the access key needs no `s3:ListBucket`     |
| Backups of before 0.4.0 are left alone              | Their runs only have a text to read (`location`), not the destination and the object key. Guessing them from that text could delete the wrong object                             |
| By config, off by default, no default of the workspace | Deleting is the one thing that can't be undone: nobody gets it without asking for it, config by config                                                                        |
| Kept by the last N **or** the last N days           | With both, a backup goes only when both leave it out: a config that stops running for a month doesn't lose everything by age. The newest backup never goes                       |
| It runs after a backup that succeeds                | No task of its own to schedule, and a config that fails doesn't keep deleting its good backups. Its lines are in the log of that run                                             |
| A delete that fails doesn't fail the run            | The backup is there, which is what the run is for. The log says why, and the next run tries again                                                                                |
| A backup whose destination moved is not touched     | The run keeps the bucket it wrote to: when the destination now points elsewhere, an object with the same key there is not ours                                                    |
| A download goes through the service                 | A presigned URL would give the browser a link to the storage, which is often private to the network of the service; this way only Dumpling talks to it                          |
| A link good once, for a minute                      | A browser downloads with a plain link, which can't carry the token. The ticket stands in for it, in memory: a restart drops it                                                   |
| `delete` is tested with an object that doesn't exist | S3 checks the permission before it looks for the object, so the test tells and leaves nothing. `read` can't be told that way (a missing object and a missing permission look the same without `s3:ListBucket`): it reads the first byte of a real backup, so it is unknown until the first one |

## 24. Activity

| Decision                                       | Why                                                                                                                                                       |
|------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------|
| Events are recorded by the services, not the routes | A change from the canvas, an import or a route is the same event, and one that changed nothing (a canvas saved as it was, a node only moved) records nothing |
| Before and after values, secrets only as changed | What changed is the point of the feed; a secret's value in it would be a second copy of the credentials, unencrypted                                      |
| Kept 90 days, and the run log too; `KEEP_ACTIVITY_FOR` changes it | Both grow with every run and every test. A run whose backup is still in the destination is kept: retention and downloads need it. One variable for both: they are one screen |
| A run records its source's check only when it differs | A config every hour would bury the rest; a change (it failed, it works again) is what tells something                                                  |
| The test of a form not saved is not recorded   | It is about something that doesn't exist yet, and it is repeated while typing                                                                            |
| Not exported; an import is one event           | They tell what happened on this service, not part of the workspace's configuration                                                                       |
| The last send of an alert comes from its events | One place keeps it, and it survives a restart                                                                                                            |
| An API key sees neither alerts nor keys        | Their events name addresses and other keys: what a key can't read through their routes                                                                   |
| One screen with the run log, the view in the URL | Runs and events answer the same question, what the workspace did; one rail item for both. The run log is the default, the one opened most; old `runs` links redirect |
| No count of failing backups in the rail        | It was the only badge of the rail and it repeated the workspace cards and Backups, where the failing backups are                                         |
