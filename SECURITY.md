# Security

## Reporting a vulnerability

Please **don't open a public issue**. Report it privately through GitHub: the repository's
**Security** tab → **Report a vulnerability**. Include what is affected (service or console, and
the version or commit), how to reproduce it and what an attacker gains.

You'll get an answer within a week. Once it is fixed, the advisory is published with credit to you,
unless you'd rather not.

## Supported versions

Only the latest release gets security fixes (today `0.5.0`).

## Security model

Dumpling holds the keys to your databases and your bucket, so the service guards them first. The
reasons behind each decision are in [`DECISIONS.md`](DECISIONS.md).

**Authentication**

- One user, the admin (`DUMPLING_ADMIN_USER` / `DUMPLING_ADMIN_PASSWORD`), signs in to the console
  and gets a JWT (HS256, `JWT_SECRET`) that expires in 12 hours; tokens without an expiry are
  rejected. Every route of the API but the login and `GET /api/health` (it only says `up` or
  `down`) needs it, in the `Authorization` header: never a cookie, so there is no CSRF.
- The username and password are compared in constant time. Each failed login waits 1 second, and
  10 in a row lock the client IP for 15 minutes, even with the right password afterward
  (`LOGIN_MAX_FAILURES`, `LOGIN_LOCK_SECONDS`, `LOGIN_FAILURE_DELAY_MS`). A locked login answers 429
  with `Retry-After`, and the console says how many minutes are left.
- A general rate limit per IP (600 requests per minute by default, `RATE_LIMIT_REQUESTS` and
  `RATE_LIMIT_WINDOW_SECONDS`) stops floods before a body is read or a token checked.
- **API keys** are the second credential: the admin creates them per workspace, for a pipeline or
  a script. A key is `dmp_` and an id and a secret of 32 random characters (about 190 bits); only
  the sha256 of the secret is stored, compared in constant time, and the key is shown once. It is
  sent as a Bearer token or with Basic auth, never in a URL. It reaches only its workspace and the
  permissions it was given, never the session, other workspaces, export, import nor the keys (a
  key can't make another), and optionally only some configs and their runs; a limited key can't
  create configs, use the canvas, reorder the configs, nor create, change, delete or test sources
  and destinations, which reach other configs (refused when it is saved, and dropped when it is
  used if stored anyway). A wrong key counts as
  a failed login of its IP (the same wait and lock). Keys don't expire: deleting one cuts it at its
  next request. They are not exported. The logs name the key of a run, never its secret.
- The stream of the runs of a workspace (`GET /api/workspaces/{slug}/runs/events`) asks for the
  same permission as reading a run (`run.get`) and gives a key limited to some configs only their
  runs. It carries the log of each run, which never has a password. The token goes in the
  `Authorization` header, never in the URL. Each open stream holds a connection: there is no
  limit of streams per client yet (see the roadmap).
- The admin's token gets every permission of the running version, whatever list it was signed
  with: a session open across an upgrade doesn't lose the routes it adds.

**Credentials of sources and destinations**

- Database passwords and S3 secret keys are stored encrypted with AES-256-GCM (key derived from
  `SECRETS_ENCRYPTION_KEY`), each with its own random nonce and bound to its row: a value copied
  to another source doesn't decrypt. They are never returned by the API nor shown again in the
  console; an edit without a new password keeps the saved one only while it connects to the same
  place (host, port, database, user and TLS; endpoint, region, bucket and access key), so a stored
  password or secret key is never sent to a server an edit or a test points to. An export
  (`GET /api/export`) carries them only as stored, encrypted: the file is useless without
  `SECRETS_ENCRYPTION_KEY`, but keep it like a backup of the database.
- The connection to PostgreSQL uses TLS by default (`ssl_mode` `require`, which doesn't check the
  certificate) and never sends the password in clear. A source set to `disable` sends the password
  (if the server asks for it in clear) and the data unencrypted: only for a database on a network
  you trust.
- `pg_dump` gets the connection in its environment (`PGHOST`, `PGPASSWORD`…), never in its
  arguments, which any user of the machine can list. That environment doesn't carry the secrets
  of the service nor any other `PG*` variable of the machine.
- A destination writes (`PutObject`, multipart included, and `AbortMultipartUpload`), deletes
  (`DeleteObject`) the backups the retention of a config drops and reads (`GetObject`) the one that
  is downloaded. It never lists a bucket: it only touches objects one of its runs wrote, found by
  the run, and none when the destination now points to another bucket. Retention is off until a
  config asks for it; whoever can edit a config (`config.update`, `canvas.save`) can turn it on
  and so delete its older backups.
- A backup is downloaded through the service, never with a link to the storage: `run.download`
  (an API key needs it apart from `run.get`, and one limited to some configs gets only theirs)
  gives a link that works once and for a minute. That link is the only credential that travels in
  a URL, because a browser can't send a header with a download; it holds no key of the bucket.
  Each link asked for and each download is logged with its run. There is no limit of downloads at
  once yet: each holds a connection to the storage while it lasts.
- An alert sends what failed in a workspace (names of configs, sources and destinations, the error
  of the run) wherever it says, so only the admin manages them: no API key can have `alert.*`.
  The URL of a webhook and the password of an SMTP server are credentials like the others:
  encrypted, bound to their row, never returned, logged nor shown in an error (only the host is).
  An email alert with `security` `none` sends that password in clear if the server offers no
  STARTTLS: only for a server on a network you trust. A webhook doesn't follow redirects and
  its answer is never read.

**The container**

- The service runs as `dumpling` (uid 10001), never as root. The container starts as root only to
  give `/data` to that user (a Railway Volume is mounted owned by root) and drops to it with
  `setpriv` before the service starts.

**Input and output**

- Every request body is validated before it is used (sizes, ports, hosts, cron expressions,
  folder paths without `.` or `..`, object keys); a violation answers `422` with the field.
- Errors never include internal details; unexpected ones are logged with a request id and
  answered generically. A failed run keeps the error of `pg_dump` or of the storage, which name
  hosts and databases but not passwords.
- The activity of a workspace (`event.list`) keeps who changed what, with the values before and
  after, for 90 days, as the run log ([`KEEP_ACTIVITY_FOR`](README.md#how-long-the-activity-is-kept)). A secret only appears as *changed*, never its value, and an
  alert's webhook only by its host. An API key with `event.list` sees neither the alerts nor the
  keys. Events are not exported.
- Logs hold method, path, status and time of each request, ids and client IPs. Never bodies,
  passwords, tokens nor secrets; a failed login logs the IP, not what was typed.
- Every response carries `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY` and
  `Referrer-Policy: no-referrer`. CORS accepts any origin without credentials (the console in
  development runs on another origin), which is safe because authentication is a header. The only
  header it lets a browser read is `Retry-After`.

## Deploying it safely

- **TLS**: the service speaks HTTP. Put it behind a proxy that terminates TLS, and set
  `TRUSTED_PROXIES` to the number of your own proxies so the login lock and the rate limit see the
  client IP, not the proxy's. `X-Forwarded-For` only counts when the connection comes from a
  private address (loopback, `10/8`, `172.16/12`, `192.168/16`, `fc00::/7`), where a proxy of your
  own sits, so a client that reaches the port from outside can't pick its IP; still, publish the
  port only to the proxy (`127.0.0.1:8080:8080`). A request lasts at most 2 minutes, so a client
  that sends its body slowly can't hold it. A `Content-Security-Policy` for the console, if you want one, goes in
  that proxy (Flutter Web needs `'wasm-unsafe-eval'` and its inline bootstrap script).
- **Secrets**: use long random values for `DUMPLING_ADMIN_PASSWORD`, `JWT_SECRET` and
  `SECRETS_ENCRYPTION_KEY` (e.g. `openssl rand -hex 32`) and keep them out of the repository. The
  service warns at start-up when the password has fewer than 12 characters or the other two fewer
  than 32. Rotating `JWT_SECRET` signs everyone out. Changing `DUMPLING_ADMIN_PASSWORD` does not:
  the tokens already given work until they expire, so after a leak change both. Changing
  `SECRETS_ENCRYPTION_KEY` makes every stored credential unreadable, and each source and
  destination needs its password again.
- **Least privilege for the database**: connect with a role that can only read, e.g. one granted
  `pg_read_all_data` (PostgreSQL 14+). `pg_dump` needs nothing else.
- **Least privilege for the bucket**: an access key limited to `s3:PutObject` and
  `s3:AbortMultipartUpload` on the bucket (or its prefix) is enough to back up. Add
  `s3:DeleteObject` only to use retention and `s3:GetObject` only to download backups from the
  console: the test of a destination says which of them the key has. Turn on versioning or object
  lock in the bucket if a leaked key must not be able to overwrite or delete older backups; in a
  versioned bucket a delete of the retention keeps the old version, which still takes space until
  a lifecycle rule of the bucket drops it. A run cut by a stop has its
  upload aborted on the next start; if that fails (the key changed, the bucket is unreachable), an
  `AbortIncompleteMultipartUpload` lifecycle rule in the bucket drops the parts it left.
- **The data volume** (`/data`) holds the SQLite database with the encrypted credentials; protect
  its backups like the secrets themselves, and keep `SECRETS_ENCRYPTION_KEY` apart from them.
- **The backups** contain your data: restrict who can read the bucket, and enable encryption at
  rest in the storage.
- **A Dumpling source** writes the export of its workspace to the bucket: whoever can read it reads
  the hosts, users, bucket names and run logs. The passwords and secret keys in it stay encrypted,
  useless without `SECRETS_ENCRYPTION_KEY`: keep that key, and the credentials of the bucket,
  outside Dumpling, since both are needed to restore the workspace.
