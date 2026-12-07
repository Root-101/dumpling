# The console

A tour of the Dumpling web console: each screen, its URL and what it does. The images come from the
design of the console ([`design/`](design/README.md)); the console itself speaks English and
Spanish (the flag in the rail): the language of the browser at first when it is Spanish, English
otherwise, and the one chosen with the flag after that.

The service serves the console on its own port (`http://localhost:8080` by default), on the same
origin as the API. The console uses hash URLs, so the screen and its state go after `#`:
`http://localhost:8080/#/workspaces/production/activity?status=failed`. Every screen has its own URL, so
it can be bookmarked, shared, reloaded and reached with back and forward; a detail's URL opens its
dialog over its screen, and leaving the URL closes it.

Each screen ends with **Behind it**: the calls it makes to the service, explained with examples in
[`api.md`](api.md). The console talks to the service only through them, under `/api`, with the
token of the sign-in and its language in `Accept-Language` (the service answers its errors in it).

Times are shown in UTC, the one the service runs on, with the local time smaller under them.

## Sign in

![Sign in](design/screens/01-login.png)

**URL:** `/#/login` (with `?from=` the page asked for before signing in, opened again afterwards)

The brand on the left (the icon, *Backups made easy* and its tags) and the form on the right: the
user and password of the admin, set on the service with `DUMPLING_ADMIN_USER` and
`DUMPLING_ADMIN_PASSWORD` (the hint under the form names them). While it signs in, only the form's
side is blurred under a spinner. A wrong password shows the service's error inside the form; after
several wrong attempts in a row the service locks the IP for a while. The browser's password
manager may offer to save the password; the console never stores it, only the token, valid for 12
hours. In a window narrower than 900 px the brand goes above the form.

![Sign in, wrong password](design/screens/02-login-error.png)

When the token expires, the screen you were on stays (an unsaved canvas too) under a dialog that
signs in again, or goes to this page:

![Session expired](design/screens/51-session-expired.png)

**Behind it:** [`POST /api/auth/login`](api.md#log-in) with `{"username", "password"}`, which
answers the token every other call sends as `Authorization: Bearer …`. Signing out only forgets it.

## Navigation

![The rail, expanded](design/screens/52-rail-expanded.png)

The rail on the left: at the top the **current workspace**, which opens the list of workspaces;
then **Backups**, the **Pipeline editor**, the **Activity** (the run log and the events),
**Sources** and **Destinations**, the **API keys** and the **Alerts**. At its foot the **language** and **Sign out**. The notch in the
middle of its edge expands it to show the names, and folds it again.

A list longer than the screen (Backups, Sources, Destinations, the Activity, the API keys, the Alerts) scrolls
only its rows: the summary, the search and filters, the column titles and the line under the table
stay in place.

## Workspaces

![Workspaces](design/screens/03-workspaces.png)

**URL:** `/#/workspaces`

Separate canvases for environments, clients or projects. Each card shows a preview of its configs,
its slug under its name (selectable, with a button to copy it: the `{slug}` of the API), its
counts (sources, destinations, backups), its health (healthy, or how many fail) and its last run; **Switch & open canvas** enters it and the button next to it opens its settings. Inside a
workspace, its slug is in the URL (`/#/workspaces/production/…`), so a link opens it; the last one
opened is remembered.

**New workspace** asks for a name, an optional description and a color. The slug comes from the
name (`Test workspace` → `test-workspace`), is unique and doesn't change on a rename.

![New workspace](design/screens/04-new-workspace.png)

### Settings

![Workspace settings](design/screens/05-workspace-settings.png)

A dialog over the list, in tabs: **General** (the workspace ID, name, description and color, with
**Edit** under them), **Defaults** (the
schedule, compression and object key a new config starts with) and **Delete**. Deleting asks you to
type the name of the workspace (highlighted; Enter deletes once it matches) and says what goes with it: its sources, destinations, configs and
runs. The files already in the buckets stay.

![Delete a workspace](design/screens/06-workspace-delete.png)

### Export and import

**Export all**, at the top, downloads every workspace as one JSON file
(`dumpling-export-2026-11-05.json`); the export button of a card, only that one
(`dumpling-production-2026-11-05.json`). The file carries the canvas, the credentials encrypted as
they are stored and the run log of the last month.

![Import workspaces](design/screens/07-import.png)

**Import** opens a dialog: drop the file on it or **Choose a file**. It shows the file and the
workspaces it adds, with their counts; a name already taken shows *as* `Production (2)` and *Name
taken*. **Import n workspaces** adds them and reloads the list. A file that isn't an export, or
whose credentials don't decrypt with this `SECRETS_ENCRYPTION_KEY`, shows why above the file and
adds nothing.

![What the file adds](design/screens/08-import-file.png)

**Behind it:** [`GET /api/workspaces`](api.md#list-workspaces) for the cards (with their
statistics), [`POST /api/workspaces`](api.md#create-a-workspace) to create one,
[`PUT /api/workspaces/{slug}`](api.md#edit-a-workspace) to edit it and its defaults,
[`DELETE /api/workspaces/{slug}`](api.md#delete-a-workspace) to delete it, and
[`GET /api/export`](api.md#export-workspaces) and [`POST /api/import`](api.md#import-workspaces)
to export and import.

## Pipeline editor

![The canvas](design/screens/09-canvas.png)

**URL:** `/#/workspaces/{slug}/canvas`

The heart of Dumpling: **sources** on the left, **destinations** on the right and between them a
**config** for each backup. Drag from the port of a source to a destination (its root) or to one of
its folders, and a config is created between them. Each config node shows its name, its schedule,
its last run (with its result) and its next one, in UTC with the local time under them, and next
to its frequency its retention when it has one (`7 · 30 d`: the last 7 backups, 30 days; the rule
in full on hover); each source and destination shows the logo of its type.

A click on a config selects it: its flow lights up and its buttons (edit, run, delete) show over
its corner. A click on a source, or on a folder of a destination, selects the config that uses it;
when several do, they all light up and none is selected, so the next click picks one. The header
of a destination lights every config that writes to it. A click on empty space clears it.

Sources, destinations and configs made through the API come without a place: the ones a config
uses land on the canvas (sources on the left, destinations on the right, each config between its
ends), and saving keeps them there. The toolbar at the top left places on the canvas a source or a destination that isn't on it yet
(or goes to create one). A folder can be added to a bucket from the canvas too. Right click opens
the menu of the canvas; hold Space and drag to move it (or the arrow keys), Ctrl and scroll zooms,
F centers; click a connection and press Delete to remove it; Escape closes a config. The buttons at the bottom left center it and zoom, and
show the shortcuts.

Everything is edited in the console and saved whole with **Save canvas**, enabled only with
changes. Only complete flows are saved: a config without a source or a destination is left out.
Leaving the canvas (another screen, another workspace, closing or reloading the tab, signing out)
with changes not saved asks first. **Test run** checks every complete flow without backing anything
up: each source connects and `pg_dump` can dump it, each destination takes a write in its folders.

### A config

![A config in its dialog](design/screens/10-config.png)

![The object key of a config and its placeholders](design/screens/11-config-output.png)

Opened from its node (its pencil, or double click), with its id in a tag beside its name once it is saved
(selectable, with a button to copy it), in four steps:

1. **Name & schedule:** the name, the frequency (hourly, daily, weekly or a cron, in UTC) and
   whether it is enabled, with the next run it gives. An empty cron takes the workspace's; the ⓘ
   by it shows how to read one: its five fields, some examples and the syntax (`*`, `*/n`, `a-b`,
   `a,b`). A disabled config only runs with *Run now*: its frequency and cron are off, and the
   canvas, Backups and the next steps of this dialog show *Disabled* where its cron goes.
2. **Output:** the **object key**, the name of the file in the bucket, relative to the folder it
   writes to and without extension (the service adds `.dump` or `.sql`, and `.gz` with gzip). The
   info icon next to it lists its placeholders: `{yyyy}`, `{MM}`, `{dd}`, `{HH}`, `{mm}` (the start
   of the run, in UTC), `{db}` (the database) and `{run_id}` (different every run; without it, two
   backups with the same key overwrite each other). Each is also a chip under the field: its
   tooltip says what it writes, and a click adds it where the cursor is. Then the **compression**, gzip or none, with a
   warning when gzip goes on top of a custom dump, already compressed.
3. **Advanced:** what most backups can leave as it is, said at the top. The **retention**, off by
   default: every backup is kept. Its switch shows the two rules, *Keep the last* N backups and
   *Keep for* N days (it starts with 7 and 30; an empty one doesn't count): after each backup that
   succeeds, the older ones out of both are deleted from the bucket, never the newest. Nothing is
   deleted until the next successful backup, and a deleted backup can't be recovered. Under them, a
   warning when the last test of the destination says it can't delete objects (`s3:DeleteObject`)
   or didn't check it, and how many backups the next run would delete with what is typed. None of
   them blocks saving. Only backups made since 0.4.0 are deleted.
4. **Review:** everything chosen, the retention among it, and the name the next run writes.

![The retention of a config](design/screens/12-config-advanced.png)

**Run now**, on the node, runs the saved config for real, then follows it until it ends: its node
shows it and a notice says the size or the error. A name too long to read on the canvas gets a
warning under its field, which doesn't block saving.

### An empty workspace

![Getting started](design/screens/13-getting-started.png)

Until its first config, a guide in three steps: add a source, add a destination, connect them.

**Behind it:**

| Action                                      | Call                                                                                                       |
|---------------------------------------------|------------------------------------------------------------------------------------------------------------|
| Load the canvas                             | [`GET /api/workspaces/{slug}/canvas`](api.md#get-the-canvas)                                               |
| Save it, whole                              | [`PUT /api/workspaces/{slug}/canvas`](api.md#save-the-canvas) (new nodes with `new_…` ids, mapped in the answer) |
| Run now, and follow the run                 | [`POST /api/workspaces/{slug}/configs/{id}/run`](api.md#run-now), then [`GET /api/workspaces/{slug}/runs/{id}`](api.md#a-run-and-its-log) every 2 seconds |
| [Test run](api.md#test-run)                 | [`POST /api/workspaces/{slug}/sources/{id}/test`](api.md#test-a-saved-source) for each source, and [`POST /api/workspaces/{slug}/destinations/test`](api.md#test-a-destination-before-saving) for each destination with the folders of the canvas |

## Backups

![Backups](design/screens/14-backups.png)

**URL:** `/#/workspaces/{slug}/backups`; a run of a backup: `/#/workspaces/{slug}/backups/runs/{id}`

Where a workspace opens. At the top, its health: how many backups are healthy, how many fail or are
paused, and when the next one runs, counting down second by second (only the seconds in its last
minute). Once it is due it says *Updating in 3…, 2…, 1…* and the list reloads with its run and the
next one: meanwhile the due rows show *Loading* as their status and *Updating…* as their next run,
the rest reload without a sign. The countdown runs on the clock of the service, which the console
takes from the stream below: a browser with the wrong time counts the same.

The screen follows the runs of the workspace on its own, whoever starts them (the schedule, Run
now, a pipeline through the API): the row shows the ring and *Started 15 min ago · ~58 %* while
it runs, then its result and its next run, with a notice when it ends. The percentage is the
bytes written against the size of the last backup of that config that succeeded, so it is an
estimate (`~`): a config without one shows no percentage, nor a run that already wrote more than it. The run log, its
dialog and the canvas follow the same stream; if it drops, the console opens it again and
meanwhile asks for the runs in progress.

Below, every config: its status as a square with its icon (✓ the last run succeeded, ✕ it failed,
the ring while it runs, an hourglass while it waits its turn, a dot when it never ran or is paused;
the word is its tooltip), its source with its type, the config with its id under it (selectable,
with a button to copy it), its destination, schedule, last run (when, result, size, or the error under the
date) and next run, with **Run now** on each row. A config with a retention shows it next to its
cron, as on the canvas.

|                                                     |                                                 |
|-----------------------------------------------------|-------------------------------------------------|
| ![Filters](design/screens/15-backups-filters.png)   | ![Sort](design/screens/16-backups-sort.png)     |
| **Filters** by status, source and destination, and a search | **Sort** by hand (the default), by the last backup (newest or oldest first), the next one or the source name |

**Manual**, the first option of the sort and the one the list opens in, is the order set by hand: each row gets a handle (⠿) to
drag it, and the order is saved as it drops. With a search or a filter on, the handles are dimmed
(*Clear the search and filters to reorder*): a part of the list has no clear place in the whole.

A row opens its recent runs, with where each file went (selectable, to copy it); each one opens
its details, the same as in the run log. *Copy config id* in the row's menu copies the id (`cfg_…`)
a pipeline sends to the API, and *Edit config* opens the same dialog as the canvas, in its four
steps. A backup the retention deleted has a *Deleted* tag (when, on hover).

![Recent runs](design/screens/17-backups-run.png)

**Behind it:** [`GET /api/workspaces/{slug}/configs`](api.md#list-configs) for the rows (each with
its `last_run` and `next_run`), [`GET /api/workspaces/{slug}/runs?config={id}`](api.md#run-log)
for the recent runs of one, [`GET /api/workspaces/{slug}/runs/{id}`](api.md#a-run-and-its-log) for a run, and
[`POST /api/workspaces/{slug}/configs/{id}/run`](api.md#run-now) for Run now,
[`GET /api/workspaces/{slug}/configs/{id}/retention`](api.md#retention) for what a retention
would delete,
[`GET /api/workspaces/{slug}/runs/events`](api.md#follow-every-run-of-a-workspace) for the runs as
they happen (one connection per tab, open while a workspace is) and
[`PUT /api/workspaces/{slug}/configs/order`](api.md#reorder-sources) when a row is dragged.

## Sources

![Sources](design/screens/18-sources.png)

**URL:** `/#/workspaces/{slug}/sources`; a source: `/#/workspaces/{slug}/sources/{id}`

What this workspace backs up (databases, and the workspace itself), as a list or as cards, with a
search and a filter by type: each one's name, type and server version, host, how many backups use
it and the result of its last connection check. A Dumpling source shows *This Dumpling* as its host
and the version of Dumpling as its server's. In the list, the handle (⠿) at the start of a row drags it to another place, kept
by the service (and by the canvas, Backups' *Manual* sort and an export); with a search or a filter
on, it is dimmed. The cards keep the same order but don't drag.

![Sources, grid view](design/screens/19-sources-grid.png)

### New source

![New source](design/screens/20-new-source.png)

A dialog in three steps, as tall as the screen; each step starts with what the steps before chose.

1. **Name & type:** a name, as the canvas, Backups and the run log show it, and the type:
   PostgreSQL or Dumpling. MySQL, MariaDB, MongoDB and Redis are shown as *Soon*.
2. **Connection:** the connection by fields (host, port, database, user, password) or by
   a connection URL, which the console reads to show its parts (`sslmode` in it is understood), TLS
   (on by default; off only for a database on a network you trust, with a warning) and the
   connection test, next to the fields it checks. The service runs it, never the browser, so the
   database can be in its internal network, and it also says whether the `pg_dump` of the image can
   dump that server's version. *Next* waits for a test that connects. The password is stored
   encrypted and never shown again; editing, an empty password keeps the saved one. Use a read-only
   role.
3. **Options & save:** the summary and the dump format (custom, `pg_dump -Fc`, or plain SQL).

![New source: Dumpling](design/screens/21-new-source-dumpling.png)

**Dumpling** as the type is the workspace itself: its backup is the same file as
[Export](#export-and-import), written to a destination on a schedule like any other backup, so the
workspace can be imported again if the server is lost ([`restore.md`](restore.md#restoring-a-workspace)).
It has nothing to fill in: the **Connection** step says so and its test runs by itself and always
connects (*Dumpling* and its version), and **Options & save** only says what the file is and that
whoever can read the bucket reads its hosts, users and run logs (the passwords stay encrypted). A
workspace can have several.

### Its options

![Options of a source](design/screens/22-source-menu.png)

View details, edit, duplicate (without the password), test the connection again, or delete it,
only when no backup uses it (the menu says how many do):

![Delete a source](design/screens/23-source-delete.png)

The detail shows the backups that dump it (with their schedule, last and next run), its last 5
connection checks from the [Activity](#activity) (each test, and a run's check when its result
changed: *by Test · admin* or *by Run · Nightly*), with *All in Activity*, and the connection:

![Source detail](design/screens/24-source-detail.png)

**Behind it:**

| Action                       | Call                                                                                                     |
|------------------------------|----------------------------------------------------------------------------------------------------------|
| The types of the first step  | [`GET /api/source-types`](api.md#types-of-sources-and-destinations)                                                           |
| The list                     | [`GET /api/workspaces/{slug}/sources`](api.md#list-sources)                                              |
| Test the form, before saving | [`POST /api/workspaces/{slug}/sources/test`](api.md#test-a-source-before-saving) (`?source={id}` editing: the saved password) |
| Create                       | [`POST /api/workspaces/{slug}/sources`](api.md#create-a-source)                                          |
| Edit                         | [`PUT /api/workspaces/{slug}/sources/{id}`](api.md#edit-a-source)                                      |
| Test a saved one             | [`POST /api/workspaces/{slug}/sources/{id}/test`](api.md#test-a-saved-source)                            |
| Delete                       | [`DELETE /api/workspaces/{slug}/sources/{id}`](api.md#delete-a-source)                                   |
| Drag a row                   | [`PUT /api/workspaces/{slug}/sources/order`](api.md#reorder-sources)                                     |
| The backups of the detail    | [`GET /api/workspaces/{slug}/configs`](api.md#list-configs)                                              |

## Destinations

![Destinations](design/screens/25-destinations.png)

**URL:** `/#/workspaces/{slug}/destinations`; a destination: `/#/workspaces/{slug}/destinations/{id}`

The buckets this workspace writes to, as a list or as cards, with a search and a filter by type. A
row opens the folders of its bucket, to add or delete them there: with at least one folder, each
folder is a connection point on the canvas and the root of the bucket is not; with none, the root
is the only one. A folder a backup writes to can't be deleted. Rows and folders drag by their handle
(⠿), as in Sources; a folder keeps its place on the canvas too.

Beside the status of a destination that connected, a tag counts the checks its last test passed
(write, read, delete): `3/3` in green, red when one is denied, grey while reading waits for a
first backup. On hover, which passed and which didn't. *Test connection* in its menu runs the
three.

![Destinations, grid view](design/screens/26-destinations-grid.png)

### New destination

![New destination](design/screens/27-new-destination.png)

The same dialog in three steps:

1. **Name & type:** a name, as the canvas and Backups show it, and the type: S3, any S3-compatible
   storage. Google Drive, Azure Blob, Dropbox and SFTP are shown as *Soon*.
2. **Connection:** the endpoint (for AWS, `https://s3.<region>.amazonaws.com`), the bucket,
   the region (optional), the access key and its secret key (stored encrypted, never shown again),
   and path-style addressing, needed by most self-hosted S3 servers. The key needs `s3:PutObject`
   and `s3:AbortMultipartUpload` for the backups, `s3:DeleteObject` for retention and
   `s3:GetObject` to download a backup. The connection test starts a multipart upload at the bucket
   root and aborts it, so it proves the key, the bucket and the write permission without leaving
   anything behind; *Next* waits for one that connects. Under its result, its three checks, each
   with what it does and a mark (✓ passed, ✕ denied, a dot while not checked): *Write*, *Read*
   (it reads the newest backup, so it waits for the first one) and *Delete*. A test that doesn't
   connect stops at *Write*.
3. **Folders:** the summary and the folders (optional), dragged by their handle into the order
   they keep. Each new folder is tested the same way (*Check n folders*) before saving; editing,
   the saved ones count as tested until the connection changes.

### Its options

![Options of a destination](design/screens/28-destination-menu.png)

The same as a source: view details, edit, duplicate (without the secret key), test, or delete, only
when no backup writes to it.

![Delete a destination](design/screens/29-destination-delete.png)

The detail shows the backups that write to each folder, its last 5 connection checks (as a
source's) and the connection:

![Destination detail](design/screens/30-destination-detail.png)

Under its last connection check, **Permissions**: whether its access key can write (the backups),
delete (retention) and read (downloads), as its last test or run found. *Read* says *Not checked*
until a backup was written there: the first one checks it.

**Behind it:**

| Action                              | Call                                                                                                          |
|-------------------------------------|---------------------------------------------------------------------------------------------------------------|
| The types of the first step         | [`GET /api/destination-types`](api.md#types-of-sources-and-destinations)                                                      |
| The list                            | [`GET /api/workspaces/{slug}/destinations`](api.md#list-destinations)                                         |
| Test the form, before saving        | [`POST /api/workspaces/{slug}/destinations/test`](api.md#test-a-destination-before-saving) (`?destination={id}` editing: the saved secret key) |
| Create                              | [`POST /api/workspaces/{slug}/destinations`](api.md#create-a-destination)                                     |
| Edit, add, delete or drag a folder  | [`PUT /api/workspaces/{slug}/destinations/{id}`](api.md#edit-a-destination)                                 |
| Drag a row                          | [`PUT /api/workspaces/{slug}/destinations/order`](api.md#reorder-sources)                                     |
| Download a backup (the run detail)  | [`POST /api/workspaces/{slug}/runs/{id}/download`](api.md#download-a-backup), then the link it gives |
| Test a saved one                    | [`POST /api/workspaces/{slug}/destinations/{id}/test`](api.md#test-a-saved-destination)                       |
| Delete                              | [`DELETE /api/workspaces/{slug}/destinations/{id}`](api.md#delete-a-destination)                              |
| The backups of the detail           | [`GET /api/workspaces/{slug}/configs`](api.md#list-configs)                                                   |

## Activity

What a workspace did, in two views, switched at the top right after the refresh: its **Runs**
(the run log, the default) and its **Events**. The title names the one shown (*Workspace ›
Activity › Run log* or *› Events*). The view is in the URL (`?view=events`; none, or an
unknown one, is the run log), and each keeps its own filters there: switching drops those of the
other one. The URLs of the run log before it was here (`runs`, `runs/{id}`) open the same place.

### Runs

![Run log](design/screens/31-run-log.png)

**URL:** `/#/workspaces/{slug}/activity` (`?by=` `schedule`, `manual` or `api`, `?status=` `queued`,
`running`, `success` or `failed`, `?source=` and `?destination=` a type, like `postgres` or `s3`); a
run: `/#/workspaces/{slug}/activity/{id}`

Every run of the workspace, newest first and grouped by day: the backup, its source and
destination, who started it (its schedule, Run now, or *API · the key's name*, with the label the
request sent, `v1.4.2`, as a chip under it), when, how long it took, its size and its status. A run
asked for while its config runs waits **Queued**, with an hourglass, and starts when that one ends.
A search (also by label and key), and filters by who started it, status, source type and
destination type, which go in the URL so a filtered log can be shared:

![Run log, filters](design/screens/32-run-log-filters.png)

A run opens its details: its id (with a button to copy it), its steps (connect, dump, upload), who started it (*API*, and the key
and the label under it), where the file went, its size and duration, the error of a failed one, and
its log, which can be copied whole or in part: where the
file went, the error and the log are selectable, as are the connection values (host, endpoint,
bucket) in the detail of a source or destination and the error of a failed connection check. The
password of a source never appears in it. A run that succeeded has **Download** beside where its
file went: the browser downloads the backup through Dumpling, with a link that works once. It is
off, with the reason under the path, when the backup was deleted by the retention of its config or
replaced by a later run with the same object key (the path is struck through), is no longer in
the destination (deleted or moved by hand: a download finds out, says it and the run keeps it), was made before
0.4.0, its destination was deleted or points to another bucket, or the destination can't read
objects (`s3:GetObject`). In the list, a run whose backup the retention deleted has a *Deleted*
tag (when, on hover). Under it, *Edit config* opens the canvas, *Close*, and
once the run ended *Retry now* (failed) or *Run again* (succeeded) starts its config again.

![A failed run](design/screens/33-run-failed.png)

|                                                      |                                                          |
|------------------------------------------------------|----------------------------------------------------------|
| ![A run in progress](design/screens/34-run-running.png) | ![A run that succeeded](design/screens/35-run-succeeded.png) |
| **In progress**: the step it is on, the bytes so far, the estimated percentage and the log as it is written | **Succeeded**: where the file went, to restore it |

A run in progress updates on its own, in the list (*In progress · ~58 % · 612.40 MB so far*) and
in its dialog: the bar fills with the percentage (it only moves, without a previous backup to
compare with or once past its size), the duration counts and the log grows line by line. A run started elsewhere appears at the top by itself.

To restore a backup, see [`restore.md`](restore.md).

**Behind it:** [`GET /api/workspaces/{slug}/runs`](api.md#run-log) for the log (the 200 newest,
without their log lines), [`GET /api/workspaces/{slug}/runs/{id}`](api.md#a-run-and-its-log) for a run, with
its log, and [`GET /api/workspaces/{slug}/runs/events`](api.md#follow-every-run-of-a-workspace) for
the runs in progress.

### Events

![Activity](design/screens/45-activity.png)

**URL:** `/#/workspaces/{slug}/activity?view=events` (`?kind=` `change`, `check`, `alert` or
`retention`, `?by=` `admin`, `key` or `system`, `?object=` `source`, `destination`, `config`,
`alert`, `apikey` or `workspace`). *All in Activity* in the detail of a source or destination opens
it too.

What happened in the workspace, newest first and grouped by day (with its changes and failures):
sources, destinations, configs, alerts and API keys created, changed and deleted, the workspace
changed or imported, every connection check, the alerts sent and the backups a retention deleted.
Each row says what happened and to what, a line about it (the fields changed, the error), who did
it (*Admin*, *API · the key*, or *Dumpling* before or after a run) and when. New events come on
their own, on top, with a *New* tag. A search (by what, object or who) and filters by kind, who
and object:

![Activity, filters](design/screens/46-activity-filters.png)

*View* opens an event: its id, when, who, and what it is about. A change lists each field before
(struck through) and after; a secret only says *Hidden → Changed*. A check shows its result and
the one before it; an alert, whether it was sent and where; a retention, the backups it deleted.
Under it, links to the source, destination, pipeline editor, alerts or API keys, and to its run.

|                                                       |                                                         |
|-------------------------------------------------------|---------------------------------------------------------|
| ![A change](design/screens/47-event-change.png)        | ![A connection check](design/screens/48-event-check.png) |
| **A change**: each field before and after              | **A check**: the error, and the check before it         |

It is kept 90 days, as the run log, unless [`KEEP_ACTIVITY_FOR`](../README.md#how-long-the-activity-is-kept) says otherwise. The list has the 200 newest.

**Behind it:** [`GET /api/workspaces/{slug}/events`](api.md#list-the-activity) and
[`GET /api/workspaces/{slug}/events/stream`](api.md#follow-the-activity) for the new ones.

## API keys

![API keys](design/screens/36-api-keys.png)

**URL:** `/#/workspaces/{slug}/keys`

Keys for other systems to use the workspace through the API: a deploy pipeline that backs up before
a migration, a script, a dashboard. Each row has the key's name and id, its access (the template its
permissions match, *Run backups*, *Read only*, *Full access*, or *Custom*) and how many
permissions, its configs (*All configs*, or the ones it is limited to), when it was created and
when it was last used, with the last run it started and its label. A search by name or id, and
filters by access, by config (the keys that reach it) and by permission:

![API keys, filters](design/screens/37-api-keys-filters.png)

The rows drag by their handle (⠿) into the order you want, as sources and destinations; with a
search or a filter on, the handles are dimmed. The menu of a row edits the key or deletes it, after
a confirmation: whatever uses it gets a 401 from then on, and the runs it started stay in the run
log.

**New API key** opens its form: a name (the run log shows it), a template that marks its
permissions, and the permissions themselves by resource, each with a tooltip of what it allows
(changing one makes it *Custom*). *Download*, among those of the runs, lets the key download the
file of a backup, which holds all the data of its database: only *Full access* marks it. *Activity* lets it read the activity, without the alerts and keys; a key limited to some configs can't have it. **Only some configs** limits it to the ones chosen, in two columns
with the id of each (and a button to copy it) and its source → destination: it runs only those and
sees only their runs. It is off and dimmed, with the reason under it, while the key has no
permission on configs or runs (the limit wouldn't change anything); on, *Create* configs, the
*Canvas* and creating, editing, deleting and testing sources and destinations are unchecked and
dimmed, since they reach beyond those configs. Editing a key changes all of that, never the key itself.

![New API key](design/screens/38-new-api-key.png)

Creating it shows the key once, with a button to copy it and a `curl` to run a backup with it (with
the id of the config when the key is limited to one, `CONFIG_ID` otherwise); to
renew a key, create another and delete the old one. [`integrations.md`](integrations.md) has the
whole pipeline.

![A new key](design/screens/39-api-key-created.png)

**Behind it:** [`GET /api/workspaces/{slug}/keys`](api.md#list-api-keys), with the configs and the
sources for the form; [`POST`](api.md#create-an-api-key) and
[`PUT …/keys/{id}`](api.md#edit-an-api-key) to save one, [`PUT …/keys/order`](api.md#reorder-api-keys)
when a row is dropped, and [`DELETE …/keys/{id}`](api.md#delete-an-api-key).

## Alerts

![Alerts](design/screens/40-alerts.png)

**URL:** `/#/workspaces/{slug}/alerts`

Who is told when a backup of the workspace fails: every failed run, scheduled or started by hand or
by a key, is sent to each active alert. Each row has the alert's name, its type (*Webhook* or
*Email*), where it sends (the host of the webhook, never its URL; the first address of an email and
how many more), its last send (*Sent · 2 h ago*, or *Failed* with the reason; the service keeps it
in memory, so it is empty after a restart) and whether it is *Active*. A search by name, type or
where it sends, filters by type and by status, and rows that drag into the order you want.

The menu of a row edits the alert, sends a test through it as it is saved, disables it (it stays in
the list and nothing is sent) or enables it again, and deletes it after a confirmation.

![The options of an alert](design/screens/41-alert-menu.png)

**New alert** opens its form in three steps. *Name & type*: its name and one of the two types.
*Connection*: for a webhook its URL, a secret (Slack, Discord, ntfy or your own endpoint: it gets a
POST with a JSON); for an email the SMTP host, port and security (*STARTTLS*, *TLS* or *None*,
which warns that everything travels in clear), the username and password if the server asks for
them, who it is from (its address and, if you want, the name shown beside it instead of *Dumpling*)
and the addresses it goes to. An info icon beside the title of the server
lists the host, port and security of the mail services most used, and picking one fills them in. **Send test** sends a short message from the
service, in the language of the console, and the step only continues once one was sent; editing an
alert without touching its connection needs no new test, and a secret left empty keeps the saved one.

![New alert, a webhook](design/screens/42-new-alert.png)

![New alert, an email whose test failed](design/screens/43-new-alert-email.png)

*Message & save*: what it says (and the subject of an email). Both are optional, with the default
shown as the hint; what is in braces (`{config}`, `{source}`, `{destination}`, `{error}`…) is
replaced with the data of the run. The info icon by *Message* lists them; each is a chip under
the field, with what it writes in its tooltip, and a click adds it where the cursor is. A preview
shows the message with an example.

![New alert, its message](design/screens/44-alert-message.png)

Only the admin sees this section: an API key has no permission on alerts.

**Behind it:** [`GET /api/workspaces/{slug}/alerts`](api.md#alerts); `POST` and `PUT …/alerts/{id}`
to save one, `POST …/alerts/test` for the test of the form and `POST …/alerts/{id}/test` for the
one of the menu, `PUT …/alerts/{id}/enabled`, `PUT …/alerts/order` when a row is dropped, and
`DELETE …/alerts/{id}`.

## Loading and errors

While it starts, the console shows its mark, its name and a bar, in its language (the one chosen
with the flag, else the browser's):

![Starting](design/screens/54-splash.png)

If something it needs before the first screen fails (what it keeps in the browser, for example),
it says so in place of the splash, with **Try again**, which starts it over:

![Could not start](design/screens/55-init-error.png)

Each screen loads as a skeleton of itself:

![Loading](design/screens/53-loading.png)

|                                                      |                                                          |
|------------------------------------------------------|----------------------------------------------------------|
| ![Not found](design/screens/49-not-found.png)        | ![Connection lost](design/screens/50-connection-lost.png) |
| **Not found**: an unknown URL or workspace: *404*, the path asked for, and *Go to Backups* of the open workspace and *Switch workspace*; an unknown id shows a notice over its screen instead | **Connection lost**: the service doesn't answer; it names the service's address and tries again. When Backups had already loaded, what it showed stays, under an amber banner that tries again every 10 s or with *Retry now* |
