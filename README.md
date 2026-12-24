# app-interface-monitor

**[Open the browser demo](https://abap2ui5-addons.github.io/app-interface-monitor/)** · No SAP login required.

Open the failed **WEB_ORDERS** message, choose **Edit**, change customer `9999` to `1000`, then choose **Save** and **Process again**. The sample handler checks the customer locally. No order is sent.

Use sample data only. Reload the page to reset the demo. [How the demo works](web/README.md)

Monitor, fix and restart interface messages in SAP – one place for IDocs, REST, RFC and more.

> **Status: in development.** The core and [the app](#the-app) are built: the list, the
> message, correct and restart. An experimental inbound IDoc adapter is available.
> Notifications, general interface authorisations and automated cleanup are pending. This file still says what the project is going to be; [TODO.md](TODO.md) is the list of
> tasks it is built by, in their order, and ticks what is done.

## Interface configuration

Use **Configure interfaces** or start `?app_start=z2ui5_cl_ifm_app_cfg`.
The existing Z2UI5_IFM check requires ZIFMSRC CONFIG and ACTVT 02 on every
roundtrip. Only grant it to administrators who may choose handler classes.
Create a named inbound or outbound interface, optionally select a handler
implementing `z2ui5_if_ifm_handler` and save. Select a row to edit it.
Names are fixed. Delete requires confirmation and refuses entries with
messages. Retention and responsible user are metadata for future jobs.

## Inbound IDocs (experimental)

Standard ABAP only. Enable only in an isolated test client. The adapter checks
customer object `Z2UI5_IFM`, field `ZIFMSRC` value `IDOC`, with `ACTVT` 03
for display and additionally 16 for retry. Define this object and field in the
test system if required. The role covers all inbound partners. Do not assign
it where partner-specific restrictions are needed. Cloud and systems without
EDIDC skip the source. IDoc content cannot be edited in this app.

The list considers the newest 200 inbound records for the selected message
type before filtering by time and status. Business key filters use only stored
messages. Status 53 means processed, 51/56/60/61/63/65 indicate failure and
others appear as received. Compare times with WE02 using a test user in the
system time zone. Reprocessing can post real documents. Follow the
[system test](AGENTS.md#idoc-pilot) with synthetic data before use.

## The problem

Every interface technology of an SAP system has a monitor of its own: IDocs, web services, OData,
RFC queues, background jobs. Interfaces written by hand - a REST call, a file upload - often have
none: the error ends in a log nobody reads, and the department notices when an order is missing.

## What it does

One list for every message that enters or leaves the system, and three things to do with it:

- **Log**: every message is stored with its time, interface, partner, content and status
  (received, processed, failed).
- **Show the error as it is meant**: `Material 4711 does not exist in plant 1000`, with the field
  it is about - not a dump.
- **Correct and restart**: change the wrong value in the message, or create the missing master
  record, and process the message again. One message or many at once.

Around that:

- **Search** by business keys (order number, supplier), not only by a technical message id.
- **Notify**: a mail to the person in charge when a message fails, set per interface.
- **Authorize**: purchasing sees the purchasing interfaces and corrects only those.
- **Clean up**: messages are deleted after a retention time, set per interface.

## The app

Start `z2ui5_cl_ifm_app` like any abap2UI5 app: its name on the abap2UI5 start page, or
`.../sap/bc/z2ui5?app_start=z2ui5_cl_ifm_app`. The list filters by interface, time and business
key and counts the messages per status; a row opens the message - the error with the field it is
about, the keys and the content - where `Edit` corrects it and `Process again` restarts it.
Several failed messages are restarted at once from the list.

[![The list of the messages with their status, interface, partner and error, and a failed message opened: the error "Material 4703 does not exist in plant 1000" with its field MATERIAL, its key and its JSON content, with Edit and Process again](docs/readme/app.webp)](docs/readme/app.webp)

Taken on the transpiled runtime of abap2UI5 (no SAP system) with made-up messages of four
interfaces.

## An example

1. A web shop sends an order as JSON to a REST service.
2. The service hands the message to the monitor. The monitor stores it and calls the processing.
3. The processing fails: the customer number is unknown. The monitor catches the error and sets
   the message to failed.
4. The clerk gets a mail, opens the message, corrects the customer number and chooses
   *Process again*.
5. The order is created, the message is processed, and the correction is on record with name and
   time.

## How it is built

### The core knows no technology

Two interfaces, and everything else hangs on them:

```abap
" the processing of one interface - written by the developer of that interface
INTERFACE z2ui5_if_ifm_handler.
  METHODS process
    IMPORTING message TYPE REF TO z2ui5_if_ifm_message
    RAISING   cx_static_check.
ENDINTERFACE.

" a technology that has messages of its own - written once per technology
INTERFACE z2ui5_if_ifm_adapter.
  METHODS read_messages
    IMPORTING filter        TYPE z2ui5_if_ifm_types=>ty_s_filter
    RETURNING VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_message.
  METHODS restart
    IMPORTING message_id TYPE string.
ENDINTERFACE.
```

`z2ui5_cx_ifm_error` - the exception of technical-api, a `cx_no_check` - is raised without
being declared: before 7.55 only subclasses of `cx_static_check` and `cx_dynamic_check` can
stand in a `RAISING` clause.

For the developer of an interface it is one call instead of calling the processing directly:

```abap
z2ui5_cl_ifm=>process( interface = `WEBSHOP_ORDER`
                       key       = lv_order_id
                       payload   = lv_json ).
```

The monitor stores the message in a LUW of its own, so that it is there whatever the processing
rolls back; then it calls the handler, catches what it raises and writes the status.

### Active and passive

Not every technology can be reached to the same depth:

| | Examples | What the monitor can do |
| --- | --- | --- |
| **Active** - the message runs through the monitor | REST services, RFC function modules and file interfaces of one's own, outbound HTTP calls | Everything: store, show the error, correct the content, process again |
| **Passive** - the monitor reads the log SAP already writes | IDocs, tRFC and qRFC queues, background jobs, the application log, web services, the OData error log | Show, search, notify, restart by the standard function. The content is not corrected here |

- **Active** works wherever the code is one's own.
- **Passive** is the way for the technologies of the standard: an IDoc has its own store and its
  own status, and the adapter only reads them into the same list.
- **Out of reach**: what is standard and writes no log - a foreign system calling a standard BAPI
  directly by RFC. The monitor sees it only with a function module of one's own in front of it.

### Where the system access comes from

The classes name no SAP API. Everything system-specific goes through a copy of the context class
of [abap-util/technical-api](https://github.com/abap-util/technical-api), trimmed to what is
needed. What the adapters need is largely there already: `idoc_search`, `idoc_get_status`,
`idoc_reprocess`, `trfc_search`, `qrfc_in_get_overview`, `qrfc_in_restart`, `job_search`,
`job_get_log`, `bal_search`, `bal_read`, `mail_send`, `auth_check`, `lock_set`. A method that is
missing is added there, with its test there.

### The user interface

An [abap2UI5](https://github.com/abap2UI5/abap2UI5) app: the list with its filters, the message
with its content and its history, the dialog to correct and restart. abap2UI5 is a prerequisite
of this repository.

### In the repository

| Package | Contents | Names abap2UI5 |
| --- | --- | --- |
| `src/00` | The core: message store, status, error handling, restart, the two interfaces, the registry of interfaces | no |
| `src/01` | The adapters, one class per technology | no |
| `src/02` | The app | yes |

The core and the adapters name no class of abap2UI5, so that they can be taken out into a
repository of their own if logging is wanted on a system without the user interface.

### Releases

`main` runs on ABAP Cloud and on Standard ABAP from 7.50 on, the branch
`702` is generated from it. The active way runs everywhere. The passive adapters read what only
Standard ABAP has; on ABAP Cloud they return nothing.

### Checked without an SAP system

abaplint at 7.50, as ABAP Cloud and downported to 7.02; the ABAP Unit tests under the transpiler,
the tables in its database. What that does not prove - that a system activates the objects, that
an IDoc is really restarted - is tested on a system and said so.

## The tables

| Table | Contents |
| --- | --- |
| Interface | One row per registered interface: name, direction, handler class, person in charge, retention time, authorization group |
| Message | One row per message: id, interface, status, partner, time, last error |
| Key | The business keys of a message, to search by |
| Content | The payload of a message, and every corrected version of it |
| History | What happened to a message: received, failed, changed by, restarted by, processed |

## Not in scope

- **Mapping and checks by customizing.** They multiply the size of the project and are better
  kept in ABAP code - in the handler.
- **Transport of messages**: this is no middleware. It sends and receives nothing itself.
- **Monitoring of availability and response times** of services.

## Steps

1. **Core and active way**: tables, `process( )`, status, history, restart - with unit tests. No
   user interface yet.
2. **The app**: list, search, message with content and history, correct and restart, restart of
   many.
3. **IDoc adapter**: the first passive one - IDocs are the bulk at most customers.
4. **Notify, authorize, clean up.**
5. **Further adapters**, by demand: tRFC and qRFC, background jobs, application log, web services,
   OData error log.

## Open questions

- **Content and data protection**: messages contain personal data. Who may read the content, is
  it masked in the list, and what is the shortest retention time that still helps?
- **Size**: is a large payload stored compressed, and is there a limit above which only its
  beginning is kept?
- **Processing twice**: a restart must not post a document a second time. Lock per message, and
  what does the handler have to guarantee?
- **Asynchronous processing**: does `process( )` only run in the caller's work process, or can the
  monitor also process in the background and retry by itself?
- **Passive adapters on ABAP Cloud**: left out of the package there, or kept and empty?

## License

MIT - see [LICENSE](LICENSE).
