"! The interface monitor - what an interface, the app and the adapters call:
"! the registry of interfaces, the processing and logging of messages, their
"! restart, correction, search and clean-up. Names no SAP API (everything
"! system-specific goes through z2ui5_cl_ifm_context) and no SQL (that is
"! z2ui5_cl_ifm_db).
CLASS z2ui5_cl_ifm DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! The interface a handler class implements.
    CONSTANTS c_handler_interface TYPE string VALUE `Z2UI5_IF_IFM_HANDLER`.

    "! Registers an interface, or changes it when it is registered already.
    "! The name and the handler class are kept in upper case.
    "! Raises z2ui5_cx_ifm_error for no name, a name longer than 30
    "! characters, another direction, or a handler class that does not exist
    "! or does not implement z2ui5_if_ifm_handler.
    "! @parameter interface | the interface: a name, the direction IN or OUT, and - if its
    "!                        messages are processed here - a class implementing
    "!                        z2ui5_if_ifm_handler
    CLASS-METHODS register
      IMPORTING
        !interface TYPE z2ui5_if_ifm_types=>ty_s_interface.

    "! Reads a registered interface. Raises z2ui5_cx_ifm_error when it is not
    "! registered.
    "! @parameter name   | the name of the interface, in any case
    "! @parameter result | the interface
    CLASS-METHODS get_interface
      IMPORTING
        !name         TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_interface.

    "! Lists the registered interfaces.
    "! @parameter result | the interfaces, by name
    CLASS-METHODS get_interfaces
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_interface.

    "! The name of the business key process( ) stores its key under.
    CONSTANTS c_key_name TYPE string VALUE `KEY`.

    "! Receives a message and processes it - the one call an inbound interface
    "! makes instead of calling its processing directly.
    "! <ol>
    "! <li>The message is stored with status RECEIVED, and committed.</li>
    "! <li>The handler of the interface processes it.</li>
    "! <li>No exception: status PROCESSED, history, commit.</li>
    "! <li>An exception: what the handler did is rolled back, then status
    "! FAILED with the text of the exception and of its previous ones, the
    "! field it names, history, commit.</li>
    "! </ol>
    "! <strong>process( ) commits</strong> - twice. It is called at the
    "! entry of an inbound call, with nothing open in the caller's LUW: what
    "! the caller wrote before is committed with the message, or rolled back
    "! with the handler's work. A message that fails does not raise: its
    "! status says it. Raises z2ui5_cx_ifm_error for an interface that is not
    "! registered or has no handler class - nothing is stored then.
    "! @parameter interface | the name of a registered interface with a handler class
    "! @parameter payload   | the content of the message
    "! @parameter key       | a business key, stored under the name KEY (c_key_name)
    "! @parameter partner   | the partner the message comes from
    "! @parameter result    | the id of the message
    CLASS-METHODS process
      IMPORTING
        !interface    TYPE clike
        payload       TYPE string
        !key          TYPE clike OPTIONAL
        partner       TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! Stores a message with a given status, without calling a handler and
    "! <strong>without commit</strong>: it is written with the caller's
    "! commit, and goes with the caller's rollback. For outbound messages, and
    "! for callers inside a business transaction. Raises z2ui5_cx_ifm_error
    "! for an interface that is not registered and for another status than
    "! RECEIVED, PROCESSED or FAILED.
    "! @parameter interface   | the name of a registered interface
    "! @parameter payload     | the content of the message
    "! @parameter status      | the status: RECEIVED, PROCESSED or FAILED
    "! @parameter error       | the error, for a failed message
    "! @parameter error_field | the field the error is about
    "! @parameter key         | a business key, stored under the name KEY (c_key_name)
    "! @parameter partner     | the partner the message comes from or goes to
    "! @parameter result      | the id of the message
    CLASS-METHODS log
      IMPORTING
        !interface    TYPE clike
        payload       TYPE string
        !status       TYPE clike DEFAULT z2ui5_if_ifm_types=>cs_status-processed
        !error        TYPE clike OPTIONAL
        error_field   TYPE clike OPTIONAL
        !key          TYPE clike OPTIONAL
        partner       TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! The lock module of a message: the generic table lock E_TABLE on
    "! z2ui5_t_ifm_02 with the id of the message as its key, scope 1.
    CONSTANTS c_lock_function TYPE string VALUE `ENQUEUE_E_TABLE`.

    "! Processes a failed message again - with its current content version,
    "! by the handler of its interface, as process( ) does in its steps 2 to 4,
    "! and with a history entry RESTARTED before them. The message is locked
    "! while it runs. <strong>restart( ) commits</strong>, as process( ) does.
    "! Raises z2ui5_cx_ifm_error for a message that is not stored here, is
    "! not FAILED, or is locked by another user - the message is not touched
    "! then. A message that fails again does not raise: its status says it.
    "! @parameter message_id | the id of the message
    CLASS-METHODS restart
      IMPORTING
        message_id TYPE clike.

    "! Restarts many messages, one after the other, each in a LUW of its own
    "! (restart( )). Never raises.
    "! @parameter t_message_id | the ids of the messages
    "! @parameter result       | a row per id, in their order: processed now or not, and why
    CLASS-METHODS restart_many
      IMPORTING
        t_message_id  TYPE string_table
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_restart.

    "! Corrects the content of a failed message: the new content is a new
    "! version, the old ones stay, and the history says who changed it. The
    "! message is locked while it is changed. <strong>change_payload( )
    "! commits.</strong> The message is not processed - restart( ) does that.
    "! Raises z2ui5_cx_ifm_error for a message that is not stored here, is not
    "! FAILED, or is locked by another user.
    "! @parameter message_id | the id of the message
    "! @parameter payload    | the new content
    "! @parameter result     | the number of the new version
    CLASS-METHODS change_payload
      IMPORTING
        message_id    TYPE clike
        payload       TYPE string
      RETURNING
        VALUE(result) TYPE i.

    "! The number of rows search( ) returns when the filter gives none.
    CONSTANTS c_max_rows TYPE i VALUE 100.

    "! Searches the messages stored here, newest first. Every field of the
    "! filter that is set restricts the result: the interface and the status
    "! (in any case), the time from and to, the name of a key and its value -
    "! a value with * is a pattern. Then the offset rows are skipped, and at
    "! most max_rows (default c_max_rows) are returned.
    "! @parameter filter | what to search for
    "! @parameter result | the messages, by time and id descending
    CLASS-METHODS search
      IMPORTING
        !filter       TYPE z2ui5_if_ifm_types=>ty_s_filter
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_message.

    "! Counts the messages stored here per status - for every field of the
    "! filter but the status, the maximum number of rows and the offset: the
    "! numbers to choose a status by.
    "! @parameter filter | what to count
    "! @parameter result | a row each for RECEIVED, PROCESSED and FAILED, in that order
    CLASS-METHODS count
      IMPORTING
        !filter       TYPE z2ui5_if_ifm_types=>ty_s_filter
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_count.

    "! Reads a message with its keys, its content versions and its history.
    "! Raises z2ui5_cx_ifm_error for a message that is not stored here.
    "! @parameter message_id | the id of the message
    "! @parameter result     | the message and what belongs to it
    CLASS-METHODS read
      IMPORTING
        message_id    TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_detail.

    "! The number of messages delete_before( ) deletes in one LUW.
    CONSTANTS c_package_size TYPE i VALUE 1000.

    "! Deletes the messages of an interface received or logged before a time,
    "! with their keys, content versions and history, from the four message
    "! tables - in packages, <strong>each committed</strong>, so that a large
    "! clean-up holds no lock on the tables for long and what is done stays
    "! done. The interface itself stays registered.
    "! @parameter interface    | the name of the interface, in any case
    "! @parameter timestamp    | the time, UTC; messages before it are deleted
    "! @parameter package_size | the number of messages per package and commit
    "! @parameter result       | the number of messages deleted
    CLASS-METHODS delete_before
      IMPORTING
        !interface    TYPE clike
        !timestamp    TYPE timestamp
        package_size  TYPE i DEFAULT c_package_size
      RETURNING
        VALUE(result) TYPE i.

  PROTECTED SECTION.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_s_double,
        class   TYPE string,
        handler TYPE REF TO z2ui5_if_ifm_handler,
      END OF ty_s_double.
    TYPES ty_t_double TYPE STANDARD TABLE OF ty_s_double WITH DEFAULT KEY.

    "! The handlers the unit tests give for a class name - a class of a test
    "! include cannot be found by name. Empty outside of the tests.
    CLASS-DATA gt_double TYPE ty_t_double.

    CLASS-METHODS handler_create
      IMPORTING
        !class        TYPE string
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_ifm_handler.

    CLASS-METHODS handler_check
      IMPORTING
        !class        TYPE string
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Steps 2 to 4 of process( ): the handler, the status, the commit.
    CLASS-METHODS run
      IMPORTING
        !id        TYPE clike
        !interface TYPE z2ui5_if_ifm_types=>ty_s_interface.

    "! The ranges of a filter; found is abap_false when a key is searched
    "! for and no message has it.
    CLASS-METHODS where_of_filter
      IMPORTING
        !filter      TYPE z2ui5_if_ifm_types=>ty_s_filter
        with_status  TYPE abap_bool
      EXPORTING
        !where       TYPE z2ui5_cl_ifm_db=>ty_s_where
        !found       TYPE abap_bool.

    CLASS-METHODS message_of_row
      IMPORTING
        !row          TYPE z2ui5_cl_ifm_db=>ty_s_message
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_message.

    CLASS-METHODS failed_read
      IMPORTING
        !id           TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_cl_ifm_db=>ty_s_message.

    CLASS-METHODS lock
      IMPORTING
        !id TYPE clike.

    CLASS-METHODS unlock
      IMPORTING
        !id TYPE clike.

    CLASS-METHODS lock_param
      IMPORTING
        !id           TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_cl_ifm_context=>ty_t_lock_param.

    CLASS-METHODS history_add
      IMPORTING
        !id     TYPE clike
        !action TYPE string
        !text   TYPE string OPTIONAL.

    CLASS-METHODS error_text
      IMPORTING
        !error        TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS error_field
      IMPORTING
        !error        TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS keys_of_rows
      IMPORTING
        !rows         TYPE z2ui5_cl_ifm_db=>ty_t_key
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_key.

    CLASS-METHODS keys_to_rows
      IMPORTING
        !keys         TYPE z2ui5_if_ifm_types=>ty_t_key
      RETURNING
        VALUE(result) TYPE z2ui5_cl_ifm_db=>ty_t_key.

    CLASS-METHODS history_of_rows
      IMPORTING
        !rows         TYPE z2ui5_cl_ifm_db=>ty_t_history
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_history.

    CLASS-METHODS interface_of_row
      IMPORTING
        !row          TYPE z2ui5_cl_ifm_db=>ty_s_interface
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_interface.

ENDCLASS.


CLASS z2ui5_cl_ifm IMPLEMENTATION.

  METHOD register.
    DATA ls_interface LIKE interface.
    ls_interface = interface.
    ls_interface-name    = to_upper( condense( ls_interface-name ) ).
    ls_interface-handler = to_upper( condense( ls_interface-handler ) ).

    IF ls_interface-name IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = `An interface needs a name`.
    ENDIF.
    IF strlen( ls_interface-name ) > 30.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |The name { ls_interface-name } is longer than 30 characters|.
    ENDIF.
    IF ls_interface-direction <> z2ui5_if_ifm_types=>cs_direction-in
       AND ls_interface-direction <> z2ui5_if_ifm_types=>cs_direction-out.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { ls_interface-name }: the direction is IN or OUT, not { ls_interface-direction }|.
    ENDIF.
    IF ls_interface-handler IS NOT INITIAL AND handler_check( ls_interface-handler ) = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { ls_interface-name }: class { ls_interface-handler } does not implement { c_handler_interface }|.
    ENDIF.

    DATA temp132 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp132.
    temp132-name = ls_interface-name.
    temp132-direction = ls_interface-direction.
    temp132-handler_class = ls_interface-handler.
    temp132-responsible = ls_interface-responsible.
    temp132-retention_days = ls_interface-retention_days.
    temp132-auth_group = ls_interface-auth_group.
    temp132-description = ls_interface-description.
    z2ui5_cl_ifm_db=>interface_save( temp132 ).
  ENDMETHOD.

  METHOD get_interface.
    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    ls_row = z2ui5_cl_ifm_db=>interface_read( to_upper( condense( name ) ) ).
    IF ls_row IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { name } is not registered|.
    ENDIF.
    result = interface_of_row( ls_row ).
  ENDMETHOD.

  METHOD get_interfaces.
    DATA temp133 TYPE z2ui5_cl_ifm_db=>ty_t_interface.
    temp133 = z2ui5_cl_ifm_db=>interface_read_all( ).
    DATA temp62 LIKE LINE OF temp133.
    DATA lr_row LIKE REF TO temp62.
    LOOP AT temp133 REFERENCE INTO lr_row.
      INSERT interface_of_row( lr_row->* ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD process.
    DATA ls_interface TYPE z2ui5_if_ifm_types=>ty_s_interface.
    ls_interface = get_interface( interface ).
    IF ls_interface-handler IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { ls_interface-name } has no handler class - its messages are logged, not processed|.
    ENDIF.

    DATA lv_now TYPE timestamp.
    lv_now = z2ui5_cl_ifm_context=>time_get_timestamp( ).
    result = z2ui5_cl_ifm_context=>uuid_get_c32( ).

    " the partner and the key as the message object keeps them
    DATA lo_message TYPE REF TO z2ui5_cl_ifm_message.
    CREATE OBJECT lo_message TYPE z2ui5_cl_ifm_message EXPORTING id = result interface = ls_interface-name payload = payload partner = partner.
    IF key IS NOT INITIAL.
      lo_message->z2ui5_if_ifm_message~add_key( name  = c_key_name
                                                value = key ).
    ENDIF.

    DATA temp134 TYPE z2ui5_cl_ifm_db=>ty_s_message.
    CLEAR temp134.
    temp134-id = result.
    temp134-interface = ls_interface-name.
    temp134-direction = ls_interface-direction.
    temp134-status = z2ui5_if_ifm_types=>cs_status-received.
    temp134-partner = lo_message->z2ui5_if_ifm_message~partner( ).
    temp134-timestamp = lv_now.
    temp134-version = 1.
    z2ui5_cl_ifm_db=>message_insert( temp134 ).
    DATA temp135 TYPE z2ui5_cl_ifm_db=>ty_s_content.
    CLEAR temp135.
    temp135-id = result.
    temp135-version = 1.
    temp135-payload = payload.
    temp135-uname = z2ui5_cl_ifm_context=>context_get_user_tech( ).
    temp135-timestamp = lv_now.
    z2ui5_cl_ifm_db=>content_insert( temp135 ).
    z2ui5_cl_ifm_db=>key_save( id    = result
                               t_key = keys_to_rows( lo_message->z2ui5_if_ifm_message~keys( ) ) ).
    history_add( id     = result
                 action = z2ui5_if_ifm_types=>cs_action-received ).
    z2ui5_cl_ifm_sys=>db_commit( ).

    run( id        = result
         interface = ls_interface ).
  ENDMETHOD.

  METHOD log.
    DATA ls_interface TYPE z2ui5_if_ifm_types=>ty_s_interface.
    ls_interface = get_interface( interface ).
    DATA lv_status TYPE string.
    lv_status = to_upper( condense( status ) ).
    IF lv_status <> z2ui5_if_ifm_types=>cs_status-received
       AND lv_status <> z2ui5_if_ifm_types=>cs_status-processed
       AND lv_status <> z2ui5_if_ifm_types=>cs_status-failed.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Status { lv_status } is not RECEIVED, PROCESSED or FAILED|.
    ENDIF.

    DATA lv_now TYPE timestamp.
    lv_now = z2ui5_cl_ifm_context=>time_get_timestamp( ).
    result = z2ui5_cl_ifm_context=>uuid_get_c32( ).

    DATA lo_message TYPE REF TO z2ui5_cl_ifm_message.
    CREATE OBJECT lo_message TYPE z2ui5_cl_ifm_message EXPORTING id = result interface = ls_interface-name payload = payload partner = partner.
    IF key IS NOT INITIAL.
      lo_message->z2ui5_if_ifm_message~add_key( name  = c_key_name
                                                value = key ).
    ENDIF.

    DATA temp136 TYPE z2ui5_cl_ifm_db=>ty_s_message.
    CLEAR temp136.
    temp136-id = result.
    temp136-interface = ls_interface-name.
    temp136-direction = ls_interface-direction.
    temp136-status = lv_status.
    temp136-partner = lo_message->z2ui5_if_ifm_message~partner( ).
    temp136-timestamp = lv_now.
    temp136-error = error.
    temp136-error_field = error_field.
    temp136-version = 1.
    z2ui5_cl_ifm_db=>message_insert( temp136 ).
    DATA temp137 TYPE z2ui5_cl_ifm_db=>ty_s_content.
    CLEAR temp137.
    temp137-id = result.
    temp137-version = 1.
    temp137-payload = payload.
    temp137-uname = z2ui5_cl_ifm_context=>context_get_user_tech( ).
    temp137-timestamp = lv_now.
    z2ui5_cl_ifm_db=>content_insert( temp137 ).
    z2ui5_cl_ifm_db=>key_save( id    = result
                               t_key = keys_to_rows( lo_message->z2ui5_if_ifm_message~keys( ) ) ).
    history_add( id     = result
                 action = z2ui5_if_ifm_types=>cs_action-logged
                 text   = |{ error }| ).
  ENDMETHOD.

  METHOD restart.
    " checked before the lock - a message that cannot be restarted is not locked
    failed_read( message_id ).
    lock( message_id ).
    TRY.
        " again under the lock: someone may have restarted it meanwhile
        DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
        ls_row = failed_read( message_id ).
        DATA ls_interface TYPE z2ui5_if_ifm_types=>ty_s_interface.
        ls_interface = get_interface( ls_row-interface ).
        IF ls_interface-handler IS INITIAL.
          RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
            EXPORTING
              val = |Interface { ls_interface-name } has no handler class - its messages are not restarted|.
        ENDIF.
        history_add( id     = ls_row-id
                     action = z2ui5_if_ifm_types=>cs_action-restarted ).
        " kept whatever the handler rolls back
        z2ui5_cl_ifm_sys=>db_commit( ).
        run( id        = ls_row-id
             interface = ls_interface ).
      CLEANUP.
        unlock( message_id ).
    ENDTRY.
    unlock( message_id ).
  ENDMETHOD.

  METHOD restart_many.
    DATA ls_result TYPE z2ui5_if_ifm_types=>ty_s_restart.

    DATA lv_id LIKE LINE OF t_message_id.
    LOOP AT t_message_id INTO lv_id.
      CLEAR ls_result.
      ls_result-id = lv_id.
      TRY.
          restart( lv_id ).
          DATA lx_restart TYPE REF TO cx_root.
        CATCH cx_root INTO lx_restart.
          ls_result-error = error_text( lx_restart ).
      ENDTRY.
      DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
      ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
      ls_result-status    = condense( ls_row-status ).
      DATA temp2 TYPE xsdboolean.
      temp2 = boolc( ls_result-status = z2ui5_if_ifm_types=>cs_status-processed ).
      ls_result-processed = temp2.
      IF ls_result-error IS INITIAL.
        ls_result-error = ls_row-error.
      ENDIF.
      INSERT ls_result INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD change_payload.
    failed_read( message_id ).
    lock( message_id ).
    TRY.
        DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
        ls_row = failed_read( message_id ).
        ls_row-version = ls_row-version + 1.
        DATA temp138 TYPE z2ui5_cl_ifm_db=>ty_s_content.
        CLEAR temp138.
        temp138-id = ls_row-id.
        temp138-version = ls_row-version.
        temp138-payload = payload.
        temp138-uname = z2ui5_cl_ifm_context=>context_get_user_tech( ).
        temp138-timestamp = z2ui5_cl_ifm_context=>time_get_timestamp( ).
        z2ui5_cl_ifm_db=>content_insert( temp138 ).
        z2ui5_cl_ifm_db=>message_update( ls_row ).
        history_add( id     = ls_row-id
                     action = z2ui5_if_ifm_types=>cs_action-changed
                     text   = |Version { ls_row-version }| ).
        z2ui5_cl_ifm_sys=>db_commit( ).
        result = ls_row-version.
      CLEANUP.
        unlock( message_id ).
    ENDTRY.
    unlock( message_id ).
  ENDMETHOD.

  METHOD search.
    DATA ls_where TYPE z2ui5_cl_ifm_db=>ty_s_where.
    DATA lv_found TYPE abap_bool.
    where_of_filter( EXPORTING filter      = filter
                               with_status = abap_true
                     IMPORTING where       = ls_where
                               found       = lv_found ).
    IF lv_found = abap_false.
      RETURN.
    ENDIF.

    DATA lv_offset TYPE i.
    lv_offset = nmax( val1 = filter-offset
                            val2 = 0 ).
    DATA temp139 TYPE i.
    IF filter-max_rows > 0.
      temp139 = filter-max_rows.
    ELSE.
      temp139 = c_max_rows.
    ENDIF.
    DATA lv_max_rows LIKE temp139.
    lv_max_rows = temp139.
    DATA lt_row TYPE z2ui5_cl_ifm_db=>ty_t_message.
    lt_row = z2ui5_cl_ifm_db=>message_search( where    = ls_where
                                                    max_rows = lv_offset + lv_max_rows ).

    DATA temp140 LIKE LINE OF lt_row.
    DATA lr_row LIKE REF TO temp140.
    LOOP AT lt_row REFERENCE INTO lr_row FROM lv_offset + 1.
      INSERT message_of_row( lr_row->* ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD count.
    DATA lt_count TYPE z2ui5_cl_ifm_db=>ty_t_count.

    DATA ls_where TYPE z2ui5_cl_ifm_db=>ty_s_where.
    DATA lv_found TYPE abap_bool.
    where_of_filter( EXPORTING filter      = filter
                               with_status = abap_false
                     IMPORTING where       = ls_where
                               found       = lv_found ).
    IF lv_found = abap_true.
      lt_count = z2ui5_cl_ifm_db=>message_count( ls_where ).
    ENDIF.

    DATA temp141 TYPE string_table.
    CLEAR temp141.
    INSERT z2ui5_if_ifm_types=>cs_status-received INTO TABLE temp141.
    INSERT z2ui5_if_ifm_types=>cs_status-processed INTO TABLE temp141.
    INSERT z2ui5_if_ifm_types=>cs_status-failed INTO TABLE temp141.
    DATA lt_status LIKE temp141.
    lt_status = temp141.
    DATA lv_status LIKE LINE OF lt_status.
    LOOP AT lt_status INTO lv_status.
      DATA temp143 TYPE z2ui5_if_ifm_types=>ty_s_count.
      CLEAR temp143.
      temp143-status = lv_status.
      DATA ls_result LIKE temp143.
      ls_result = temp143.
      DATA temp144 LIKE LINE OF lt_count.
      DATA lr_count LIKE REF TO temp144.
      LOOP AT lt_count REFERENCE INTO lr_count WHERE status = lv_status.
        ls_result-count = lr_count->number.
      ENDLOOP.
      INSERT ls_result INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD read.
    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( message_id ).
    IF ls_row IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Message { message_id } is not stored here|.
    ENDIF.

    result-message   = message_of_row( ls_row ).
    result-t_key     = keys_of_rows( z2ui5_cl_ifm_db=>key_read( ls_row-id ) ).
    result-t_history = history_of_rows( z2ui5_cl_ifm_db=>history_read( ls_row-id ) ).
    DATA temp145 TYPE z2ui5_cl_ifm_db=>ty_t_content.
    temp145 = z2ui5_cl_ifm_db=>content_read_all( ls_row-id ).
    DATA temp63 LIKE LINE OF temp145.
    DATA lr_content LIKE REF TO temp63.
    LOOP AT temp145 REFERENCE INTO lr_content.
      DATA temp146 TYPE z2ui5_if_ifm_types=>ty_s_content.
      CLEAR temp146.
      temp146-version = lr_content->version.
      temp146-payload = lr_content->payload.
      temp146-user = condense( lr_content->uname ).
      temp146-timestamp = lr_content->timestamp.
      INSERT temp146 INTO TABLE result-t_content.
    ENDLOOP.
  ENDMETHOD.

  METHOD delete_before.
    DATA lt_range TYPE z2ui5_cl_ifm_db=>ty_r_id.

    DATA lv_interface TYPE string.
    lv_interface = to_upper( condense( interface ) ).
    DATA temp147 TYPE i.
    IF package_size > 0.
      temp147 = package_size.
    ELSE.
      temp147 = c_package_size.
    ENDIF.
    DATA lv_size LIKE temp147.
    lv_size = temp147.

    DO.
      DATA lt_id TYPE z2ui5_cl_ifm_db=>ty_t_id.
      lt_id = z2ui5_cl_ifm_db=>message_ids_before( interface = lv_interface
                                                         timestamp = timestamp
                                                         max_rows  = lv_size ).
      IF lt_id IS INITIAL.
        RETURN.
      ENDIF.

      CLEAR lt_range.
      DATA lv_id LIKE LINE OF lt_id.
      LOOP AT lt_id INTO lv_id.
        DATA temp148 LIKE LINE OF lt_range.
        CLEAR temp148.
        temp148-sign = `I`.
        temp148-option = `EQ`.
        temp148-low = lv_id.
        INSERT temp148 INTO TABLE lt_range.
      ENDLOOP.
      z2ui5_cl_ifm_db=>message_delete( lt_range ).
      z2ui5_cl_ifm_sys=>db_commit( ).
      result = result + lines( lt_id ).
    ENDDO.
  ENDMETHOD.

  METHOD where_of_filter.
    CLEAR where.
    found = abap_true.

    IF filter-interface IS NOT INITIAL.
      DATA temp149 TYPE z2ui5_cl_ifm_db=>ty_r_interface.
      CLEAR temp149.
      DATA temp150 LIKE LINE OF temp149.
      temp150-sign = `I`.
      temp150-option = `EQ`.
      temp150-low = to_upper( condense( filter-interface ) ).
      INSERT temp150 INTO TABLE temp149.
      where-t_interface = temp149.
    ENDIF.
    IF with_status = abap_true AND filter-status IS NOT INITIAL.
      DATA temp151 TYPE z2ui5_cl_ifm_db=>ty_r_status.
      CLEAR temp151.
      DATA temp152 LIKE LINE OF temp151.
      temp152-sign = `I`.
      temp152-option = `EQ`.
      temp152-low = to_upper( condense( filter-status ) ).
      INSERT temp152 INTO TABLE temp151.
      where-t_status = temp151.
    ENDIF.
    IF filter-from IS NOT INITIAL AND filter-to IS NOT INITIAL.
      DATA temp153 TYPE z2ui5_cl_ifm_db=>ty_r_timestamp.
      CLEAR temp153.
      DATA temp154 LIKE LINE OF temp153.
      temp154-sign = `I`.
      temp154-option = `BT`.
      temp154-low = filter-from.
      temp154-high = filter-to.
      INSERT temp154 INTO TABLE temp153.
      where-t_timestamp = temp153.
    ELSEIF filter-from IS NOT INITIAL.
      DATA temp155 TYPE z2ui5_cl_ifm_db=>ty_r_timestamp.
      CLEAR temp155.
      DATA temp156 LIKE LINE OF temp155.
      temp156-sign = `I`.
      temp156-option = `GE`.
      temp156-low = filter-from.
      INSERT temp156 INTO TABLE temp155.
      where-t_timestamp = temp155.
    ELSEIF filter-to IS NOT INITIAL.
      DATA temp157 TYPE z2ui5_cl_ifm_db=>ty_r_timestamp.
      CLEAR temp157.
      DATA temp158 LIKE LINE OF temp157.
      temp158-sign = `I`.
      temp158-option = `LE`.
      temp158-low = filter-to.
      INSERT temp158 INTO TABLE temp157.
      where-t_timestamp = temp157.
    ENDIF.

    IF filter-key_name IS INITIAL AND filter-key_value IS INITIAL.
      RETURN.
    ENDIF.

    DATA lt_name  TYPE z2ui5_cl_ifm_db=>ty_r_key_name.
    DATA lt_value TYPE z2ui5_cl_ifm_db=>ty_r_key_value.
    IF filter-key_name IS NOT INITIAL.
      DATA temp159 TYPE z2ui5_cl_ifm_db=>ty_r_key_name.
      CLEAR temp159.
      DATA temp160 LIKE LINE OF temp159.
      temp160-sign = `I`.
      temp160-option = `EQ`.
      temp160-low = to_upper( condense( filter-key_name ) ).
      INSERT temp160 INTO TABLE temp159.
      lt_name = temp159.
    ENDIF.
    IF filter-key_value IS NOT INITIAL.
      DATA temp161 TYPE z2ui5_cl_ifm_db=>ty_r_key_value.
      CLEAR temp161.
      DATA temp162 LIKE LINE OF temp161.
      temp162-sign = `I`.
      DATA temp64 LIKE temp162-option.
      IF filter-key_value CA `*`.
        temp64 = `CP`.
      ELSE.
        temp64 = `EQ`.
      ENDIF.
      temp162-option = temp64.
      temp162-low = condense( filter-key_value ).
      INSERT temp162 INTO TABLE temp161.
      lt_value = temp161.
    ENDIF.

    DATA lt_id TYPE z2ui5_cl_ifm_db=>ty_t_id.
    lt_id = z2ui5_cl_ifm_db=>key_ids( t_name  = lt_name
                                            t_value = lt_value ).
    IF lt_id IS INITIAL.
      found = abap_false.
      RETURN.
    ENDIF.
    DATA lv_id LIKE LINE OF lt_id.
    LOOP AT lt_id INTO lv_id.
      DATA temp163 LIKE LINE OF where-t_id.
      CLEAR temp163.
      temp163-sign = `I`.
      temp163-option = `EQ`.
      temp163-low = lv_id.
      INSERT temp163 INTO TABLE where-t_id.
    ENDLOOP.
  ENDMETHOD.

  METHOD message_of_row.
    CLEAR result.
    result-id = condense( row-id ).
    result-interface = condense( row-interface ).
    result-direction = condense( row-direction ).
    result-status = condense( row-status ).
    result-partner = condense( row-partner ).
    result-timestamp = row-timestamp.
    result-error = row-error.
    result-error_field = condense( row-error_field ).
    result-source = z2ui5_if_ifm_types=>cs_source-stored.
  ENDMETHOD.

  METHOD failed_read.
    result = z2ui5_cl_ifm_db=>message_read( id ).
    IF result IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Message { id } is not stored here|.
    ENDIF.
    IF result-status <> z2ui5_if_ifm_types=>cs_status-failed.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Message { id } is { condense( result-status ) } - only a failed message is changed or processed again|.
    ENDIF.
  ENDMETHOD.

  METHOD lock.
    DATA lv_subrc TYPE i.
    DATA lv_owner TYPE string.

    z2ui5_cl_ifm_context=>lock_call_function( EXPORTING val     = c_lock_function
                                                        t_param = lock_param( id )
                                              IMPORTING subrc   = lv_subrc
                                                        owner   = lv_owner ).
    " 1 is the one answer that means: someone else holds it. Where there is
    " no such lock module (ABAP Cloud, the transpiler) the restart goes on
    " unlocked - AGENTS.md, 1.8
    IF lv_subrc = 1.
      " the owner can be missing (the lock API of ABAP Cloud may not name one)
      IF lv_owner IS INITIAL.
        lv_owner = `another user`.
      ENDIF.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Message { id } is locked by { lv_owner }|.
    ENDIF.
  ENDMETHOD.

  METHOD unlock.
    z2ui5_cl_ifm_context=>lock_delete( val     = c_lock_function
                                       t_param = lock_param( id ) ).
  ENDMETHOD.

  METHOD lock_param.
    " _SCOPE 1: the lock stays with this program over the commits of the
    " restart, until unlock( ) - with the default 2 the first commit ends it
    DATA temp164 TYPE z2ui5_cl_ifm_context=>ty_t_lock_param.
    CLEAR temp164.
    DATA temp165 LIKE LINE OF temp164.
    temp165-name = `TABNAME`.
    temp165-value = `Z2UI5_T_IFM_02`.
    INSERT temp165 INTO TABLE temp164.
    temp165-name = `VARKEY`.
    temp165-value = id.
    INSERT temp165 INTO TABLE temp164.
    temp165-name = `_SCOPE`.
    temp165-value = `1`.
    INSERT temp165 INTO TABLE temp164.
    result = temp164.
  ENDMETHOD.

  METHOD run.
    DATA lv_action TYPE string.
    DATA lv_text   TYPE string.

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( id ).
    DATA ls_content TYPE z2ui5_cl_ifm_db=>ty_s_content.
    ls_content = z2ui5_cl_ifm_db=>content_read( id      = ls_row-id
                                                      version = ls_row-version ).
    DATA lt_key TYPE z2ui5_if_ifm_types=>ty_t_key.
    lt_key = keys_of_rows( z2ui5_cl_ifm_db=>key_read( ls_row-id ) ).
    DATA lt_history TYPE z2ui5_if_ifm_types=>ty_t_history.
    lt_history = history_of_rows( z2ui5_cl_ifm_db=>history_read( ls_row-id ) ).
    DATA lo_message TYPE REF TO z2ui5_cl_ifm_message.
    CREATE OBJECT lo_message TYPE z2ui5_cl_ifm_message EXPORTING id = ls_row-id interface = ls_row-interface payload = ls_content-payload partner = ls_row-partner t_key = lt_key t_history = lt_history.

    TRY.
        handler_create( interface-handler )->process( lo_message ).
        ls_row-status = z2ui5_if_ifm_types=>cs_status-processed.
        CLEAR ls_row-error.
        CLEAR ls_row-error_field.
        lv_action = z2ui5_if_ifm_types=>cs_action-processed.

        DATA lx_error TYPE REF TO cx_root.
      CATCH cx_root INTO lx_error.
        " what the handler wrote goes - the message itself was committed
        z2ui5_cl_ifm_context=>db_rollback( ).
        ls_row-status      = z2ui5_if_ifm_types=>cs_status-failed.
        ls_row-error       = error_text( lx_error ).
        ls_row-error_field = error_field( lx_error ).
        lv_action = z2ui5_if_ifm_types=>cs_action-failed.
        lv_text   = ls_row-error.
    ENDTRY.

    ls_row-partner = lo_message->z2ui5_if_ifm_message~partner( ).
    z2ui5_cl_ifm_db=>message_update( ls_row ).
    z2ui5_cl_ifm_db=>key_save( id    = ls_row-id
                               t_key = keys_to_rows( lo_message->z2ui5_if_ifm_message~keys( ) ) ).
    history_add( id     = ls_row-id
                 action = lv_action
                 text   = lv_text ).
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

  METHOD handler_create.
    DATA lo_object TYPE REF TO object.

    DATA ls_double TYPE z2ui5_cl_ifm=>ty_s_double.
    READ TABLE gt_double INTO ls_double WITH KEY class = class.
    IF sy-subrc = 0.
      result = ls_double-handler.
      RETURN.
    ENDIF.

    TRY.
        CREATE OBJECT lo_object TYPE (class).
        result ?= lo_object.
        DATA lx_create TYPE REF TO cx_root.
      CATCH cx_root INTO lx_create.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val      = |The handler class { class } cannot be created|
            previous = lx_create.
    ENDTRY.
  ENDMETHOD.

  METHOD handler_check.
    DATA temp166 LIKE sy-subrc.
    READ TABLE gt_double WITH KEY class = class TRANSPORTING NO FIELDS.
    temp166 = sy-subrc.
    DATA temp3 TYPE xsdboolean.
    temp3 = boolc( temp166 = 0
OR z2ui5_cl_ifm_context=>rtti_check_class_impl_intf( class = class
intf = c_handler_interface ) = abap_true ).
    result = temp3.
  ENDMETHOD.

  METHOD history_add.
    DATA temp167 TYPE z2ui5_cl_ifm_db=>ty_s_history.
    CLEAR temp167.
    temp167-id = id.
    temp167-counter = z2ui5_cl_ifm_db=>history_max_counter( id ) + 1.
    temp167-timestamp = z2ui5_cl_ifm_context=>time_get_timestamp( ).
    temp167-uname = z2ui5_cl_ifm_context=>context_get_user_tech( ).
    temp167-action = action.
    temp167-text = text.
    z2ui5_cl_ifm_db=>history_insert( temp167 ).
  ENDMETHOD.

  METHOD error_text.
    DATA lv_count TYPE i.
    DATA lt_text  TYPE string_table.

    " the exception and its previous ones, each text once
    DATA lo_error LIKE error.
    lo_error = error.
    WHILE lo_error IS BOUND AND lv_count < 20.
      lv_count = lv_count + 1.
      DATA lv_text TYPE string.
      lv_text = condense( z2ui5_cx_ifm_error=>get_text_own_by_x( lo_error ) ).
      DATA temp168 LIKE sy-subrc.
      IF lv_text IS NOT INITIAL.
        READ TABLE lt_text WITH KEY table_line = lv_text TRANSPORTING NO FIELDS.
        temp168 = sy-subrc.
      ENDIF.
      IF lv_text IS NOT INITIAL AND NOT temp168 = 0.
        INSERT lv_text INTO TABLE lt_text.
      ENDIF.
      lo_error = lo_error->previous.
    ENDWHILE.
    result = concat_lines_of( table = lt_text
                              sep   = `; ` ).

    IF result IS INITIAL.
      result = z2ui5_cl_ifm_context=>rtti_get_classname_by_ref( error ).
    ENDIF.
  ENDMETHOD.

  METHOD error_field.
    DATA lv_count TYPE i.
    FIELD-SYMBOLS <field> TYPE any.

    " the first exception of the chain with a public attribute FIELD that is set
    DATA lo_error LIKE error.
    lo_error = error.
    WHILE lo_error IS BOUND AND lv_count < 20.
      lv_count = lv_count + 1.
      ASSIGN lo_error->(`FIELD`) TO <field>.
      IF sy-subrc = 0.
        TRY.
            DATA temp169 TYPE string.
            temp169 = <field>.
            result = condense( temp169 ).
          CATCH cx_root.
            CLEAR result.
        ENDTRY.
        IF result IS NOT INITIAL.
          RETURN.
        ENDIF.
      ENDIF.
      lo_error = lo_error->previous.
    ENDWHILE.
  ENDMETHOD.

  METHOD keys_of_rows.
    DATA temp170 LIKE LINE OF rows.
    DATA lr_row LIKE REF TO temp170.
    LOOP AT rows REFERENCE INTO lr_row.
      DATA temp171 TYPE z2ui5_if_ifm_types=>ty_s_key.
      CLEAR temp171.
      temp171-name = condense( lr_row->name ).
      temp171-value = condense( lr_row->value ).
      INSERT temp171 INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD keys_to_rows.
    DATA temp172 LIKE LINE OF keys.
    DATA lr_key LIKE REF TO temp172.
    LOOP AT keys REFERENCE INTO lr_key.
      DATA temp173 TYPE z2ui5_cl_ifm_db=>ty_s_key.
      CLEAR temp173.
      temp173-name = lr_key->name.
      temp173-value = lr_key->value.
      INSERT temp173 INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD history_of_rows.
    DATA temp174 LIKE LINE OF rows.
    DATA lr_row LIKE REF TO temp174.
    LOOP AT rows REFERENCE INTO lr_row.
      DATA temp175 TYPE z2ui5_if_ifm_types=>ty_s_history.
      CLEAR temp175.
      temp175-timestamp = lr_row->timestamp.
      temp175-user = condense( lr_row->uname ).
      temp175-action = condense( lr_row->action ).
      temp175-text = lr_row->text.
      INSERT temp175 INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD interface_of_row.
    CLEAR result.
    result-name = condense( row-name ).
    result-direction = condense( row-direction ).
    result-handler = condense( row-handler_class ).
    result-responsible = condense( row-responsible ).
    result-retention_days = row-retention_days.
    result-auth_group = condense( row-auth_group ).
    result-description = condense( row-description ).
  ENDMETHOD.

ENDCLASS.
