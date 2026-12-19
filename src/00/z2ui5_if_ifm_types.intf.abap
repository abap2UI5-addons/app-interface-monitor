"! The types and values of the interface monitor - what the core, the
"! adapters and the app share. Every text is a string here; the tables
"! z2ui5_t_ifm_01 ... z2ui5_t_ifm_05 keep it in fields of their own length.
INTERFACE z2ui5_if_ifm_types PUBLIC.

  CONSTANTS:
    "! The status of a message: received, processed, failed.
    BEGIN OF cs_status,
      received  TYPE string VALUE `RECEIVED`,
      processed TYPE string VALUE `PROCESSED`,
      failed    TYPE string VALUE `FAILED`,
    END OF cs_status.

  CONSTANTS:
    "! The direction of an interface and its messages: into the system or out
    "! of it.
    BEGIN OF cs_direction,
      in  TYPE string VALUE `IN`,
      out TYPE string VALUE `OUT`,
    END OF cs_direction.

  CONSTANTS:
    "! Where a message is kept: stored by the monitor, or read by an adapter
    "! from the store of a technology (the source is then the adapter's name).
    BEGIN OF cs_source,
      stored TYPE string VALUE `STORED`,
    END OF cs_source.

  CONSTANTS:
    "! What happened to a message - the action of a history entry.
    BEGIN OF cs_action,
      received  TYPE string VALUE `RECEIVED`,
      processed TYPE string VALUE `PROCESSED`,
      failed    TYPE string VALUE `FAILED`,
      logged    TYPE string VALUE `LOGGED`,
      changed   TYPE string VALUE `CHANGED`,
      restarted TYPE string VALUE `RESTARTED`,
    END OF cs_action.

  TYPES:
    "! One message, as the list shows it.
    BEGIN OF ty_s_message,
      "! the id: a UUID of 32 characters when stored here, prefixed by the
      "! adapter when read by one
      id          TYPE string,
      interface   TYPE string,
      "! cs_direction
      direction   TYPE string,
      "! cs_status
      status      TYPE string,
      partner     TYPE string,
      "! when the message was received or logged, UTC
      timestamp   TYPE timestamp,
      "! the text of the last error, with the texts of its previous exceptions
      error       TYPE string,
      "! the field the last error is about, when the exception names one
      error_field TYPE string,
      "! cs_source-stored or the name of an adapter
      source      TYPE string,
    END OF ty_s_message.
  TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH DEFAULT KEY.

  TYPES:
    "! A business key of a message, to search by: order number, supplier.
    BEGIN OF ty_s_key,
      name  TYPE string,
      value TYPE string,
    END OF ty_s_key.
  TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH DEFAULT KEY.

  TYPES:
    "! An entry of the history of a message.
    BEGIN OF ty_s_history,
      timestamp TYPE timestamp,
      user      TYPE string,
      "! cs_action
      action    TYPE string,
      text      TYPE string,
    END OF ty_s_history.
  TYPES ty_t_history TYPE STANDARD TABLE OF ty_s_history WITH DEFAULT KEY.

  TYPES:
    "! What the list is filtered by. An initial field filters nothing.
    BEGIN OF ty_s_filter,
      interface TYPE string,
      "! cs_status
      status    TYPE string,
      "! received at or after, UTC
      from      TYPE timestamp,
      "! received at or before, UTC
      to        TYPE timestamp,
      key_name  TYPE string,
      key_value TYPE string,
      "! the maximum number of rows; 0 is the default of the search
      max_rows  TYPE i,
      "! the number of rows to skip, for paging
      offset    TYPE i,
    END OF ty_s_filter.

  TYPES:
    "! A registered interface.
    BEGIN OF ty_s_interface,
      name           TYPE string,
      "! cs_direction
      direction      TYPE string,
      "! the class that implements z2ui5_if_ifm_handler; empty for an
      "! interface whose messages are only logged
      handler        TYPE string,
      "! the user in charge, who is notified when a message fails
      responsible    TYPE string,
      "! the days a message is kept; 0 keeps it
      retention_days TYPE i,
      "! the authorization group; empty is open to everyone who may start the app
      auth_group     TYPE string,
      description    TYPE string,
    END OF ty_s_interface.
  TYPES ty_t_interface TYPE STANDARD TABLE OF ty_s_interface WITH DEFAULT KEY.

  TYPES:
    "! What the restart of one message of many came to.
    BEGIN OF ty_s_restart,
      id        TYPE string,
      "! abap_true when the message is processed now
      processed TYPE abap_bool,
      "! the status of the message after the restart; empty when there is no such message
      status    TYPE string,
      "! why it was not restarted, or the error it failed with again
      error     TYPE string,
    END OF ty_s_restart.
  TYPES ty_t_restart TYPE STANDARD TABLE OF ty_s_restart WITH DEFAULT KEY.

  TYPES:
    "! The number of messages of a status.
    BEGIN OF ty_s_count,
      "! cs_status
      status TYPE string,
      count  TYPE i,
    END OF ty_s_count.
  TYPES ty_t_count TYPE STANDARD TABLE OF ty_s_count WITH DEFAULT KEY.

  TYPES:
    "! A version of the content of a message: the first as received, each
    "! further one a correction.
    BEGIN OF ty_s_content,
      version   TYPE i,
      payload   TYPE string,
      "! who wrote the version
      user      TYPE string,
      timestamp TYPE timestamp,
    END OF ty_s_content.
  TYPES ty_t_content TYPE STANDARD TABLE OF ty_s_content WITH DEFAULT KEY.

  TYPES:
    "! A message with everything that belongs to it.
    BEGIN OF ty_s_detail,
      message   TYPE ty_s_message,
      t_key     TYPE ty_t_key,
      "! every version, the current one last
      t_content TYPE ty_t_content,
      "! oldest first
      t_history TYPE ty_t_history,
    END OF ty_s_detail.

ENDINTERFACE.
