"! The processing of the messages of one interface - written by the developer
"! of that interface and registered with z2ui5_cl_ifm=>register( ).
INTERFACE z2ui5_if_ifm_handler PUBLIC.

  "! Processes one message. It ends normally when the message is processed,
  "! and raises when it is not: any exception, its text and the texts of its
  "! previous exceptions are the error the monitor shows. An exception with
  "! a public attribute FIELD names the field the error is about. What the
  "! handler wrote before it raised is rolled back; the handler itself never
  "! commits.
  "! @parameter message | the message: its content, and its keys and partner, to which
  "!                      the handler may add while it processes
  "! @raising   cx_static_check | the message is not processed
  METHODS process
    IMPORTING
      !message TYPE REF TO z2ui5_if_ifm_message
    RAISING
      cx_static_check.

ENDINTERFACE.
