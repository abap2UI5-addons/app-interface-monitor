# TODO

The tasks this repository is built by, in their order. [README.md](README.md) says what the
result is; this file says how to get there. It is written so that it can be worked through
without further questions.

## How to work with this list

- **One task, one pull request.** Tick the task in the same change.
- **In the order given.** A task may rely on everything above it.
- **Everything is in English**: code, comments, commit messages, documentation.
- **A task is done when its "Done when" holds and `npm test` is green.** Say which checks ran.
  What runs without an SAP system proves that the code parses, lints and runs under the
  transpiler - not that a system activates it. Never write that something was tested on a system
  when it was not.
- **Where a task leaves a choice open**, take the simplest that meets "Done when" and write the
  decision into `AGENTS.md`.
- **Names are fixed here**, see "Names". Do not invent others.
- **Do not widen the scope.** What README lists under "Not in scope" stays out.

## Names

| Object | Name |
| --- | --- |
| Classes | `z2ui5_cl_ifm_*` |
| Interfaces | `z2ui5_if_ifm_*` |
| Exception | `z2ui5_cx_ifm_error` |
| Tables | `z2ui5_t_ifm_01` ... `z2ui5_t_ifm_05` |
| Packages | `src/00` core, `src/01` adapters, `src/02` app |

A class name has at most 30 characters, a table name at most 16.

## Rules that hold for every task

1. `main` is Standard ABAP from 7.50 on and ABAP Cloud; the branch `702` is generated. Never
   commit to `702`, never commit downported source to `main`.
2. Never `RETURNING` together with `EXPORTING` or `CHANGING` in one method.
3. **No SAP API in the classes.** Everything system-specific goes through
   `z2ui5_cl_ifm_context`, the copy of the context class of abap-util/technical-api. A method it
   lacks is added in technical-api first, with its test there, and then taken over. Until
   then it is a method of the one class `z2ui5_cl_ifm_sys`, listed in `AGENTS.md` under
   "Needed in technical-api" (the commit of 1.6 is the first).
4. **All SQL is in `z2ui5_cl_ifm_db`**, nowhere else.
5. **`src/00` and `src/01` name no class of abap2UI5.** A lint rule or a test checks it.
6. String literals use backticks; `xsdbool( )`; `NEW #( )`.
7. Every public method has ABAP Doc and a unit test.

## 0 - The repository

- [x] **0.1 Build setup.** Take the setup of
  [abap2UI5-addons/app-pdf-forms](https://github.com/abap2UI5-addons/app-pdf-forms) as the
  template: `package.json`, `abaplint.jsonc`, `.github/abaplint/abap_cloud.jsonc`,
  `.github/abaplint/abap_702.jsonc`, `abap2ui5lint.jsonc`, `scripts/downport.mjs`,
  `scripts/unit.mjs`, `scripts/upstream.mjs`, `.github/upstream.json`, `.nvmrc`, `.gitignore`,
  `.gitattributes`, `.abapgit.xml`. Leave out what belongs to that editor alone: `web/`,
  custom-controls, abap-pdf. Pin abap2UI5 to a commit in `.github/upstream.json`.
  *Done when:* `npm ci && npm test` runs on an empty `src/` with one placeholder class and is
  green.
- [x] **0.2 Packages.** `src/package.devc.xml` and the sub-packages `src/00`, `src/01`,
  `src/02`, each with its `package.devc.xml`, folder logic `PREFIX`.
  *Done when:* abaplint reports no issue on the package files.
- [x] **0.3 Workflows.** `ci.yaml` (lint at 7.50, as ABAP Cloud, the 7.02 downport of a copy, the
  abap2UI5 linter, the unit tests) on every pull request and push to `main`; `downport.yaml`
  pushes the downport to the branch `702` on every push to `main`, and runs it without the push
  on every pull request. Every action pinned to a commit sha with the tag as a comment.
  *Done when:* both workflows are green on a pull request.
- [x] **0.4 The context class.** Take over `z2ui5_cl_ifm_context` and `z2ui5_cx_ifm_error` as
  copies of `zabaputil_cl_util_util_context` and `zabaputil_cx_util_util_error` of
  abap-util/technical-api, trimmed to the methods the classes here name. Template for the
  mechanism: `.github/scripts/vendor-context.mjs`, `.github/abap-util.json` and the workflow
  `sync` of [abap-util/abap-pdf](https://github.com/abap-util/abap-pdf). The copies are never
  edited here.
  *Done when:* the script reproduces the copies from a technical-api checkout, and the sync
  check fails for a change made only here.
- [x] **0.5 `LICENSES-THIRD-PARTY.txt`.** The notice and licence of technical-api for the copies.
  Whatever is taken over later is added there in the same change.
- [x] **0.6 `AGENTS.md` and `CLAUDE.md`.** `AGENTS.md` is the single source of truth: what the
  repository is, the packages, the rules above, build and verify, the decisions taken.
  `CLAUDE.md` only points to it.

## 1 - The core (`src/00`)

- [x] **1.1 Types and exception.** The exception is the copy `z2ui5_cx_ifm_error` of 0.4 - a
  `cx_no_check`, so it stands in no `RAISING` clause (before 7.55 only `cx_static_check` and
  `cx_dynamic_check` may); a method says in its ABAP Doc what it raises. `z2ui5_if_ifm_types`: the status values (`RECEIVED`,
  `PROCESSED`, `FAILED`), the direction (`IN`, `OUT`), `ty_s_message` / `ty_t_message` (id,
  interface, direction, status, partner, timestamp, last error, the field the error is about,
  source: stored here or read by an adapter), `ty_s_key` / `ty_t_key` (name, value),
  `ty_s_history` / `ty_t_history` (timestamp, user, action, text), `ty_s_filter` (interface,
  status, from, to, key name and value, maximum number of rows, offset), `ty_s_interface` (name,
  direction, handler class, person in charge, retention days, authorization group, description).
- [x] **1.2 Tables.**

  | Table | Key | Contents |
  | --- | --- | --- |
  | `z2ui5_t_ifm_01` | interface | The registered interfaces (`ty_s_interface`) |
  | `z2ui5_t_ifm_02` | message id | The message: interface, direction, status, partner, timestamp, last error, error field, number of the current content version |
  | `z2ui5_t_ifm_03` | message id, key name | The business keys |
  | `z2ui5_t_ifm_04` | message id, version | The content as a string, the user and time of the version |
  | `z2ui5_t_ifm_05` | message id, counter | The history |

  Client-dependent, delivery class A. An index on `z2ui5_t_ifm_02` by interface, status and
  timestamp, one on `z2ui5_t_ifm_03` by key name and value.
  *Done when:* the tables exist in the database of the transpiler and a test inserts and reads
  a row of each. The test is the test include of `z2ui5_cl_ifm_db`, which starts here with the
  row types (rule 4: all SQL there).
- [x] **1.3 `z2ui5_cl_ifm_db`.** Every read and write of the five tables. No logic.
- [x] **1.4 The registry.** `z2ui5_cl_ifm=>register( interface )` writes or updates an interface,
  `=>get_interface( name )` reads it and raises for an unknown one, `=>get_interfaces( )` lists
  them. The handler class is checked to implement `z2ui5_if_ifm_handler` - by name (context
  `rtti_check_class_impl_intf`): the interface itself only comes with 1.6, so the accepted
  handler class is tested there, with the test handlers.
- [x] **1.5 The message.** `z2ui5_if_ifm_message` and its class `z2ui5_cl_ifm_message`: `id( )`,
  `interface( )`, `payload( )`, `add_key( name value )`, `set_partner( )`, `keys( )`,
  `history( )`. The handler gets this object and may add keys while it processes.
- [x] **1.6 `z2ui5_if_ifm_handler` and `z2ui5_cl_ifm=>process( )`.** Importing `interface`,
  `payload`, optional `key` and `partner`; returning the message id.
  1. Store the message with status `RECEIVED` and commit.
  2. Create the handler of the interface and call `process( )`.
  3. No exception: status `PROCESSED`, history, commit.
  4. An exception: roll back what the handler did, then status `FAILED` with the text of the
     exception and of its previous ones, the error field if the exception names one, history,
     commit.

  `process( )` commits: it is called at the entry of an inbound call, with nothing open in the
  caller's LUW. Say so in the ABAP Doc.
  *Done when:* tests show a processed message, a failed one with its text, and that what the
  handler wrote before it raised is gone while the message is kept.
- [x] **1.7 `z2ui5_cl_ifm=>log( )`.** For outbound messages and for callers inside a business
  transaction: stores a message with a given status and error, without calling a handler and
  **without commit** - it is written with the caller's commit. `log` is also a built-in
  function; abaplint's `method_overwrites_builtin` does not read `z2ui5_cl_ifm`.
- [x] **1.8 `z2ui5_cl_ifm=>restart( message_id )`.** Only a `FAILED` message; lock the message
  (context `lock_call_function` - `lock_set` answers only true or false and cannot tell "locked
  by another user" from "no such lock module"; the module is the generic `ENQUEUE_E_TABLE`,
  there is no lock object of this repository), read the current content version, run steps 2
  to 4 of 1.6, history entry `restarted by`, committed before the handler runs. A locked message raises. `restart_many( t_message_id )` returns per
  message whether it worked.
  *Done when:* a test restarts a failed message to processed, and a second restart of the same
  message raises.
- [x] **1.9 `z2ui5_cl_ifm=>change_payload( message_id payload )`.** Only a `FAILED` message. The
  new content is a new version in `z2ui5_t_ifm_04`; the old ones stay. History entry
  `changed by`.
- [x] **1.10 `z2ui5_cl_ifm=>search( filter )` and `=>read( message_id )`.** `search` returns
  `ty_t_message`, newest first, by every field of the filter, with maximum number of rows and
  offset; `count( filter )` returns the number per status. `read` returns the message with its
  keys, content versions and history.
- [x] **1.11 `z2ui5_cl_ifm=>delete_before( interface timestamp )`.** Deletes the messages of an
  interface older than the timestamp from all five tables, in packages, and returns their
  number.

## 2 - The app (`src/02`)

The rules for an abap2UI5 app are the framework's guide,
[building-apps.md](https://github.com/abap2UI5/abap2UI5/blob/main/docs/agents/building-apps.md).
Views are built with `z2ui5_cl_ui5_view_builder`. PUBLIC is bound data only.

- [x] **2.1 The list: `z2ui5_cl_ifm_app`.** A filter bar (interface, status, from, to, key name
  and value), the number of messages per status as tiles or a segmented button, a table of the
  messages (status, interface, partner, time, error), paging with `More`. A click on a row
  opens the message.
  *Done when:* unit tests drive the app through the events filter, more and select; the
  abap2UI5 linter is green.
- [x] **2.2 The message: `z2ui5_cl_ifm_app_msg`.** Header (status, interface, partner, time), the
  error with its field, the keys, the content - indented when it is JSON or XML - and the
  history. Navigation back to the list keeps the filter.
- [x] **2.3 Correct and restart.** In the message: `Edit` makes the content editable, `Save`
  calls `change_payload( )`, `Process again` calls `restart( )` and shows the new status or the
  new error. Both only for a `FAILED` message that is stored here.
- [x] **2.4 Restart many.** Multi-select in the list, `Process again` for the selected failed
  messages, a result dialog: so many processed, so many failed again.
- [ ] **2.5 The interfaces: `z2ui5_cl_ifm_app_cfg`.** List, create, change and delete the
  entries of the registry.
- [ ] **2.6 Entry in README.** How the app is started, with a screenshot of the list and of a
  message.

## 3 - The IDoc adapter (`src/01`)

- [ ] **3.1 `z2ui5_if_ifm_adapter` and the adapter registry.** The interface as README shows it
  (`restart` declares no `RAISING`: `z2ui5_cx_ifm_error` is a `cx_no_check`, see 1.1), plus
  `name( )`. `z2ui5_cl_ifm=>get_adapters( )` returns the active adapters; which are active
  is a constant list in one method for now.
- [ ] **3.2 `z2ui5_cl_ifm_adp_idoc`.** `read_messages( filter )` reads IDocs with the context
  methods `idoc_search` and `idoc_get_status` and maps them to `ty_s_message`: the IDoc number
  as message id with a prefix that names the adapter, message type as interface, partner,
  creation time, the last status text as error. The IDoc statuses map to the three status
  values; the mapping is one method with a test per group (in error, processed, waiting).
  `restart( )` calls the context method `idoc_reprocess`.
- [ ] **3.3 The list shows both.** `search( )` merges what is stored here with what the adapters
  return, newest first, within the row limit. A message of an adapter is marked as such; its
  content is read-only, `Process again` calls the adapter.
- [ ] **3.4 ABAP Cloud.** On ABAP Cloud the adapter returns nothing and raises nothing. A test
  with a context double shows it.
- [ ] **3.5 System test.** The steps to check the adapter on a system - an IDoc in error, shown
  in the list, restarted - are written into `AGENTS.md`. Mark there whether they were carried
  out.

## 4 - Notify, authorize, clean up

- [ ] **4.1 Notify.** When a message turns `FAILED` and its interface has a person in charge, a
  mail goes out (context `mail_send`): interface, time, error, keys. Not again when a restart
  fails with the same error. A failure of the mail never fails the message.
- [ ] **4.2 Authorize.** One method `z2ui5_cl_ifm_auth=>check( interface activity )` with the
  activities display, change, restart, configure, built on the context method `auth_check`
  and the authorization group of the interface. `search`, `read`, `change_payload`, `restart`
  and the registry call it; `search` filters out what the user may not see. An interface
  without a group is open to everyone who may start the app.
- [ ] **4.3 Clean up.** `z2ui5_cl_ifm=>cleanup( )` calls `delete_before( )` for every interface
  with its retention days. README says how it is scheduled on Standard ABAP and on ABAP Cloud.

## 5 - Further adapters, each a task of its own

- [ ] **5.1 `z2ui5_cl_ifm_adp_qrfc`** - qRFC queues (`qrfc_in_get_overview`,
  `qrfc_out_get_overview`, `qrfc_in_restart`).
- [ ] **5.2 `z2ui5_cl_ifm_adp_trfc`** - tRFC calls in error (`trfc_search`).
- [ ] **5.3 `z2ui5_cl_ifm_adp_job`** - background jobs that were cancelled (`job_search`,
  `job_get_log`).
- [ ] **5.4 `z2ui5_cl_ifm_adp_bal`** - application log entries with errors (`bal_search`,
  `bal_read`).

Each as 3.2 to 3.5: mapping with tests, read-only content, nothing on ABAP Cloud, the steps of a
system test.

## 6 - Documentation

- [ ] **6.1 README.** Replace the plan by the documentation of what exists: what it is, how to
  install, how to connect an interface (handler, `process( )`, `log( )`), the app, the adapters,
  what runs where.
- [ ] **6.2 A sample interface.** `z2ui5_cl_ifm_sample`: a handler that fails for one input and
  works for another, and a method that sends both - to try the app without an interface of
  one's own.
