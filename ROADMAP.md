# Roadmap

What is still to do, numbered to talk about each item by its number and to do them in any order.
An item done is ticked (`[x]`) in the same change, and leaves this file once its version is
released: what each version brought is in the [changelog](CHANGELOG.md).

## Next

Nothing defined yet: the next one comes from *Later*.

## Later

By priority, highest first. 🔴 changes the database schema: it comes with its migration.

1. [x] 🔴 **Run alerts:** a webhook or an email when a backup fails.
   - [ ] More to tell: when it works again, when a config has had no successful backup for longer
     than it should, a run cut by a stop of the service. And which configs each alert covers.
2. [x] 🔴 **Retention**, by config and off by default, in a new *Advanced* step of its form: keep
   the last N backups, keep them N days, or both.
   - Dumpling deletes only what it wrote, from its run log (DeleteObject, no ListObjects), after
     a backup that succeeds. The backups made before this version are left alone.
   - The test of a destination says what it may do: write (the backups), delete (retention) and
     read (downloads). The form warns when the destination can't delete.
   - The config shows it has a retention, on the canvas and in Backups; a run says when its
     backup was deleted.
   - With it, the download of a backup (4): through the service, with its own permission for API
     keys.
3. [ ] 🔴 **Events feed** (changes, connection checks).
4. [x] 🔴 **Download a backup** from the console: done with the retention (2).
5. [ ] 🔴 **Restore a backup** into a database, losing nothing: back up the target database first,
   rename it, create a new database and restore into that one.
6. [ ] **More sources** (MySQL, MariaDB, MongoDB) **and destinations** (Google Drive, SFTP, local
   download).
7. [ ] 🔴 **Encrypt the dump** before uploading it to the bucket. `To talk through how before
   implementing it.`
8. [ ] **Hardening left by the security audits:** a new admin password ends the sessions already
    open; refuse to start with short secrets (today only a warning); pin the JWT algorithm (HS256)
    and an audience; a retention for the run log; no redirects followed by the S3 client; a
    `Content-Security-Policy` for the console. From the audit of 0.1.8:
    - [x] Keys limited to some configs can still get `source.update`, `destination.update` or a
      test, and point a source or destination that other configs share elsewhere;
      `ConfigService.reorder` ignores the limit.
    - A key limited to some configs with `config.update` can still point its config at another
      source or destination of the workspace.
    - The API key filter doesn't check the login lock again after the lookup; a key id goes
      unquoted into log lines.
    - Limits: the login body (10 MB today), the map of the request limiter, the Run now queue of a
      config, the open SSE streams, the connection tests at once, an overall `pg_dump` deadline,
      the error line of the log.
    - The connection test bounds a server by time, not by bytes (DECISIONS §15): a byte cap once
      package:postgres has a public hook.
    - The AES key is one sha256 of `SECRETS_ENCRYPTION_KEY` (a KDF with a salt), and an export's
      ciphertexts are not bound to the service that made them.
    - CI and image: actions pinned by commit, base images by digest, a `permissions:` block in
      `ci.yml`; the compose file publishes 8080 on every interface (only on `127.0.0.1` by
      default, behind a proxy).
9. [ ] **`verify-full` with a CA** for PostgreSQL sources (`require` and `disable` exist).
10. [ ] **Destination detail** with what is in the bucket (ListObjects): used space, objects, and
    the files, size and last write of each folder; and the history of its connection checks, not
    only the last (🔴 only this history).
11. [ ] **Source detail** with the size of the database, the copies stored and the success rate of
    its runs; and the history of its connection checks, not only the last (🔴 only this history).
12. [ ] **Copying connections between workspaces.**
13. [ ] **zstd compression.**
14. [ ] **Benchmarks**, with a script that repeats them and its results in the repo (like
    feather-io's): the memory of the service at rest, during a backup and after it, and how long a
    backup takes, by size of the database. Measured by hand on 0.1.0-rc.8 (the image, PostgreSQL 18
    and feather-io, a 200 MB database): ~15 MiB at rest, ~100 MiB at the peak of a backup (the
    16 MiB parts it uploads, plus ~11 MiB of `pg_dump`) and ~66 MiB minutes after it, memory Dart
    doesn't give back.

## After 1.0

15. [ ] **Source metadata:** the detail of a source shows what is in its database without reading
    any row: schemas, tables with their column count, estimated rows and size, and the types
    (enums, composites, domains). One more `SourceDriver` method each driver implements from its
    catalog (`pg_catalog` in PostgreSQL, `information_schema` in MySQL/MariaDB, `stats()` and a
    sample of documents in MongoDB, whose fields are only inferred). Row counts are estimates
    (`reltuples`, `TABLE_ROWS`, `estimatedDocumentCount`), never `count(*)`; what the user can't
    read shows as not available; the last result is kept with its time instead of querying on
    every visit.

## Random ideas

Loose ideas, not planned or weighed yet.

16. [ ] **Backup preview:** a "Preview" on a backup shows what it holds without restoring it. The
    service downloads the file from the bucket, `pg_restore --list` gives the tree of schemas and
    tables, and picking a table shows its first rows, parsed from its `COPY` block
    (`pg_restore -a -t <table> -n <schema> -f -`). A plain SQL backup is already text. To check
    first: that the image carries `pg_restore` next to `pg_dump`, and the cost of downloading a
    big backup whole just to preview it.
17. [ ] **Fixes left by the code audit of 0.1.8:**
    - [x] **A canvas save with repeated node ids** (`new_1` twice): already a `422` naming it
      (`validations.repeatedNode`), with its test.
    - [x] **An import with runs `queued` or `running`** (a file edited by hand) shows a phantom run
      until a restart; refuse those statuses.
    - **A slow upload line:** each 16 MiB part has 5 minutes, so under ~0.45 Mbit/s a backup over
      16 MiB never ends. Say it in DECISIONS §6, or grow the timeout with the part.
    - **The login lock on the wall clock:** `LoginRateLimiter` measures its 15 minutes with
      `utcNow()`, so a jump of the server's clock (NTP) shortens or stretches a lock. A monotonic
      clock (`Stopwatch`), as the Winter standard asks for waits and deadlines; its tests inject the
      elapsed time instead of `now`.
