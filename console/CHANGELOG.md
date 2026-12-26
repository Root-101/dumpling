# Changelog

## 0.5.1

- No changes in the console: the version goes with the service.

## 0.5.0

- **Activity** (`/#/workspaces/{slug}/activity`, in the rail where the Run log was): the run log and
  the events of the workspace, switched at the top right (`?view=events`; the run log by default).
  The events go by day, live, with a search and filters by kind, who and object; each opens with
  what changed (before and after, secrets as *Changed*), the result of a check or an alert, the
  previous check, and links to what it is about and its run.
- The detail of a source or destination lists its last 5 connection checks, who ran each (a test or
  a run) and when.
- An API key can have *Activity* (`event.list`).
- The run log is the first view of the Activity (`activity`, a run `activity/{id}`); its old URLs
  (`runs`, `runs/{id}`) open the same place. The filters of the events are in the URL too (`?kind=`,
  `?by=`, `?object=`).
- The rail has no count of failing backups: the workspace cards and Backups have it.
- Backups open in the *Manual* sort (the order set by hand), now the first option of the sort.

## 0.4.0

- **Retention** in the dialog of a config, in a new step, *Advanced*: keep the last N backups, keep
  them N days, or both; off by default. It warns when the destination can't delete objects and says
  how many backups the next run would delete. A config with a retention shows it on the canvas and
  in Backups (`7 · 30 d`), and a backup it deleted has a *Deleted* tag in the run log and in the
  recent runs.
- **Download** in the detail of a run that succeeded, through the service; off, with the reason,
  when the backup is gone or can't be read. A backup deleted by hand in the bucket is said when
  the download is asked for, and its run stays marked.
- The detail of a destination shows what its access key may do (write, delete and read), and the
  test of its form lists them as its three checks. In the list, a tag beside its status counts the
  ones that passed (`2/3`), with which on hover.
- An API key can have *Download* (`run.download`), marked only by *Full access*.
- The steps of a dialog share its width by the length of their names: four fit.
- A placeholder chip of an alert's message adds it where the cursor is, not at the end.
- The object key of a config has its placeholders as chips under it, as the message of an alert:
  a click adds one where the cursor is. In both, the tooltip of a chip says what it writes, and
  the message of an alert has the info icon that lists them.

## 0.3.0

- **Alerts**, a new section of each workspace (the bell in the rail): who is told when a backup
  fails, by a webhook (Slack, Discord, ntfy or your own URL) or by email through your SMTP server.
  The form tests the connection before it lets you continue, the message can be written with
  the data of the run in braces and a preview, and each alert can be tested, disabled and
  reordered from the list, which shows how its last send went.
- The header of a screen can carry an info icon after its description.
- The form of an API key with *Only some configs* on unchecks and dims creating, editing, deleting
  and testing sources and destinations, as the service refuses them.
- **Cancel** in the dialogs that import workspaces, create one and add a folder closes the dialog:
  it closed the screen behind it and left the page empty.
- An email alert takes a **sender name**, shown beside its address instead of *Dumpling*.
- The connection of an email alert is in three parts (the server, the account, from whom and to
  whom), with the help of the password and of the recipients in an info icon beside their label.
- An info icon beside *Which server sends it?* lists the host, port and security of the mail
  services most used (Gmail, Outlook.com, Microsoft 365, Yahoo, iCloud, Zoho), and picking one
  fills them in.
- The **Run log** is under the canvas in the rail, with what a workspace does; what it is set up
  with comes after.
- The description of a type in a form takes up to two lines instead of being cut.

## 0.2.0

- Backups, the run log, the dialog of a run and the canvas follow the runs of the workspace live,
  whoever started them: no more polling after Run now, and no Refresh to see how far a run got.
- A run in progress shows an estimated percentage (*~58 %*) next to its bytes, a bar that fills
  with it, how long it has been running and its log as it is written. Without a previous backup
  to compare with, or once the run wrote more than it, there is no percentage and the bar only
  moves.
- Countdowns and *started … ago* use the clock of the service.
- If the stream drops the console opens it again (2 s to 30 s apart) and meanwhile asks for the
  runs in progress.
- *View run* in the run log only turns bold under the pointer.
- Pipeline editor: a click on a source or on a folder of a destination selects its config, and
  with several lights them all without selecting one; the header of a destination lights every
  config that writes to it. Before, the first config that used the node was selected. Sources,
  configs and destinations have the cursor of a button, as a click selects them.
- Backups, sources, destinations, the run log and the API keys scroll only their rows: the
  summary, the search and filters, the column titles and the line under the table stay in place.

## 0.1.9

- Sources: the type *Dumpling* backs up the workspace itself. Its form has nothing to fill in (the
  test runs by itself and always connects), and the lists, the detail and the canvas show *This
  Dumpling* as its host and the version of Dumpling as its server's.

## 0.1.8

- When the service can't be reached, the errors say *Can't reach the Dumpling service at …*
  with its URL, not that the internet connection failed.
- A sign-in locked after too many failures says *Try again in N minutes*, from the
  `Retry-After` of the service.
- In Spanish, *backups* everywhere, as in the rail: the title of Backups and other texts said
  *respaldos*.
- The splash of `index.html` comes in the language chosen with the flag, like the console; the
  browser's only until one is chosen.
- The workspaces of an import count each thing with its plural: *1 destination*.
- The days of the run log count with their plural in Spanish: *1 correcta · 1 fallida*.
- The duration of a run is the one the service measured: a backup of 190 ms said *0.0 s*, as
  its start and end are kept to the second.
- In Spanish, *clave del objeto* everywhere: the field of a config and its errors said *object key*,
  the service *clave del objeto*.
- The warning of a long name (source, destination or config) measures it on its node: a config's
  name shares its line with the cron, and *Nightly full* no longer warns.
- Built with Flutter 3.50.1 and the latest version of every dependency (go_router 18, material_ui
  1.11, flutter_svg 2.5, flutter_secure_storage 11.2…).
- A run that wrote nothing (it failed connecting) shows its size as *—*, not *0 B*.
- Reads `expire_at` of the sign-in as ISO 8601, as the service now writes it.
- When the console can't start, it says so with «Try again» instead of staying on the splash.
- The button that shows the password says what it does to a screen reader.
- The lists of sources, destinations, backups and workspaces reload when the canvas is saved
  or a run started from it ends, without leaving the screen.
- Loads four weights of DM Sans instead of eighteen files: a lighter first load.
- *Run again* closes the dialog of the run for good: it could open again over the run log.
- The hint of a saved password or secret key says it is kept only while the server and user
  (endpoint and bucket) stay the same.

## 0.1.7

- The dialog of a disabled config says *Disabled* in *Output* and *Review*, not its frequency and
  cron.

## 0.1.6

- **API keys** in the rail: the keys of the workspace with their access (*Run backups*, *Read
  only*, *Full access* or *Custom*), configs, creation and last use (and the last run they
  started); a search, filters by access, config and permission, and rows that drag into order.
  The form has templates and every permission with a tooltip of what it allows, and can limit the
  key to some configs (dimmed while it has no permission on configs or runs; on, it takes away
  creating configs and the canvas); a new key is shown once, with a button to copy it and a `curl`
  to use it.
- Run log: who started a run (*API · the key*) with the label it was sent as a chip, the status
  *Queued* with an hourglass, a filter *Started by*, and the search finds labels and keys. The
  detail of a run says *Started by: API* and the key and label under it.
- **The ids the API asks for, at hand:** the slug under the name of each workspace, the id of a
  config in Backups (and *Copy config id* in its menu) and in a tag beside its name in its dialog,
  and the id of a run in its details; each selectable, with a button to copy it. The `curl` of a
  new key limited to one config carries its id.
- Workspace settings: the workspace ID first, and *Edit* under the details instead of in the footer.
- Workspaces: each card the same height, whatever it says (a last run in two lines, no
  description), with the square of its color beside the name and the slug, and the description
  under them.
- Backups: a column *Config* with the name of each config and its id under it; the status is a
  square with its icon (✓, ✕, the ring while it runs, an hourglass while queued) and its word as
  the tooltip; the source shows its type under its name instead of the config.
- Backups and the canvas show a queued run as running: Run now on a config that runs queues the
  new run instead of failing.
- The detail of a run as in the design: as wide, its status on a tinted pill, no big status icon,
  and *Edit config*, *Close* and *Retry now* (or *Run again*) under it.
- Sources, destinations and configs made through the API land on the canvas, each config between
  its ends and none over another (they used to pile up at one spot).
- Small things as in the design: a disabled primary button dims its text (*Save canvas* without
  changes), *View run* underlined, *How to use a key* in the header of API keys, the folders of a
  destination in grey, *Last backup* / *Oldest first* in the sort, and the ⋮ lit while its menu is
  open.
- The form of a key as in the design: the boxes of the permissions and of the configs with softer
  borders; the configs in two columns (one in a narrow window), each with its name, its id with a
  button to copy it, and its source → destination under them, with a tooltip when they are cut;
  the three templates the same height, and the summary says *1 config* in singular.
- Run log filters in the order of the design (source type, destination type, started by, status),
  each status with its colored dot.
- *Your session expired* over the screen blurred, with the user already in (after a reload too,
  from the token) and the link to the sign-in page underlined.
- Deleting a workspace asks as in the design: without a ✕, the warning filled, and what it deletes
  counted (*5 sources, 5 destinations, 7 configs*).
- Backups: *Failing* tinted red when something fails and *last run succeeded* in green; the
  schedule in words (*Every hour*, *Daily at 02:30*, *Every 6 hours*).
- *(optional)* in a field's label in regular weight, as in the design.
- Destinations show their endpoint without the bucket, as in the design; the search still finds it.
- The last run of a config on the canvas shows its whole date, also in Spanish.
- Any dialog closes when another screen takes the URL (the address bar, the browser's back).
- The detail of a source or destination as wide as in the design.
- Backups keeps what it showed when the service stops answering, under a banner that tries again
  every 10 s or with *Retry now*.
- *Not found* as in the design: *404*, the path asked for, *Go to Backups* and *Switch workspace*.
- A dialog opened by its URL (a source, a destination, a run) closes when another screen takes the
  URL, instead of staying over it, and another id in the URL replaces it instead of piling up.
- The confirmations (delete a source, destination or backup, discard the canvas) look as in the
  design: the title and the text to the left, Cancel and the action to the right, without a ✕.

## 0.1.5

- A dropped row no longer shows the old order for a frame before taking its place.

## 0.1.4

- Nothing in the console; the version follows the service.

## 0.1.3

- Sources, destinations and the folders of a destination (under its row and in its form) drag by a
  handle (⠿) at the start of the row; the order is saved as it drops, and goes back if the service
  refuses it. Backups has a *Manual* sort that drags the same way. With a search or a filter on,
  the handles are dimmed and say why.
- Saving the canvas keeps the order of the sources and destinations, on it or off it.

## 0.1.2

- Workspaces: **Export all** downloads every workspace as a JSON file, and each card exports its
  own; **Import** opens a dialog to drop or choose that file, shows what it adds (a taken name as
  `Prod (2)`) and adds it.
- The settings button of a workspace is a gear; the export arrow points down (the file comes to
  you) and the import arrow up.
- Deleting a workspace: the name to type stands out, and Enter deletes once it matches.
- Backups: a next run more than a day away reads `30 d 5 h` instead of `725 h 39 min` (and so do
  the durations of runs); the clock at the foot of the table ticks on its own.
- Spanish: *Orígenes* and *Destinos* everywhere; their own screens said *source* and
  *destination* (`Nuevo source`).
- The cron ⓘ of a config opens wider (480 px), so its lines don't wrap.
- A disabled config shows *Disabled* instead of its cron, on the canvas, in Backups and in the
  detail of its source; in its dialog, turning it off turns off the frequency and the cron.

## 0.1.1

- No changes in the console: the README drops its Railway section, now that the
  [Railway template](https://railway.com/deploy/dumpling) explains the deploy in its overview.

## 0.1.0

- The source and destination forms follow the design: the name goes in the first step, with the
  type; the connection test is in the second, next to the fields it checks (with TLS, for a
  source), and *Next* waits for a test that connects. A destination tests its bucket root there,
  and in the last step each new folder (*Check n folders*) before saving.
- The cron of a config has an ⓘ, as in the design: its five fields, some examples and the syntax.
- Backups: *Next backup in* counts down every second and shows only the seconds in its last minute
  (it stayed at `1 min 0 s`). Once the backup is due it says *Updating in 3…, 2…, 1…* and the list
  reloads with its run and the next one; meanwhile the due rows show *Loading*.
- The splash follows the design: the mark, the name, *Connecting to the backup service…* and a bar
  on the grid, the same from the first paint of the page until the console starts.
- The console starts in the language of the browser when it is Spanish, and in English otherwise
  (it always started in English); the one chosen with the flag still wins.
- Where a file went, the log and the error of a run, the connection values of a source or
  destination and the error of a failed check can be selected and copied.

## 0.1.0-rc.7

- No changes in the console: the version follows the service's.

## 0.1.0-rc.6

- A config created on the canvas starts with the schedule, compression and object key of the
  workspace, so its dialog shows them instead of empty fields.

## 0.1.0-rc.5

- No changes in the console: the version follows the service's.

## 0.1.0-rc.4

- No changes in the console: the version follows the service's.

## 0.1.0-rc.3

- No changes in the console: a new version now shows on reload (the service serves it with
  `Cache-Control: no-cache`).

## 0.1.0-rc.2

- The wordmark has a version for light backgrounds (`docs/design/brand/wordmark-light.svg`):
  the README shows one or the other with the theme of GitHub.

## 0.1.0-rc.1

The first release candidate, on the API of the service.

- Sign in, with the error of the service in the form; while it signs in only the form's side is
  blurred. Back to the page asked for after signing in; a session that expires keeps the screen
  under a dialog that signs in again.
- Workspaces: cards with counts, health and last run; create; settings with the defaults; delete
  by typing its name; switch from the rail or the URL.
- Every screen has its own path: bookmarks, reloads, back and forward.
- The rail splits its items with dividers and expands from a notch on its edge, each item with
  its name.
- Sources and destinations: list or cards with search and type filter, the logo of each type,
  create, edit, duplicate, test and delete; the folders of each bucket from its row. Created and
  edited in a dialog in steps as tall as the screen; each step starts with what the steps before
  chose. A source has a TLS selector (on by default, with a warning when turned off).
- The canvas, loaded from and saved to the service: Save (only with changes), Test run, and a
  dialog in steps per config (name, frequency or cron, enabled, object key with a preview and a
  list of its placeholders, compression, Run now). An empty cron goes back to the workspace's
  schedule. Its nodes show the logo of their type, and each config its last and next run in UTC
  and local time. A guide for an empty workspace. The right click opens only the menu of the
  canvas. Leaving it, or signing out, with edits asks first; Discard drops them.
- Warnings that don't block: a name too long to read on the canvas, gzip on top of a custom dump.
- Backups: healthy, failing and the next run; every backup with its last and next run, filters,
  sort and Run now.
- Run log: every run with filters by status, source type and destination type; a row opens on
  where the file went, the error and the log, which can be copied.
- Not found and Connection lost pages; each screen loads as a skeleton of itself.
- English and Spanish; times in UTC with the local time next to them.

## 0.0.1

Proof of concept of the pipeline canvas, with a demo pipeline (nothing is saved yet).

- Sources, configs and destinations as nodes: drag them, click to select a config.
- Drag from a source port to a folder or bucket to create a config, or onto a config to give it
  that source; from a config's out port to (re)connect it to a destination.
- Click a connection and remove it (its trash button or `Del`): sources, configs and destinations
  can be left unconnected. `Del` with no connection picked deletes the selected config.
- Only complete flows (database → config → destination) are kept: everything else (a config missing
  an end, a database or destination with no complete config, and their wires) is drawn in amber,
  and a warning says it is discarded when the pipeline is saved.
- The add toolbar, the warning and the view controls (with their popovers) sit on the left.
- Right click: on a connection or a node, remove / delete it; on empty space, add a database or a
  destination there. A click on empty space clears the selection.
- Pan only with Space + drag (or the middle button), scroll or arrow keys; zoom (Ctrl + scroll,
  `+` / `-`), center (`F`), reset (`0`), close the config (`Esc`).
- Shortcuts help (`?` or the keyboard button) and canvas settings open above the view controls,
  one at a time.
- Inspector of the selected config: frequency, object key and the path the next run writes.
