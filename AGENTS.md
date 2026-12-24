# AGENTS.md

The single source of truth for whoever changes this repository: the interface monitor, an
[abap2UI5](https://github.com/abap2UI5/abap2UI5) addon. [README.md](README.md) says what it is
for, [TODO.md](TODO.md) the tasks it is built by, in their order. What is written here holds;
where a task left a choice open, the decision taken is under "Decisions".

Everything is in English: code, comments, commit messages, documentation.

## What this repository is

One list for every message that enters or leaves an SAP system: logged, shown with its error,
corrected and processed again. The core knows no technology; a handler
(`z2ui5_if_ifm_handler`) processes the messages of one interface, an adapter
(`z2ui5_if_ifm_adapter`) reads the messages a technology of the standard keeps itself.

| Path | Contents | Names abap2UI5 |
| --- | --- | --- |
| `src/00` | The core: message store, status, error handling, restart, the interfaces, the registry of interfaces - and the copies of technical-api | no |
| `src/01` | The adapters, one class per technology | no |
| `src/02` | The app | yes |
| `scripts/` | Downport, unit tests, the core check, the pinned framework | |
| `.github/scripts/vendor-context.mjs`, `.github/abap-util.json` | The copies of the context class and the exception | |

Folder logic is `PREFIX` (`.abapgit.xml`): the sub-packages are named after the package the
repository is installed into, with `_00`, `_01`, `_02`.

## Names

| Object | Name |
| --- | --- |
| Classes | `z2ui5_cl_ifm_*` |
| Interfaces | `z2ui5_if_ifm_*` |
| Exception | `z2ui5_cx_ifm_error` |
| Tables | `z2ui5_t_ifm_01` ... `z2ui5_t_ifm_05` |
| Packages | `src/00` core, `src/01` adapters, `src/02` app |

A class name has at most 30 characters, a table name at most 16. abaplint's `object_naming`
enforces the prefixes. Do not invent other names.

## Rules

1. **main is Standard ABAP from 7.50 on and ABAP Cloud; the branch `702` is generated.**
   `scripts/downport.mjs` writes it with `abaplint --fix` and `.github/abaplint/abap_702.jsonc`,
   `npm run check:702` lints a downported copy, the workflow `downport` pushes it to `702` on
   every push to main. Never commit to `702`, never commit downported source to main.
2. **Never `RETURNING` together with `EXPORTING` or `CHANGING`** in one method - it does not
   compile before 7.40 and the downport leaves it as it is. `mix_returning` refuses it.
3. **No SAP API in the classes.** Everything system-specific goes through
   `z2ui5_cl_ifm_context`, the copy of the context class of
   [abap-util/technical-api](https://github.com/abap-util/technical-api) (its
   [API.md](https://github.com/abap-util/technical-api/blob/main/API.md) lists what there is).
   A method it lacks is added in technical-api first, with its test there, and then taken over
   (see "The copies of technical-api"). Until then such a call goes into the one class
   `z2ui5_cl_ifm_sys`, one small method per call, and is listed under "Needed in
   technical-api" below - nowhere else.
4. **All SQL is in `z2ui5_cl_ifm_db`**, nowhere else.
5. **`src/00` and `src/01` name no class of abap2UI5.** `scripts/core.mjs`
   (`npm run check:core`) fails for any word `z2ui5_...` in their code that is not an object of
   this addon.
6. String literals use backticks; `xsdbool( )`; `NEW #( )`.
7. Every public method has ABAP Doc and a unit test.
8. **One task, one change**, in the order of the TODO, with the task ticked in the same
   change. **Do not widen the scope**: what README lists under "Not in scope" stays out.

## The copies of technical-api

`src/00/z2ui5_cl_ifm_context` and `src/00/z2ui5_cx_ifm_error` are copies of
`zabaputil_cl_util_util_context` and `zabaputil_cx_util_util_error` of technical-api, at the
commit `.github/abap-util.json` names. **They are never edited here.**

- `node .github/scripts/vendor-context.mjs <technical-api checkout>` writes them: the context
  class trimmed to the members the classes of `src/` and their tests name
  (`z2ui5_cl_ifm_context=>name`), the `class_constructor`, what the exception names, and
  everything those name in turn.
- **A class that names a further member of the context class re-runs the script** in the same
  change, against a checkout at the commit of the manifest - or moves the commit when it takes
  over a newer technical-api.
- The workflow `sync` runs the script on that commit and fails for any difference to what is
  committed, then runs technical-api's `sync-check.mjs`; against technical-api main it only
  reports.
- The licence of technical-api is in `LICENSES-THIRD-PARTY.txt`. Whatever is taken over later
  is added there in the same change.
- abaplint excludes the copies from the rules that read their own code and find something
  there (`check_subrc`, `cyclic_oo`, `dangerous_statement`, `catch_and_raise`,
  `unreachable_code`, `unnecessary_continue`, `unused_methods`, `unused_types`,
  `unused_variables`): a finding there is fixed in technical-api.

## Build & verify

```bash
npm ci
npm run check        # abaplint at 7.50, as ABAP Cloud, the 7.02 downport of a copy,
                     # the core check, the abap2UI5 linter
npm run test:unit    # the ABAP Unit tests in the transpiled backend of abap2UI5
npm test             # both
```

- abaplint resolves abap2UI5 from its `main` (the 7.02 lint from its branch `702`). The unit
  tests run in abap2UI5 at the commit `.github/upstream.json` pins: `scripts/upstream.mjs`
  checks it out under `.deps/`, downports and transpiles it once per commit, and
  `scripts/unit.mjs` hands it to the runner `abap2ui5-unit` of `@abap2ui5/mcp-server`. Bump the
  commit to move on.
- The tables of `src/` are created in the database of the transpiler (SQLite) when the tests
  run.
- **A green run proves that the code parses, lints at 7.50, as ABAP Cloud and downported to
  7.02, and runs under the transpiler - not that a system activates it.** Say which checks ran.
  Never write that something was tested on a system when it was not.

### Workflows

| Workflow | When | What |
| --- | --- | --- |
| `ci` | pull request, push to main | the three abaplint runs, the core check, the abap2UI5 linter, the unit tests |
| `downport` | pull request, push to main | the downport, linted at 7.02 - pushed to `702` only on a push to main |
| `sync` | pull request, push to main | the copies of technical-api against the commit they were taken from |

Every action is pinned to a commit sha, the tag in a comment.

## The app (`src/02`)

- The rules for an abap2UI5 app are the framework's guide,
  [building-apps.md](https://github.com/abap2UI5/abap2UI5/blob/main/docs/agents/building-apps.md):
  one class per screen implementing `z2ui5_if_app`, views with `z2ui5_cl_ui5_view_builder`,
  the dispatcher one `IF`/`ELSEIF` chain, **PUBLIC is bound data only**.
- The app calls the core (`z2ui5_cl_ifm`) and the context class - no SQL, no SAP API.
- `npm run fix` lays out the view chains (the linter's `chain-house-layout`); the linter's
  render check loads every view headless.
- **The tests drive the app through the framework** with `z2ui5_cl_ui5_test` (start, set the
  model, fire events, read the view, the model and the messages). The framework runs
  `ROLLBACK WORK` around `main( )`, so the data a test needs is committed in `setup` and
  removed in `teardown` (`RISK LEVEL DANGEROUS`). `z2ui5_cl_ui5_test` is marked deprecated
  in the framework in favour of `z2ui5_cl_frontend_sim` of abap2UI5/headless-frontend, which
  would be a second dependency of the tests; it is in the pinned framework and used until it
  is not.

## Conventions of the abapGit files

- Every `.xml` sidecar is UTF-8 **with** a BOM, as abapGit writes it (`xml_bom`).
- No blank at a line end, no tab, 7-bit ASCII, lines up to 255 characters.
- The `CLSNAME` in a `.clas.xml` matches the file name (`xml_consistency`).

## Decisions

Where the TODO left a choice open, the simplest that met its "Done when":

- **0.1** The placeholder class `z2ui5_cl_ifm_placeholder` with one test exists only until the
  core has a class of its own (task 1.1 removes it).
- **0.2** Rule 5 is checked by a script (`scripts/core.mjs`), not by an abaplint rule: no rule
  of abaplint restricts what one folder may name.
- **0.3** The workflow `downport` also runs on a pull request, without its push step, so that a
  pull request fails for what would break the branch `702`.
- **0.4** The workflow `sync` does more than abap-pdf's: before technical-api's
  `sync-check.mjs` (which compares method bodies and declarations) it runs the script and
  compares the files, so a change of a comment or a type in a copy fails too.
- **0.5** `LICENSES-THIRD-PARTY.txt` carries the licence of technical-api as its `LICENSE`
  has it, with its copyright line: the MIT License asks for that notice in every copy.
- **1.1** The exception of 1.1 is the copy `z2ui5_cx_ifm_error` of 0.4 - nothing is added to
  it, it is never edited here. The types of `z2ui5_if_ifm_types` hold every text as a
  `string` (the values of `cs_status`, `cs_direction`, `cs_action` too); only the tables keep
  fields of a fixed length. The source of a message is `cs_source-stored` or the name of the
  adapter that read it. abaplint's `unused_types` does not read `z2ui5_if_ifm_types`: its
  types are the API for the app, the adapters and the callers. The placeholder class of 0.1 is
  gone.
- **1.2** The fields: `z2ui5_t_ifm_01` `NAME` (30), `DIRECTION` (3), `HANDLER_CLASS` (30 -
  `HANDLER` is a reserved field name), `RESPONSIBLE` (12, a user), `RETENTION_DAYS` (INT4),
  `AUTH_GROUP` (10), `DESCRIPTION` (80); `z2ui5_t_ifm_02` `ID` (32), `INTERFACE` (30),
  `DIRECTION`, `STATUS` (10), `PARTNER` (60), `TIMESTAMP`, `ERROR` (string), `ERROR_FIELD`
  (61), `VERSION` (INT4, the current content version); `z2ui5_t_ifm_03` `ID`, `NAME` (30),
  `VALUE` (120); `z2ui5_t_ifm_04` `ID`, `VERSION`, `PAYLOAD` (string), `UNAME`, `TIMESTAMP`;
  `z2ui5_t_ifm_05` `ID`, `COUNTER` (INT4), `TIMESTAMP`, `UNAME`, `ACTION` (20), `TEXT`
  (string). A time is a `TIMESTAMP` in UTC. Data class `APPL1`, no buffering. The indexes are
  `Z01` and begin with the client. The test of the tables is the test include of
  `z2ui5_cl_ifm_db`, which 1.2 creates with the row types only: that keeps all SQL, the
  tests' too, in that class.
- **1.3** `z2ui5_cl_ifm_db` has static methods per table (`interface_*`, `message_*`,
  `key_*`, `content_*`, `history_*`), takes ranges for what a search selects by
  (`ty_s_where`) and commits nothing. An insert of a row that exists, and an update of one
  that does not, raise `z2ui5_cx_ifm_error`; a read of a row that does not exist returns it
  initial. Paging is not SQL: `OFFSET` comes with 7.51, so a search reads up to `max_rows` rows
  and the caller drops what it skips. A key search is a select of its own
  (`key_ids`) whose ids then restrict the messages - no subquery.
- **1.4** The registry keeps the name and the handler class in upper case; a name has at most
  30 characters, the direction is `IN` or `OUT`. A handler class is optional - an interface
  whose messages are only logged (`log( )`) has none - and when given it is checked by name
  with the context method `rtti_check_class_impl_intf` against `Z2UI5_IF_IFM_HANDLER`, so the
  registry needs no static reference to the handler interface.
- **`z2ui5_cx_ifm_error` is in no `RAISING` clause.** It is a `cx_no_check` (technical-api's
  exception), and before 7.55 only subclasses of `cx_static_check` and `cx_dynamic_check` may
  be declared there. What a method raises is said in its ABAP Doc text.
- **1.5** `z2ui5_if_ifm_message` has, besides the methods the TODO names, `partner( )` - the
  core reads back what `set_partner( )` set. A key name is kept in upper case, at most 30
  characters (longer or empty raises); a value is cut at 120 characters and a partner at 60,
  the lengths of their fields. `add_key` with a name that is there changes its value. The
  message object writes nothing: `z2ui5_cl_ifm` stores what the handler left in it.
- **1.6** `z2ui5_if_ifm_handler~process` declares `RAISING cx_static_check`, so a handler may
  raise its own checked exceptions; `process( )` catches `cx_root`. The error text is the text
  of every exception of the chain that has one (`get_text_own_by_x` of the exception class),
  each once, joined by `; `. **An exception names its field by a public attribute `FIELD`**:
  the first of the chain that has one with a value gives the error field (read dynamically,
  no API). The key `process( )` takes is stored under the name `KEY`; the handler adds
  others. An interface without a handler class is refused by `process( )` - nothing is stored.
  A handler class that cannot be created fails the message, it does not raise.
- **The handlers of the tests**: a class of a test include cannot be created by name, so
  `z2ui5_cl_ifm` has the private table `gt_double` (class name to handler instance), filled
  only by the test helper `lth_double`, its local friend. The registry and the creation of a
  handler look there first; outside of the tests it is empty.
- **The commit** is `z2ui5_cl_ifm_sys=>db_commit( )` (`COMMIT WORK`) - technical-api has
  `db_rollback`, not its counterpart. The tests that commit are `RISK LEVEL DANGEROUS` and
  remove what they stored (`lth_double=>clear`).
- **1.7** `log( )` takes the status (default `PROCESSED`, else `RECEIVED` or `FAILED`), the
  error and its field, a key (stored as `KEY`) and the partner; the interface has to be
  registered, a handler class it does not need. Its history entry is `LOGGED`, with the error
  as text. **The name `log` is the built-in function `log( )`**: abaplint's
  `method_overwrites_builtin` does not read `z2ui5_cl_ifm.clas.abap`, and inside that class the
  method is never called bare.
- **1.8 The lock** is the generic table lock `E_TABLE` of the standard (`ENQUEUE_E_TABLE`,
  `TABNAME` `Z2UI5_T_IFM_02`, `VARKEY` the message id, `_SCOPE` 1 so that it outlives the
  commits of the restart), set with the context method `lock_call_function` and released with
  `lock_delete` - no lock object of its own. Only the answer "locked by another user"
  (`FOREIGN_LOCK`, subrc 1) stops a restart; where there is no such module - ABAP Cloud, where
  `E_TABLE` is not released, and the transpiler - the restart runs unlocked, guarded only by
  the status check under it. **Not tested without a system**: that a second user is refused
  while the first restarts. A lock object of its own (an `ENQU` object) is the way to a lock
  on ABAP Cloud - an open point, not in the TODO.
- **1.8** The history entry `RESTARTED` is committed before the handler runs, so a handler
  that fails again does not roll it back. A message is checked (stored here, `FAILED`) before
  the lock and again under it. `restart( )` returns nothing; `restart_many( )` returns per id
  whether the message is `PROCESSED` now, its status, and why not (the text of the refusal, or
  the error it failed with again). The copy of the context class grew with the lock
  functions: the copies are excluded from `cyclic_oo`, `catch_and_raise`, `unreachable_code`
  and `unnecessary_continue` as well.
- **1.9** `change_payload( )` locks the message as `restart( )` does, writes the next version
  with the user and the time, moves the message's current version to it, adds the history
  entry `CHANGED` with the text `Version <n>`, commits, and returns the number of the new
  version. It does not process the message.
- **1.10** `search( )` reads the messages stored here only - the adapters join with 3.3. Its
  interface, status and key name are compared in upper case; a key value with `*` is a
  pattern, else compared as it is. Without `max_rows` it returns `c_max_rows` (100) rows. The
  offset is skipped in ABAP (the database reads offset + max_rows rows, see 1.3). `count( )`
  takes every field of the filter but the status and the paging, and returns a row for each
  of the three statuses, 0 included - the numbers the list chooses a status by. `read( )`
  returns `ty_s_detail`: the message, its keys, every content version (with the user and the
  time of it) and its history; the types `ty_s_count`, `ty_s_content` and `ty_s_detail` are
  added to `z2ui5_if_ifm_types` for it.
- **1.11** `delete_before( )` reads the ids of a package (`c_package_size`, 1000, or the
  optional `package_size`), deletes them from the four message tables and commits - package by
  package, until none is left. It returns the number deleted. The interface itself stays
  registered.
- **2.1** The list `z2ui5_cl_ifm_app`: a toolbar with the interface (a `ComboBox` of the
  registered interfaces), the dates from and to (`DatePicker`, `yyyyMMdd`, a day in the time
  zone of the user, turned into UTC with the context method `time_get_stampl_by_date_time`),
  the key name and value, and `Go`; under it the numbers per status as a `SegmentedButton`
  (`All (n)` and one item per status - choosing one searches); the table (status with its
  value state, interface, partner, time in the time zone of the user, error); `More` adds the
  next page of 50 (`c_page_size`) and shows while the last page was full. An error of an event
  (a date that is no date) is a message box. A press on a row opens the message (2.2; in 2.1 it
  was a message box, before the message app existed).
- **2.2** The message `z2ui5_cl_ifm_app_msg`, made by `factory( message_id )` and called with
  `nav_app_call( )`: an `ObjectHeader` (interface, direction, status with its value state,
  partner, time, id), the error as a `MessageStrip` with the field under it, the keys, the
  current content version in a read-only `TextArea`, and the history (time, user, action,
  text). The back button is `_event_nav_app_leave( )`. Back in the list (`check_on_nav_back`,
  an arm of its own before `check_on_navigated`) the filter is as it was and the first page is
  read again, so a status changed meanwhile shows. A message that cannot be read is an error
  box. **Indenting** is `z2ui5_cl_ifm_pretty` in `src/00` - a walk over the characters, no
  parser, since technical-api has none for this and the framework ships none: JSON by its
  brackets, commas and colons (strings kept), XML by its tags (an element with only text on
  one line); what does not come out even is shown as it is.
- **2.3** Correct and restart, in the footer of the message: `Edit` makes the content editable,
  `Save` stores it with `change_payload( )` as a new version (a toast names it; unchanged
  content stores nothing), `Cancel` puts back what was shown, `Process again` calls
  `restart( )` and shows `Processed` as a toast or the new error in a box. **What is edited is
  the content as shown - indented** - and that is what is saved: whitespace between the tokens
  of JSON, and between the elements of XML, is what changes. Which buttons show is decided in
  ABAP (`s_ui`, bound to `visible` and `editable`): only for a `FAILED` message stored here
  (`can_change`), and `Process again` not while the content is being edited. The core refuses
  anything else anyway (a refused event is an error box). **Tested in the app: only the failing
  outcome of `Process again`** - no handler class exists outside the test includes before the
  sample of 6.2, and the handlers of the core's tests cannot be created by name from here; the
  way to `PROCESSED` is tested in the core (1.8).
- **2.4** Restart many: the table of the list is a `MultiSelect`, the ticks are the row field
  `SELECTED`, bound; `Process again` in the header toolbar of the table hands the ticked
  `FAILED` rows to `restart_many( )` - a ticked row of another status is skipped and counted.
  Nothing ticked is a toast. The result dialog shows the numbers processed, failed again and
  skipped, and the messages that failed again with their error; it closes in the browser
  (`popup_close`, no roundtrip). The list is read again underneath, with the filter as it was
  and the ticks gone. As in 2.3, the app's tests reach only the outcome "failed again".

## Needed in technical-api

Calls the context class lacks, kept in `z2ui5_cl_ifm_sys` until technical-api has them. Each
is added there with the signature given, with its test, taken over with the script - and then
removed from `z2ui5_cl_ifm_sys`.

| Method of `z2ui5_cl_ifm_sys` | Signature in technical-api | What it does |
| --- | --- | --- |
| `db_commit` | `CLASS-METHODS db_commit.` in `zabaputil_cl_util_util_context`, section Database, next to `db_rollback` | Commits the database changes of the current LUW (`COMMIT WORK`). Its test: a row written, committed, then `db_rollback( )` - the row is still there |

## IDoc pilot

Pending on SAP. Use a disposable inbound message in a nonproductive client
with outbound connections disabled. Record WE02 number, message type, partner,
time and status 51. Verify absence without the display role, read-only details
with 03 and a rejected retry without 16. Correct the synthetic master data.
With 03 and 16 retry once. Compare status and document count with WE02,
check that a second retry is refused after successful posting and remove the
temporary role. In Cloud confirm that the stored-message list works alone.
