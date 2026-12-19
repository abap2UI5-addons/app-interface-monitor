"! Every read and write of the tables z2ui5_t_ifm_01 ... z2ui5_t_ifm_05 -
"! the one class with SQL (AGENTS.md, rule 4). No logic: what is read and
"! written is decided by the callers, and nothing here commits.
CLASS z2ui5_cl_ifm_db DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! A row of the registered interfaces.
    TYPES ty_s_interface TYPE z2ui5_t_ifm_01.
    "! The rows of the registered interfaces.
    TYPES ty_t_interface TYPE STANDARD TABLE OF ty_s_interface WITH DEFAULT KEY.
    "! A row of the messages.
    TYPES ty_s_message TYPE z2ui5_t_ifm_02.
    "! The rows of the messages.
    TYPES ty_t_message TYPE STANDARD TABLE OF ty_s_message WITH DEFAULT KEY.
    "! A row of the business keys.
    TYPES ty_s_key TYPE z2ui5_t_ifm_03.
    "! The rows of the business keys.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH DEFAULT KEY.
    "! A row of the content versions.
    TYPES ty_s_content TYPE z2ui5_t_ifm_04.
    "! The rows of the content versions.
    TYPES ty_t_content TYPE STANDARD TABLE OF ty_s_content WITH DEFAULT KEY.
    "! A row of the history.
    TYPES ty_s_history TYPE z2ui5_t_ifm_05.
    "! The rows of the history.
    TYPES ty_t_history TYPE STANDARD TABLE OF ty_s_history WITH DEFAULT KEY.

    "! The id of a message.
    TYPES ty_id TYPE z2ui5_t_ifm_02-id.
    "! Ids of messages.
    TYPES ty_t_id TYPE STANDARD TABLE OF ty_id WITH DEFAULT KEY.
    "! Message ids to select.
    TYPES ty_r_id TYPE RANGE OF z2ui5_t_ifm_02-id.
    "! Interfaces to select.
    TYPES ty_r_interface TYPE RANGE OF z2ui5_t_ifm_02-interface.
    "! Status values to select.
    TYPES ty_r_status TYPE RANGE OF z2ui5_t_ifm_02-status.
    "! Times to select.
    TYPES ty_r_timestamp TYPE RANGE OF z2ui5_t_ifm_02-timestamp.
    "! Names of business keys to select.
    TYPES ty_r_key_name TYPE RANGE OF z2ui5_t_ifm_03-name.
    "! Values of business keys to select.
    TYPES ty_r_key_value TYPE RANGE OF z2ui5_t_ifm_03-value.

    TYPES:
      "! The number of messages of a status.
      BEGIN OF ty_s_count,
        status TYPE z2ui5_t_ifm_02-status,
        number TYPE i,
      END OF ty_s_count.
    "! The number of messages per status.
    TYPES ty_t_count TYPE STANDARD TABLE OF ty_s_count WITH DEFAULT KEY.

    TYPES:
      "! What messages are selected by: every range that is empty selects all.
      BEGIN OF ty_s_where,
        t_id        TYPE ty_r_id,
        t_interface TYPE ty_r_interface,
        t_status    TYPE ty_r_status,
        t_timestamp TYPE ty_r_timestamp,
      END OF ty_s_where.

    "! Writes an interface - inserted when new, else changed.
    "! @parameter row | the interface
    CLASS-METHODS interface_save
      IMPORTING
        !row TYPE ty_s_interface.

    "! Reads an interface.
    "! @parameter name   | the name of the interface
    "! @parameter result | the interface; initial when there is none of that name
    CLASS-METHODS interface_read
      IMPORTING
        !name         TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_interface.

    "! Reads every interface, by name.
    "! @parameter result | the interfaces
    CLASS-METHODS interface_read_all
      RETURNING
        VALUE(result) TYPE ty_t_interface.

    "! Deletes an interface - not its messages.
    "! @parameter name | the name of the interface
    CLASS-METHODS interface_delete
      IMPORTING
        !name TYPE clike.

    "! Inserts a message.
    "! @parameter row | the message
    CLASS-METHODS message_insert
      IMPORTING
        !row TYPE ty_s_message.

    "! Changes a message.
    "! @parameter row | the message, found by its id
    CLASS-METHODS message_update
      IMPORTING
        !row TYPE ty_s_message.

    "! Reads a message.
    "! @parameter id     | the id of the message
    "! @parameter result | the message; initial when there is none of that id
    CLASS-METHODS message_read
      IMPORTING
        !id           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_message.

    "! Reads messages, newest first.
    "! @parameter where    | the ranges the messages are selected by
    "! @parameter max_rows | the maximum number of rows; 0 reads all
    "! @parameter result   | the messages, by time and id descending
    CLASS-METHODS message_search
      IMPORTING
        !where        TYPE ty_s_where
        max_rows      TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE ty_t_message.

    "! Counts messages per status.
    "! @parameter where  | the ranges the messages are selected by
    "! @parameter result | a row per status that has messages, by status
    CLASS-METHODS message_count
      IMPORTING
        !where        TYPE ty_s_where
      RETURNING
        VALUE(result) TYPE ty_t_count.

    "! Reads the ids of the messages of an interface older than a time.
    "! @parameter interface | the interface
    "! @parameter timestamp | the time; messages before it are read
    "! @parameter max_rows  | the maximum number of ids; 0 reads all
    "! @parameter result    | the ids, ascending
    CLASS-METHODS message_ids_before
      IMPORTING
        !interface    TYPE clike
        !timestamp    TYPE timestamp
        max_rows      TYPE i DEFAULT 0
      RETURNING
        VALUE(result) TYPE ty_t_id.

    "! Deletes messages with their keys, content versions and history.
    "! @parameter t_id | the ids of the messages; an empty range deletes nothing
    CLASS-METHODS message_delete
      IMPORTING
        t_id TYPE ty_r_id.

    "! Replaces the business keys of a message.
    "! @parameter id     | the id of the message
    "! @parameter t_key  | the keys; their id is set to the id given
    CLASS-METHODS key_save
      IMPORTING
        !id   TYPE clike
        t_key TYPE ty_t_key.

    "! Reads the business keys of a message.
    "! @parameter id     | the id of the message
    "! @parameter result | the keys, by name
    CLASS-METHODS key_read
      IMPORTING
        !id           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_key.

    "! Reads the ids of the messages that have a business key.
    "! @parameter t_name  | the names of the key
    "! @parameter t_value | the values of the key
    "! @parameter result  | the ids, ascending, each once
    CLASS-METHODS key_ids
      IMPORTING
        t_name        TYPE ty_r_key_name
        t_value       TYPE ty_r_key_value
      RETURNING
        VALUE(result) TYPE ty_t_id.

    "! Inserts a content version of a message.
    "! @parameter row | the content version
    CLASS-METHODS content_insert
      IMPORTING
        !row TYPE ty_s_content.

    "! Reads a content version of a message.
    "! @parameter id      | the id of the message
    "! @parameter version | the version
    "! @parameter result  | the content version; initial when there is none
    CLASS-METHODS content_read
      IMPORTING
        !id           TYPE clike
        !version      TYPE i
      RETURNING
        VALUE(result) TYPE ty_s_content.

    "! Reads every content version of a message.
    "! @parameter id     | the id of the message
    "! @parameter result | the content versions, by version
    CLASS-METHODS content_read_all
      IMPORTING
        !id           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_content.

    "! Inserts an entry of the history of a message.
    "! @parameter row | the entry
    CLASS-METHODS history_insert
      IMPORTING
        !row TYPE ty_s_history.

    "! Reads the history of a message.
    "! @parameter id     | the id of the message
    "! @parameter result | the entries, by counter
    CLASS-METHODS history_read
      IMPORTING
        !id           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_history.

    "! The highest counter of the history of a message.
    "! @parameter id     | the id of the message
    "! @parameter result | the counter; 0 when the message has no history
    CLASS-METHODS history_max_counter
      IMPORTING
        !id           TYPE clike
      RETURNING
        VALUE(result) TYPE i.

ENDCLASS.


CLASS z2ui5_cl_ifm_db IMPLEMENTATION.

  METHOD interface_save.
    MODIFY z2ui5_t_ifm_01 FROM row.
  ENDMETHOD.

  METHOD interface_read.
    DATA temp5 TYPE string.
    temp5 = name.
    SELECT SINGLE * FROM z2ui5_t_ifm_01 INTO result
      WHERE name = temp5.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.
  ENDMETHOD.

  METHOD interface_read_all.
    SELECT * FROM z2ui5_t_ifm_01 INTO TABLE result
      ORDER BY name.
  ENDMETHOD.

  METHOD interface_delete.
    DATA temp71 TYPE string.
    temp71 = name.
    DELETE FROM z2ui5_t_ifm_01 WHERE name = temp71.
  ENDMETHOD.

  METHOD message_insert.
    INSERT z2ui5_t_ifm_02 FROM row.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Message { row-id } exists already|.
    ENDIF.
  ENDMETHOD.

  METHOD message_update.
    UPDATE z2ui5_t_ifm_02 FROM row.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Message { row-id } does not exist|.
    ENDIF.
  ENDMETHOD.

  METHOD message_read.
    DATA temp6 TYPE string.
    temp6 = id.
    SELECT SINGLE * FROM z2ui5_t_ifm_02 INTO result
      WHERE id = temp6.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.
  ENDMETHOD.

  METHOD message_search.
    SELECT * FROM z2ui5_t_ifm_02 UP TO max_rows ROWS INTO TABLE result
      WHERE id        IN where-t_id
        AND interface IN where-t_interface
        AND status    IN where-t_status
        AND timestamp IN where-t_timestamp
      ORDER BY timestamp DESCENDING id DESCENDING.
  ENDMETHOD.

  METHOD message_count.
    SELECT status COUNT( * ) AS number FROM z2ui5_t_ifm_02 INTO CORRESPONDING FIELDS OF TABLE result
      WHERE id        IN where-t_id
        AND interface IN where-t_interface
        AND status    IN where-t_status
        AND timestamp IN where-t_timestamp
      GROUP BY status
      ORDER BY status.
  ENDMETHOD.

  METHOD message_ids_before.
    DATA temp7 LIKE timestamp.
    temp7 = timestamp.
    DATA temp1 TYPE string.
    temp1 = interface.
    SELECT id FROM z2ui5_t_ifm_02 UP TO max_rows ROWS INTO TABLE result
      WHERE interface = temp1
        AND timestamp < temp7
      ORDER BY id.
  ENDMETHOD.

  METHOD message_delete.
    IF t_id IS INITIAL.
      RETURN.
    ENDIF.
    DELETE FROM z2ui5_t_ifm_02 WHERE id IN t_id.
    DELETE FROM z2ui5_t_ifm_03 WHERE id IN t_id.
    DELETE FROM z2ui5_t_ifm_04 WHERE id IN t_id.
    DELETE FROM z2ui5_t_ifm_05 WHERE id IN t_id.
  ENDMETHOD.

  METHOD key_save.
    DATA lt_key TYPE ty_t_key.

    lt_key = t_key.
    DATA temp72 LIKE LINE OF lt_key.
    DATA lr_key LIKE REF TO temp72.
    LOOP AT lt_key REFERENCE INTO lr_key.
      lr_key->id = id.
    ENDLOOP.
    DATA temp73 TYPE string.
    temp73 = id.
    DELETE FROM z2ui5_t_ifm_03 WHERE id = temp73.
    MODIFY z2ui5_t_ifm_03 FROM TABLE lt_key.
  ENDMETHOD.

  METHOD key_read.
    DATA temp8 TYPE string.
    temp8 = id.
    SELECT * FROM z2ui5_t_ifm_03 INTO TABLE result
      WHERE id = temp8
      ORDER BY name.
  ENDMETHOD.

  METHOD key_ids.
    SELECT DISTINCT id FROM z2ui5_t_ifm_03 INTO TABLE result
      WHERE name  IN t_name
        AND value IN t_value
      ORDER BY id.
  ENDMETHOD.

  METHOD content_insert.
    INSERT z2ui5_t_ifm_04 FROM row.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Version { row-version } of message { row-id } exists already|.
    ENDIF.
  ENDMETHOD.

  METHOD content_read.
    DATA temp9 LIKE version.
    temp9 = version.
    DATA temp2 TYPE string.
    temp2 = id.
    SELECT SINGLE * FROM z2ui5_t_ifm_04 INTO result
      WHERE id      = temp2
        AND version = temp9.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.
  ENDMETHOD.

  METHOD content_read_all.
    DATA temp10 TYPE string.
    temp10 = id.
    SELECT * FROM z2ui5_t_ifm_04 INTO TABLE result
      WHERE id = temp10
      ORDER BY version.
  ENDMETHOD.

  METHOD history_insert.
    INSERT z2ui5_t_ifm_05 FROM row.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |History { row-counter } of message { row-id } exists already|.
    ENDIF.
  ENDMETHOD.

  METHOD history_read.
    DATA temp11 TYPE string.
    temp11 = id.
    SELECT * FROM z2ui5_t_ifm_05 INTO TABLE result
      WHERE id = temp11
      ORDER BY counter.
  ENDMETHOD.

  METHOD history_max_counter.
    DATA temp12 TYPE string.
    temp12 = id.
    SELECT MAX( counter ) FROM z2ui5_t_ifm_05 INTO result
      WHERE id = temp12.
  ENDMETHOD.

ENDCLASS.
