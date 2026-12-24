"! The interface monitor - what an interface, the app and the adapters call:
"! the registry of interfaces, the processing and logging of messages, their
"! restart, correction, search and clean-up. Names no SAP API (everything
"! system-specific goes through z2ui5_cl_ifm_context) and no SQL (that is
"! z2ui5_cl_ifm_db).
CLASS z2ui5_cl_ifm DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES ty_t_adapter TYPE STANDARD TABLE OF REF TO z2ui5_if_ifm_adapter WITH EMPTY KEY.
    "! Active sources. Each adapter checks its own permissions.
    CLASS-METHODS get_adapters RETURNING VALUE(result) TYPE ty_t_adapter.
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

    "! Searches stored and adapter messages, newest first. Every field of the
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

    "! Counts stored and adapter messages per status - for every field of the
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
    TYPES ty_t_double TYPE STANDARD TABLE OF ty_s_double WITH EMPTY KEY.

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

  METHOD get_adapters.
    IF z2ui5_cl_ifm_context=>check_abap_cloud( ) = abap_false.
      INSERT NEW z2ui5_cl_ifm_adp_idoc( ) INTO TABLE result.
    ENDIF.
  ENDMETHOD.

  METHOD register.
    DATA(ls_interface) = interface.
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

    z2ui5_cl_ifm_db=>interface_save( VALUE #( name           = ls_interface-name
                                              direction      = ls_interface-direction
                                              handler_class  = ls_interface-handler
                                              responsible    = ls_interface-responsible
                                              retention_days = ls_interface-retention_days
                                              auth_group     = ls_interface-auth_group
                                              description    = ls_interface-description ) ).
  ENDMETHOD.

  METHOD get_interface.
    DATA(ls_row) = z2ui5_cl_ifm_db=>interface_read( to_upper( condense( name ) ) ).
    IF ls_row IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { name } is not registered|.
    ENDIF.
    result = interface_of_row( ls_row ).
  ENDMETHOD.

  METHOD get_interfaces.
    LOOP AT z2ui5_cl_ifm_db=>interface_read_all( ) REFERENCE INTO DATA(lr_row).
      INSERT interface_of_row( lr_row->* ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD process.
    DATA(ls_interface) = get_interface( interface ).
    IF ls_interface-handler IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { ls_interface-name } has no handler class - its messages are logged, not processed|.
    ENDIF.

    DATA(lv_now) = z2ui5_cl_ifm_context=>time_get_timestamp( ).
    result = z2ui5_cl_ifm_context=>uuid_get_c32( ).

    " the partner and the key as the message object keeps them
    DATA(lo_message) = NEW z2ui5_cl_ifm_message( id        = result
                                                 interface = ls_interface-name
                                                 payload   = payload
                                                 partner   = partner ).
    IF key IS NOT INITIAL.
      lo_message->z2ui5_if_ifm_message~add_key( name  = c_key_name
                                                value = key ).
    ENDIF.

    z2ui5_cl_ifm_db=>message_insert( VALUE #( id        = result
                                              interface = ls_interface-name
                                              direction = ls_interface-direction
                                              status    = z2ui5_if_ifm_types=>cs_status-received
                                              partner   = lo_message->z2ui5_if_ifm_message~partner( )
                                              timestamp = lv_now
                                              version   = 1 ) ).
    z2ui5_cl_ifm_db=>content_insert( VALUE #( id        = result
                                              version   = 1
                                              payload   = payload
                                              uname     = z2ui5_cl_ifm_context=>context_get_user_tech( )
                                              timestamp = lv_now ) ).
    z2ui5_cl_ifm_db=>key_save( id    = result
                               t_key = keys_to_rows( lo_message->z2ui5_if_ifm_message~keys( ) ) ).
    history_add( id     = result
                 action = z2ui5_if_ifm_types=>cs_action-received ).
    z2ui5_cl_ifm_sys=>db_commit( ).

    run( id        = result
         interface = ls_interface ).
  ENDMETHOD.

  METHOD log.
    DATA(ls_interface) = get_interface( interface ).
    DATA(lv_status) = to_upper( condense( status ) ).
    IF lv_status <> z2ui5_if_ifm_types=>cs_status-received
       AND lv_status <> z2ui5_if_ifm_types=>cs_status-processed
       AND lv_status <> z2ui5_if_ifm_types=>cs_status-failed.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Status { lv_status } is not RECEIVED, PROCESSED or FAILED|.
    ENDIF.

    DATA(lv_now) = z2ui5_cl_ifm_context=>time_get_timestamp( ).
    result = z2ui5_cl_ifm_context=>uuid_get_c32( ).

    DATA(lo_message) = NEW z2ui5_cl_ifm_message( id        = result
                                                 interface = ls_interface-name
                                                 payload   = payload
                                                 partner   = partner ).
    IF key IS NOT INITIAL.
      lo_message->z2ui5_if_ifm_message~add_key( name  = c_key_name
                                                value = key ).
    ENDIF.

    z2ui5_cl_ifm_db=>message_insert( VALUE #( id          = result
                                              interface   = ls_interface-name
                                              direction   = ls_interface-direction
                                              status      = lv_status
                                              partner     = lo_message->z2ui5_if_ifm_message~partner( )
                                              timestamp   = lv_now
                                              error       = error
                                              error_field = error_field
                                              version     = 1 ) ).
    z2ui5_cl_ifm_db=>content_insert( VALUE #( id        = result
                                              version   = 1
                                              payload   = payload
                                              uname     = z2ui5_cl_ifm_context=>context_get_user_tech( )
                                              timestamp = lv_now ) ).
    z2ui5_cl_ifm_db=>key_save( id    = result
                               t_key = keys_to_rows( lo_message->z2ui5_if_ifm_message~keys( ) ) ).
    history_add( id     = result
                 action = z2ui5_if_ifm_types=>cs_action-logged
                 text   = |{ error }| ).
  ENDMETHOD.

  METHOD restart.
    LOOP AT get_adapters( ) INTO DATA(lo_adapter).
      IF message_id CP |{ lo_adapter->name( ) }:*|.
        lo_adapter->restart( message_id ).
        RETURN.
      ENDIF.
    ENDLOOP.
    " checked before the lock - a message that cannot be restarted is not locked
    failed_read( message_id ).
    lock( message_id ).
    TRY.
        " again under the lock: someone may have restarted it meanwhile
        DATA(ls_row) = failed_read( message_id ).
        DATA(ls_interface) = get_interface( ls_row-interface ).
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

    LOOP AT t_message_id INTO DATA(lv_id).
      CLEAR ls_result.
      ls_result-id = lv_id.
      TRY.
          restart( lv_id ).
        CATCH cx_root INTO DATA(lx_restart).
          ls_result-error = error_text( lx_restart ).
      ENDTRY.
      IF lv_id CP `IDOC:*`.
        IF ls_result-error IS INITIAL.
          TRY.
              ls_result-status = read( lv_id )-message-status.
              ls_result-processed = xsdbool( ls_result-status = z2ui5_if_ifm_types=>cs_status-processed ).
            CATCH cx_root INTO DATA(lx_read).
              ls_result-error = error_text( lx_read ).
          ENDTRY.
        ENDIF.
        INSERT ls_result INTO TABLE result.
        CONTINUE.
      ENDIF.
      DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
      ls_result-status    = condense( ls_row-status ).
      ls_result-processed = xsdbool( ls_result-status = z2ui5_if_ifm_types=>cs_status-processed ).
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
        DATA(ls_row) = failed_read( message_id ).
        ls_row-version = ls_row-version + 1.
        z2ui5_cl_ifm_db=>content_insert( VALUE #( id        = ls_row-id
                                                  version   = ls_row-version
                                                  payload   = payload
                                                  uname     = z2ui5_cl_ifm_context=>context_get_user_tech( )
                                                  timestamp = z2ui5_cl_ifm_context=>time_get_timestamp( ) ) ).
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
    where_of_filter( EXPORTING filter      = filter
                               with_status = abap_true
                     IMPORTING where       = DATA(ls_where)
                               found       = DATA(lv_found) ).
    IF lv_found = abap_false.
      RETURN.
    ENDIF.

    DATA(lv_offset) = nmax( val1 = filter-offset
                            val2 = 0 ).
    DATA(lv_max_rows) = COND i( WHEN filter-max_rows > 0 THEN filter-max_rows ELSE c_max_rows ).
    DATA(lt_row) = z2ui5_cl_ifm_db=>message_search( where    = ls_where
                                                    max_rows = lv_offset + lv_max_rows ).

    LOOP AT lt_row REFERENCE INTO DATA(lr_row).
      INSERT message_of_row( lr_row->* ) INTO TABLE result.
    ENDLOOP.
    LOOP AT get_adapters( ) INTO DATA(lo_adapter).
      INSERT LINES OF lo_adapter->read_messages( filter ) INTO TABLE result.
    ENDLOOP.
    SORT result BY timestamp DESCENDING id DESCENDING.
    IF lv_offset > 0.
      DELETE result FROM 1 TO lv_offset.
    ENDIF.
    DELETE result FROM lv_max_rows + 1.
  ENDMETHOD.

  METHOD count.
    DATA lt_count TYPE z2ui5_cl_ifm_db=>ty_t_count.

    where_of_filter( EXPORTING filter      = filter
                               with_status = abap_false
                     IMPORTING where       = DATA(ls_where)
                               found       = DATA(lv_found) ).
    IF lv_found = abap_true.
      lt_count = z2ui5_cl_ifm_db=>message_count( ls_where ).
    ENDIF.

    DATA(lt_status) = VALUE string_table( ( z2ui5_if_ifm_types=>cs_status-received )
                                          ( z2ui5_if_ifm_types=>cs_status-processed )
                                          ( z2ui5_if_ifm_types=>cs_status-failed ) ).
    LOOP AT lt_status INTO DATA(lv_status).
      DATA(ls_result) = VALUE z2ui5_if_ifm_types=>ty_s_count( status = lv_status ).
      LOOP AT lt_count REFERENCE INTO DATA(lr_count) WHERE status = lv_status.
        ls_result-count = lr_count->number.
      ENDLOOP.
      INSERT ls_result INTO TABLE result.
    ENDLOOP.
    DATA(ls_filter) = filter.
    CLEAR ls_filter-status.
    LOOP AT get_adapters( ) INTO DATA(lo_adapter).
      LOOP AT lo_adapter->read_messages( ls_filter ) INTO DATA(ls_message).
        LOOP AT result ASSIGNING FIELD-SYMBOL(<count>) WHERE status = ls_message-status.
          <count>-count = <count>-count + 1.
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD read.
    LOOP AT get_adapters( ) INTO DATA(lo_adapter).
      IF message_id CP |{ lo_adapter->name( ) }:*|.
        result-message = lo_adapter->read( message_id ).
        RETURN.
      ENDIF.
    ENDLOOP.
    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( message_id ).
    IF ls_row IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Message { message_id } is not stored here|.
    ENDIF.

    result-message   = message_of_row( ls_row ).
    result-t_key     = keys_of_rows( z2ui5_cl_ifm_db=>key_read( ls_row-id ) ).
    result-t_history = history_of_rows( z2ui5_cl_ifm_db=>history_read( ls_row-id ) ).
    LOOP AT z2ui5_cl_ifm_db=>content_read_all( ls_row-id ) REFERENCE INTO DATA(lr_content).
      INSERT VALUE #( version   = lr_content->version
                      payload   = lr_content->payload
                      user      = condense( lr_content->uname )
                      timestamp = lr_content->timestamp ) INTO TABLE result-t_content.
    ENDLOOP.
  ENDMETHOD.

  METHOD delete_before.
    DATA lt_range TYPE z2ui5_cl_ifm_db=>ty_r_id.

    DATA(lv_interface) = to_upper( condense( interface ) ).
    DATA(lv_size) = COND i( WHEN package_size > 0 THEN package_size ELSE c_package_size ).

    DO.
      DATA(lt_id) = z2ui5_cl_ifm_db=>message_ids_before( interface = lv_interface
                                                         timestamp = timestamp
                                                         max_rows  = lv_size ).
      IF lt_id IS INITIAL.
        RETURN.
      ENDIF.

      CLEAR lt_range.
      LOOP AT lt_id INTO DATA(lv_id).
        INSERT VALUE #( sign = `I` option = `EQ` low = lv_id ) INTO TABLE lt_range.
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
      where-t_interface = VALUE #( ( sign = `I` option = `EQ` low = to_upper( condense( filter-interface ) ) ) ).
    ENDIF.
    IF with_status = abap_true AND filter-status IS NOT INITIAL.
      where-t_status = VALUE #( ( sign = `I` option = `EQ` low = to_upper( condense( filter-status ) ) ) ).
    ENDIF.
    IF filter-from IS NOT INITIAL AND filter-to IS NOT INITIAL.
      where-t_timestamp = VALUE #( ( sign = `I` option = `BT` low = filter-from high = filter-to ) ).
    ELSEIF filter-from IS NOT INITIAL.
      where-t_timestamp = VALUE #( ( sign = `I` option = `GE` low = filter-from ) ).
    ELSEIF filter-to IS NOT INITIAL.
      where-t_timestamp = VALUE #( ( sign = `I` option = `LE` low = filter-to ) ).
    ENDIF.

    IF filter-key_name IS INITIAL AND filter-key_value IS INITIAL.
      RETURN.
    ENDIF.

    DATA lt_name  TYPE z2ui5_cl_ifm_db=>ty_r_key_name.
    DATA lt_value TYPE z2ui5_cl_ifm_db=>ty_r_key_value.
    IF filter-key_name IS NOT INITIAL.
      lt_name = VALUE #( ( sign = `I` option = `EQ` low = to_upper( condense( filter-key_name ) ) ) ).
    ENDIF.
    IF filter-key_value IS NOT INITIAL.
      lt_value = VALUE #( ( sign   = `I`
                            option = COND #( WHEN filter-key_value CA `*` THEN `CP` ELSE `EQ` )
                            low    = condense( filter-key_value ) ) ).
    ENDIF.

    DATA(lt_id) = z2ui5_cl_ifm_db=>key_ids( t_name  = lt_name
                                            t_value = lt_value ).
    IF lt_id IS INITIAL.
      found = abap_false.
      RETURN.
    ENDIF.
    LOOP AT lt_id INTO DATA(lv_id).
      INSERT VALUE #( sign = `I` option = `EQ` low = lv_id ) INTO TABLE where-t_id.
    ENDLOOP.
  ENDMETHOD.

  METHOD message_of_row.
    result = VALUE #( id          = condense( row-id )
                      interface   = condense( row-interface )
                      direction   = condense( row-direction )
                      status      = condense( row-status )
                      partner     = condense( row-partner )
                      timestamp   = row-timestamp
                      error       = row-error
                      error_field = condense( row-error_field )
                      source      = z2ui5_if_ifm_types=>cs_source-stored ).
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
    result = VALUE #( ( name = `TABNAME` value = `Z2UI5_T_IFM_02` )
                      ( name = `VARKEY`  value = id )
                      ( name = `_SCOPE`  value = `1` ) ).
  ENDMETHOD.

  METHOD run.
    DATA lv_action TYPE string.
    DATA lv_text   TYPE string.

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( id ).
    DATA(ls_content) = z2ui5_cl_ifm_db=>content_read( id      = ls_row-id
                                                      version = ls_row-version ).
    DATA(lt_key) = keys_of_rows( z2ui5_cl_ifm_db=>key_read( ls_row-id ) ).
    DATA(lt_history) = history_of_rows( z2ui5_cl_ifm_db=>history_read( ls_row-id ) ).
    DATA(lo_message) = NEW z2ui5_cl_ifm_message( id        = ls_row-id
                                                 interface = ls_row-interface
                                                 payload   = ls_content-payload
                                                 partner   = ls_row-partner
                                                 t_key     = lt_key
                                                 t_history = lt_history ).

    TRY.
        handler_create( interface-handler )->process( lo_message ).
        ls_row-status = z2ui5_if_ifm_types=>cs_status-processed.
        CLEAR ls_row-error.
        CLEAR ls_row-error_field.
        lv_action = z2ui5_if_ifm_types=>cs_action-processed.

      CATCH cx_root INTO DATA(lx_error).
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

    READ TABLE gt_double INTO DATA(ls_double) WITH KEY class = class.
    IF sy-subrc = 0.
      result = ls_double-handler.
      RETURN.
    ENDIF.

    TRY.
        CREATE OBJECT lo_object TYPE (class).
        result ?= lo_object.
      CATCH cx_root INTO DATA(lx_create).
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val      = |The handler class { class } cannot be created|
            previous = lx_create.
    ENDTRY.
  ENDMETHOD.

  METHOD handler_check.
    result = xsdbool( line_exists( gt_double[ class = class ] )
                      OR z2ui5_cl_ifm_context=>rtti_check_class_impl_intf( class = class
                                                                           intf  = c_handler_interface ) = abap_true ).
  ENDMETHOD.

  METHOD history_add.
    z2ui5_cl_ifm_db=>history_insert( VALUE #( id        = id
                                              counter   = z2ui5_cl_ifm_db=>history_max_counter( id ) + 1
                                              timestamp = z2ui5_cl_ifm_context=>time_get_timestamp( )
                                              uname     = z2ui5_cl_ifm_context=>context_get_user_tech( )
                                              action    = action
                                              text      = text ) ).
  ENDMETHOD.

  METHOD error_text.
    DATA lv_count TYPE i.
    DATA lt_text  TYPE string_table.

    " the exception and its previous ones, each text once
    DATA(lo_error) = error.
    WHILE lo_error IS BOUND AND lv_count < 20.
      lv_count = lv_count + 1.
      DATA(lv_text) = condense( z2ui5_cx_ifm_error=>get_text_own_by_x( lo_error ) ).
      IF lv_text IS NOT INITIAL AND NOT line_exists( lt_text[ table_line = lv_text ] ).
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
    DATA(lo_error) = error.
    WHILE lo_error IS BOUND AND lv_count < 20.
      lv_count = lv_count + 1.
      ASSIGN lo_error->(`FIELD`) TO <field>.
      IF sy-subrc = 0.
        TRY.
            result = condense( CONV string( <field> ) ).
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
    LOOP AT rows REFERENCE INTO DATA(lr_row).
      INSERT VALUE #( name  = condense( lr_row->name )
                      value = condense( lr_row->value ) ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD keys_to_rows.
    LOOP AT keys REFERENCE INTO DATA(lr_key).
      INSERT VALUE #( name  = lr_key->name
                      value = lr_key->value ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD history_of_rows.
    LOOP AT rows REFERENCE INTO DATA(lr_row).
      INSERT VALUE #( timestamp = lr_row->timestamp
                      user      = condense( lr_row->uname )
                      action    = condense( lr_row->action )
                      text      = lr_row->text ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD interface_of_row.
    result = VALUE #( name           = condense( row-name )
                      direction      = condense( row-direction )
                      handler        = condense( row-handler_class )
                      responsible    = condense( row-responsible )
                      retention_days = row-retention_days
                      auth_group     = condense( row-auth_group )
                      description    = condense( row-description ) ).
  ENDMETHOD.

ENDCLASS.
