" Gives z2ui5_cl_ifm the handlers of the tests: a class of a test include
" cannot be created by name.
CLASS lth_double DEFINITION DEFERRED.
CLASS z2ui5_cl_ifm DEFINITION LOCAL FRIENDS lth_double.


"! An exception that names the field its error is about.
CLASS lcx_field DEFINITION FINAL
  INHERITING FROM cx_static_check.

  PUBLIC SECTION.
    DATA field TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING
        !text  TYPE string
        !field TYPE string.

    METHODS if_message~get_text REDEFINITION.

  PRIVATE SECTION.
    DATA mv_text TYPE string.

ENDCLASS.


CLASS lcx_field IMPLEMENTATION.

  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( ).
    mv_text    = text.
    me->field  = field.
  ENDMETHOD.

  METHOD if_message~get_text.
    result = mv_text.
  ENDMETHOD.

ENDCLASS.


"! The handler of the tests - what it does is set by its mode.
CLASS ltd_handler DEFINITION FINAL.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_ifm_handler.

    CONSTANTS:
      BEGIN OF cs_mode,
        "! processes, adds the key SUPPLIER and sets the partner
        ok         TYPE string VALUE `OK`,
        "! raises an exception with a previous one
        fail       TYPE string VALUE `FAIL`,
        "! raises an exception whose chain has its own text again further down
        repeat     TYPE string VALUE `REPEAT`,
        "! writes an interface TEST_IFM_WRITTEN, then raises
        write_fail TYPE string VALUE `WRITE_FAIL`,
        "! raises an exception that names the field CUSTOMER
        field      TYPE string VALUE `FIELD`,
        "! raises when the content is `bad`, processes any other content
        payload    TYPE string VALUE `PAYLOAD`,
      END OF cs_mode.

    CONSTANTS c_written TYPE string VALUE `TEST_IFM_WRITTEN`.

    DATA mode TYPE string.
    "! the content of the last message processed
    DATA payload TYPE string.
    "! the history of the last message processed, as the handler got it
    DATA history TYPE z2ui5_if_ifm_types=>ty_t_history.
    "! the number of messages processed
    DATA calls TYPE i.

    METHODS constructor
      IMPORTING
        !mode TYPE string.

ENDCLASS.


CLASS ltd_handler IMPLEMENTATION.

  METHOD constructor.
    me->mode = mode.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_handler~process.
    calls   = calls + 1.
    payload = message->payload( ).
    history = message->history( ).

    CASE mode.
      WHEN cs_mode-ok.
        message->add_key( name  = `SUPPLIER`
                          value = `Example AG` ).
        message->set_partner( `ACME GmbH` ).

      WHEN cs_mode-fail.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val      = `Order could not be posted`
            previous = NEW z2ui5_cx_ifm_error( `Customer 4711 does not exist` ).

      WHEN cs_mode-repeat.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val      = `Order could not be posted`
            previous = NEW z2ui5_cx_ifm_error( val      = `Customer 4711 does not exist`
                                               previous = NEW z2ui5_cx_ifm_error( `Order could not be posted` ) ).

      WHEN cs_mode-write_fail.
        z2ui5_cl_ifm_db=>interface_save( VALUE #( name = c_written ) ).
        message->add_key( name  = `WRITTEN`
                          value = `X` ).
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = `Failed after a write`.

      WHEN cs_mode-field.
        RAISE EXCEPTION TYPE lcx_field
          EXPORTING
            text  = `Customer 4711 does not exist`
            field = `CUSTOMER`.

      WHEN cs_mode-payload.
        IF payload = `bad`.
          RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
            EXPORTING
              val = `The content is bad`.
        ENDIF.

    ENDCASE.
  ENDMETHOD.

ENDCLASS.


"! Sets and clears the handlers of the tests, and what the tests store.
CLASS lth_double DEFINITION FINAL.

  PUBLIC SECTION.
    "! Registers an interface whose handler class is a test handler.
    CLASS-METHODS register
      IMPORTING
        !interface    TYPE string
        !mode         TYPE string
      RETURNING
        VALUE(result) TYPE REF TO ltd_handler.

    "! Removes the interface, its messages and every test handler, and commits.
    CLASS-METHODS clear
      IMPORTING
        !interface TYPE string.

ENDCLASS.


CLASS lth_double IMPLEMENTATION.

  METHOD register.
    DATA(lv_class) = |LTD_HANDLER_{ interface }|.
    result = NEW #( mode ).
    DELETE z2ui5_cl_ifm=>gt_double WHERE class = lv_class.
    INSERT VALUE #( class   = lv_class
                    handler = result ) INTO TABLE z2ui5_cl_ifm=>gt_double.
    z2ui5_cl_ifm=>register( VALUE #( name      = interface
                                     direction = z2ui5_if_ifm_types=>cs_direction-in
                                     handler   = lv_class ) ).
  ENDMETHOD.

  METHOD clear.
    DATA lt_range TYPE z2ui5_cl_ifm_db=>ty_r_id.

    LOOP AT z2ui5_cl_ifm_db=>message_ids_before( interface = interface
                                                 timestamp = '99991231235959' ) INTO DATA(lv_id).
      INSERT VALUE #( sign = `I` option = `EQ` low = lv_id ) INTO TABLE lt_range.
    ENDLOOP.
    z2ui5_cl_ifm_db=>message_delete( lt_range ).
    z2ui5_cl_ifm_db=>interface_delete( interface ).
    z2ui5_cl_ifm_db=>interface_delete( ltd_handler=>c_written ).
    CLEAR z2ui5_cl_ifm=>gt_double.
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

ENDCLASS.


"! The registry of interfaces.
CLASS ltcl_registry DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_REGISTRY`.

    METHODS setup.
    METHODS teardown.

    METHODS register_and_read          FOR TESTING.
    METHODS register_changes           FOR TESTING.
    METHODS register_without_name      FOR TESTING.
    METHODS register_name_too_long     FOR TESTING.
    METHODS register_wrong_direction   FOR TESTING.
    METHODS register_handler_unknown   FOR TESTING.
    METHODS register_handler_wrong     FOR TESTING.
    METHODS get_interface_unknown      FOR TESTING.
    METHODS get_interfaces             FOR TESTING.

ENDCLASS.


CLASS ltcl_registry IMPLEMENTATION.

  METHOD setup.
    z2ui5_cl_ifm_db=>interface_delete( c_interface ).
  ENDMETHOD.

  METHOD teardown.
    z2ui5_cl_ifm_db=>interface_delete( c_interface ).
  ENDMETHOD.

  METHOD register_and_read.
    z2ui5_cl_ifm=>register( VALUE #( name           = `test_registry`
                                     direction      = z2ui5_if_ifm_types=>cs_direction-out
                                     responsible    = `CLERK`
                                     retention_days = 30
                                     auth_group     = `SD`
                                     description    = `Invoices to Example AG` ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_s_interface( name           = c_interface
                                                                                        direction      = `OUT`
                                                                                        responsible    = `CLERK`
                                                                                        retention_days = 30
                                                                                        auth_group     = `SD`
                                                                                        description    = `Invoices to Example AG` )
                                        act = z2ui5_cl_ifm=>get_interface( `Test_Registry` ) ).
  ENDMETHOD.

  METHOD register_changes.
    z2ui5_cl_ifm=>register( VALUE #( name        = c_interface
                                     direction   = `IN`
                                     description = `First` ) ).
    z2ui5_cl_ifm=>register( VALUE #( name        = c_interface
                                     direction   = `IN`
                                     description = `Second` ) ).

    cl_abap_unit_assert=>assert_equals( exp = `Second`
                                        act = z2ui5_cl_ifm=>get_interface( c_interface )-description ).
  ENDMETHOD.

  METHOD register_without_name.
    TRY.
        z2ui5_cl_ifm=>register( VALUE #( direction = `IN` ) ).
        cl_abap_unit_assert=>fail( `an interface needs a name` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD register_name_too_long.
    " 31 characters - the field NAME has 30
    DATA(lv_name) = `TEST_REGISTRY_NAME_TOO_LONG_31C`.

    TRY.
        z2ui5_cl_ifm=>register( VALUE #( name      = lv_name
                                         direction = `IN` ) ).
        cl_abap_unit_assert=>fail( `a name longer than 30 characters is refused` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( lv_name ) ).
  ENDMETHOD.

  METHOD register_wrong_direction.
    TRY.
        z2ui5_cl_ifm=>register( VALUE #( name      = c_interface
                                         direction = `SIDEWAYS` ) ).
        cl_abap_unit_assert=>fail( `the direction is IN or OUT` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD register_handler_unknown.
    TRY.
        z2ui5_cl_ifm=>register( VALUE #( name      = c_interface
                                         direction = `IN`
                                         handler   = `ZCL_ACME_DOES_NOT_EXIST` ) ).
        cl_abap_unit_assert=>fail( `a handler class that does not exist is refused` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( c_interface ) ).
  ENDMETHOD.

  METHOD register_handler_wrong.
    TRY.
        z2ui5_cl_ifm=>register( VALUE #( name      = c_interface
                                         direction = `IN`
                                         handler   = `Z2UI5_CL_IFM_DB` ) ).
        cl_abap_unit_assert=>fail( `a class that is no handler is refused` ).
      CATCH z2ui5_cx_ifm_error INTO DATA(lx).
        cl_abap_unit_assert=>assert_char_cp( exp = `*Z2UI5_CL_IFM_DB*Z2UI5_IF_IFM_HANDLER*`
                                             act = lx->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD get_interface_unknown.
    TRY.
        z2ui5_cl_ifm=>get_interface( c_interface ).
        cl_abap_unit_assert=>fail( `an unknown interface raises` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD get_interfaces.
    z2ui5_cl_ifm=>register( VALUE #( name      = c_interface
                                     direction = `IN` ) ).

    DATA(lt_interface) = z2ui5_cl_ifm=>get_interfaces( ).

    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_interface[ name = c_interface ] ) ) ).
  ENDMETHOD.

ENDCLASS.


"! process( ): store, process, and the status of what happened.
CLASS ltcl_process DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_PROCESS`.

    METHODS setup.
    METHODS teardown.

    METHODS register_handler           FOR TESTING.
    METHODS processed                  FOR TESTING.
    METHODS failed_with_text           FOR TESTING.
    METHODS failed_text_once           FOR TESTING.
    METHODS failed_rolls_back          FOR TESTING.
    METHODS failed_with_field          FOR TESTING.
    METHODS failed_handler_not_created FOR TESTING.
    METHODS unknown_interface          FOR TESTING.
    METHODS interface_without_handler  FOR TESTING.

ENDCLASS.


CLASS ltcl_process IMPLEMENTATION.

  METHOD setup.
    lth_double=>clear( c_interface ).
  ENDMETHOD.

  METHOD teardown.
    lth_double=>clear( c_interface ).
  ENDMETHOD.

  METHOD register_handler.
    lth_double=>register( interface = c_interface
                          mode      = ltd_handler=>cs_mode-ok ).

    cl_abap_unit_assert=>assert_equals( exp = |LTD_HANDLER_{ c_interface }|
                                        act = z2ui5_cl_ifm=>get_interface( c_interface )-handler ).
  ENDMETHOD.

  METHOD processed.
    DATA(lo_handler) = lth_double=>register( interface = c_interface
                                             mode      = ltd_handler=>cs_mode-ok ).

    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{"order":"4500000001"}`
                                         key       = `4500000001` ).

    cl_abap_unit_assert=>assert_equals( exp = 32
                                        act = strlen( lv_id ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500000001"}`
                                        act = lo_handler->payload ).
    " the handler sees the history so far
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_handler->history ) ).

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `IN`
                                        act = ls_row-direction ).
    cl_abap_unit_assert=>assert_equals( exp = `ACME GmbH`
                                        act = ls_row-partner ).
    cl_abap_unit_assert=>assert_initial( ls_row-error ).
    cl_abap_unit_assert=>assert_not_initial( ls_row-timestamp ).

    DATA(lt_key) = z2ui5_cl_ifm_db=>key_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_key ) ).
    cl_abap_unit_assert=>assert_equals( exp = `4500000001`
                                        act = lt_key[ name = `KEY` ]-value ).
    cl_abap_unit_assert=>assert_equals( exp = `Example AG`
                                        act = lt_key[ name = `SUPPLIER` ]-value ).

    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500000001"}`
                                        act = z2ui5_cl_ifm_db=>content_read( id      = lv_id
                                                                             version = 1 )-payload ).

    DATA(lt_history) = z2ui5_cl_ifm_db=>history_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_history ) ).
    cl_abap_unit_assert=>assert_equals( exp = `RECEIVED`
                                        act = lt_history[ 1 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = lt_history[ 2 ]-action ).
  ENDMETHOD.

  METHOD failed_with_text.
    lth_double=>register( interface = c_interface
                          mode      = ltd_handler=>cs_mode-fail ).

    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}`
                                         partner   = `ACME GmbH` ).

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Order could not be posted; Customer 4711 does not exist`
                                        act = ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `ACME GmbH`
                                        act = ls_row-partner ).
    cl_abap_unit_assert=>assert_initial( ls_row-error_field ).

    DATA(lt_history) = z2ui5_cl_ifm_db=>history_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = lt_history[ 2 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row-error
                                        act = lt_history[ 2 ]-text ).
  ENDMETHOD.

  METHOD failed_rolls_back.
    lth_double=>register( interface = c_interface
                          mode      = ltd_handler=>cs_mode-write_fail ).

    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}` ).

    " what the handler wrote is gone ...
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( ltd_handler=>c_written ) ).
    " ... the message is kept, with its status and the keys the handler added
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = z2ui5_cl_ifm_db=>message_read( lv_id )-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Failed after a write`
                                        act = z2ui5_cl_ifm_db=>message_read( lv_id )-error ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm_db=>key_read( lv_id ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm_db=>content_read_all( lv_id ) ) ).
  ENDMETHOD.

  METHOD failed_text_once.
    lth_double=>register( interface = c_interface
                          mode      = ltd_handler=>cs_mode-repeat ).

    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}` ).

    " the text of the chain each once, though not one after the other
    cl_abap_unit_assert=>assert_equals( exp = `Order could not be posted; Customer 4711 does not exist`
                                        act = z2ui5_cl_ifm_db=>message_read( lv_id )-error ).
  ENDMETHOD.

  METHOD failed_with_field.
    lth_double=>register( interface = c_interface
                          mode      = ltd_handler=>cs_mode-field ).

    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}` ).

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 4711 does not exist`
                                        act = ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `CUSTOMER`
                                        act = ls_row-error_field ).
  ENDMETHOD.

  METHOD failed_handler_not_created.
    z2ui5_cl_ifm_db=>interface_save( VALUE #( name          = c_interface
                                              direction     = `IN`
                                              handler_class = `ZCL_ACME_GONE` ) ).

    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}` ).

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `The handler class ZCL_ACME_GONE cannot be created*`
                                         act = ls_row-error ).
  ENDMETHOD.

  METHOD unknown_interface.
    TRY.
        z2ui5_cl_ifm=>process( interface = c_interface
                               payload   = `{}` ).
        cl_abap_unit_assert=>fail( `an unknown interface raises` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD interface_without_handler.
    z2ui5_cl_ifm=>register( VALUE #( name      = c_interface
                                     direction = `OUT` ) ).
    TRY.
        z2ui5_cl_ifm=>process( interface = c_interface
                               payload   = `{}` ).
        cl_abap_unit_assert=>fail( `an interface without a handler raises` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>message_ids_before( interface = c_interface
                                                                              timestamp = '99991231235959' ) ).
  ENDMETHOD.

ENDCLASS.


"! log( ): a message stored with the caller's LUW.
CLASS ltcl_log DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_LOG`.

    METHODS setup.
    METHODS teardown.

    METHODS processed          FOR TESTING.
    METHODS failed             FOR TESTING.
    METHODS without_commit     FOR TESTING.
    METHODS wrong_status       FOR TESTING.
    METHODS unknown_interface  FOR TESTING.

ENDCLASS.


CLASS ltcl_log IMPLEMENTATION.

  METHOD setup.
    lth_double=>clear( c_interface ).
    z2ui5_cl_ifm=>register( VALUE #( name      = c_interface
                                     direction = z2ui5_if_ifm_types=>cs_direction-out ) ).
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

  METHOD teardown.
    lth_double=>clear( c_interface ).
  ENDMETHOD.

  METHOD processed.
    DATA(lv_id) = z2ui5_cl_ifm=>log( interface = c_interface
                                     payload   = `<invoice/>`
                                     key       = `90000001`
                                     partner   = `Example AG` ).

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `OUT`
                                        act = ls_row-direction ).
    cl_abap_unit_assert=>assert_equals( exp = `Example AG`
                                        act = ls_row-partner ).
    cl_abap_unit_assert=>assert_equals( exp = `<invoice/>`
                                        act = z2ui5_cl_ifm_db=>content_read( id      = lv_id
                                                                             version = 1 )-payload ).
    DATA(lt_key) = z2ui5_cl_ifm_db=>key_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `90000001`
                                        act = lt_key[ 1 ]-value ).
    DATA(lt_history) = z2ui5_cl_ifm_db=>history_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `LOGGED`
                                        act = lt_history[ 1 ]-action ).
  ENDMETHOD.

  METHOD failed.
    DATA(lv_id) = z2ui5_cl_ifm=>log( interface   = c_interface
                                     payload     = `<invoice/>`
                                     status      = z2ui5_if_ifm_types=>cs_status-failed
                                     error       = `Recipient Example AG is not reachable`
                                     error_field = `RECIPIENT` ).

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Recipient Example AG is not reachable`
                                        act = ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `RECIPIENT`
                                        act = ls_row-error_field ).
    DATA(lt_history) = z2ui5_cl_ifm_db=>history_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row-error
                                        act = lt_history[ 1 ]-text ).
  ENDMETHOD.

  METHOD without_commit.
    DATA(lv_id) = z2ui5_cl_ifm=>log( interface = c_interface
                                     payload   = `<invoice/>` ).

    " the caller's rollback takes the message with it
    z2ui5_cl_ifm_context=>db_rollback( ).

    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>message_read( lv_id ) ).
  ENDMETHOD.

  METHOD wrong_status.
    TRY.
        z2ui5_cl_ifm=>log( interface = c_interface
                           payload   = `<invoice/>`
                           status    = `LOST` ).
        cl_abap_unit_assert=>fail( `the status is RECEIVED, PROCESSED or FAILED` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD unknown_interface.
    TRY.
        z2ui5_cl_ifm=>log( interface = `TEST_LOG_UNKNOWN`
                           payload   = `<invoice/>` ).
        cl_abap_unit_assert=>fail( `an unknown interface raises` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


"! restart( ) and restart_many( ): a failed message processed again.
CLASS ltcl_restart DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_RESTART`.

    DATA mo_handler TYPE REF TO ltd_handler.

    METHODS setup.
    METHODS teardown.

    METHODS failed_message
      RETURNING
        VALUE(result) TYPE string.

    METHODS restart_processed     FOR TESTING.
    METHODS restart_twice_raises  FOR TESTING.
    METHODS restart_fails_again   FOR TESTING.
    METHODS restart_unknown       FOR TESTING.
    METHODS restart_many          FOR TESTING.

ENDCLASS.


CLASS ltcl_restart IMPLEMENTATION.

  METHOD setup.
    lth_double=>clear( c_interface ).
    mo_handler = lth_double=>register( interface = c_interface
                                       mode      = ltd_handler=>cs_mode-fail ).
  ENDMETHOD.

  METHOD teardown.
    lth_double=>clear( c_interface ).
  ENDMETHOD.

  METHOD failed_message.
    result = z2ui5_cl_ifm=>process( interface = c_interface
                                    payload   = `{"customer":"4711"}` ).
  ENDMETHOD.

  METHOD restart_processed.
    DATA(lv_id) = failed_message( ).
    mo_handler->mode = ltd_handler=>cs_mode-ok.

    z2ui5_cl_ifm=>restart( lv_id ).

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_initial( ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `{"customer":"4711"}`
                                        act = mo_handler->payload ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_handler->calls ).

    DATA(lt_history) = z2ui5_cl_ifm_db=>history_read( lv_id ).
    DATA(lt_action) = VALUE string_table( FOR ls_history IN lt_history ( CONV #( ls_history-action ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( `RECEIVED` ) ( `FAILED` ) ( `RESTARTED` ) ( `PROCESSED` ) )
                                        act = lt_action ).
    " the handler sees the history up to the restart
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( mo_handler->history ) ).
  ENDMETHOD.

  METHOD restart_twice_raises.
    DATA(lv_id) = failed_message( ).
    mo_handler->mode = ltd_handler=>cs_mode-ok.
    z2ui5_cl_ifm=>restart( lv_id ).

    TRY.
        z2ui5_cl_ifm=>restart( lv_id ).
        cl_abap_unit_assert=>fail( `a processed message is not restarted` ).
      CATCH z2ui5_cx_ifm_error INTO DATA(lx).
        cl_abap_unit_assert=>assert_char_cp( exp = `*PROCESSED*`
                                             act = lx->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_handler->calls ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( z2ui5_cl_ifm_db=>history_read( lv_id ) ) ).
  ENDMETHOD.

  METHOD restart_fails_again.
    DATA(lv_id) = failed_message( ).
    mo_handler->mode = ltd_handler=>cs_mode-field.

    z2ui5_cl_ifm=>restart( lv_id ).

    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 4711 does not exist`
                                        act = ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `CUSTOMER`
                                        act = ls_row-error_field ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( z2ui5_cl_ifm_db=>history_read( lv_id ) ) ).
  ENDMETHOD.

  METHOD restart_unknown.
    TRY.
        z2ui5_cl_ifm=>restart( `00000000000000000000000000NOWHERE` ).
        cl_abap_unit_assert=>fail( `a message that is not stored here is not restarted` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD restart_many.
    DATA(lv_id_1) = failed_message( ).
    DATA(lv_id_2) = failed_message( ).
    mo_handler->mode = ltd_handler=>cs_mode-ok.
    z2ui5_cl_ifm=>restart( lv_id_2 ).
    DATA(lv_id_3) = failed_message( ).

    DATA(lt_result) = z2ui5_cl_ifm=>restart_many( VALUE #( ( lv_id_1 ) ( lv_id_2 ) ( lv_id_3 ) ( `00000000000000000000000000NOWHERE` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_result ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_s_restart( id        = lv_id_1
                                                                                      processed = abap_true
                                                                                      status    = `PROCESSED` )
                                        act = lt_result[ 1 ] ).
    " processed already: not restarted, and said why
    cl_abap_unit_assert=>assert_equals( exp = lv_id_2
                                        act = lt_result[ 2 ]-id ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_result[ 2 ]-processed ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*only a failed message*`
                                         act = lt_result[ 2 ]-error ).
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = lt_result[ 3 ]-processed ).
    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = lt_result[ 4 ]-processed ).
    cl_abap_unit_assert=>assert_initial( lt_result[ 4 ]-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*not stored here*`
                                         act = lt_result[ 4 ]-error ).
  ENDMETHOD.

ENDCLASS.


"! change_payload( ): a new content version of a failed message.
CLASS ltcl_change DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_CHANGE`.

    DATA mo_handler TYPE REF TO ltd_handler.

    METHODS setup.
    METHODS teardown.

    METHODS new_version            FOR TESTING.
    METHODS restart_takes_new      FOR TESTING.
    METHODS processed_not_changed  FOR TESTING.
    METHODS unknown_not_changed    FOR TESTING.

ENDCLASS.


CLASS ltcl_change IMPLEMENTATION.

  METHOD setup.
    lth_double=>clear( c_interface ).
    mo_handler = lth_double=>register( interface = c_interface
                                       mode      = ltd_handler=>cs_mode-payload ).
  ENDMETHOD.

  METHOD teardown.
    lth_double=>clear( c_interface ).
  ENDMETHOD.

  METHOD new_version.
    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `bad` ).

    DATA(lv_version) = z2ui5_cl_ifm=>change_payload( message_id = lv_id
                                                     payload    = `good` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lv_version ).
    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_row-version ).
    " still failed: a change does not process
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_row-status ).

    DATA(lt_content) = z2ui5_cl_ifm_db=>content_read_all( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_content ) ).
    cl_abap_unit_assert=>assert_equals( exp = `bad`
                                        act = lt_content[ 1 ]-payload ).
    cl_abap_unit_assert=>assert_equals( exp = `good`
                                        act = lt_content[ 2 ]-payload ).
    cl_abap_unit_assert=>assert_not_initial( lt_content[ 2 ]-timestamp ).

    DATA(lt_history) = z2ui5_cl_ifm_db=>history_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `CHANGED`
                                        act = lt_history[ lines( lt_history ) ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `Version 2`
                                        act = lt_history[ lines( lt_history ) ]-text ).
  ENDMETHOD.

  METHOD restart_takes_new.
    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `bad` ).
    z2ui5_cl_ifm=>change_payload( message_id = lv_id
                                  payload    = `good` ).

    z2ui5_cl_ifm=>restart( lv_id ).

    cl_abap_unit_assert=>assert_equals( exp = `good`
                                        act = mo_handler->payload ).
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = z2ui5_cl_ifm_db=>message_read( lv_id )-status ).
  ENDMETHOD.

  METHOD processed_not_changed.
    DATA(lv_id) = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `good` ).
    TRY.
        z2ui5_cl_ifm=>change_payload( message_id = lv_id
                                      payload    = `other` ).
        cl_abap_unit_assert=>fail( `only a failed message is changed` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm_db=>content_read_all( lv_id ) ) ).
  ENDMETHOD.

  METHOD unknown_not_changed.
    TRY.
        z2ui5_cl_ifm=>change_payload( message_id = `00000000000000000000000000NOWHERE`
                                      payload    = `other` ).
        cl_abap_unit_assert=>fail( `a message that is not stored here is not changed` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


"! search( ), count( ) and read( ).
CLASS ltcl_search DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_SEARCH`.
    CONSTANTS c_other     TYPE string VALUE `TEST_SEARCH_OTHER`.

    "! the messages of c_interface, oldest first
    DATA mt_id TYPE string_table.

    METHODS setup.
    METHODS teardown.

    METHODS message
      IMPORTING
        !status       TYPE string
        !timestamp    TYPE timestamp
        key_name      TYPE string
        key_value     TYPE string
      RETURNING
        VALUE(result) TYPE string.

    METHODS ids
      IMPORTING
        !messages     TYPE z2ui5_if_ifm_types=>ty_t_message
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS by_interface_newest_first FOR TESTING.
    METHODS by_status                 FOR TESTING.
    METHODS by_time                   FOR TESTING.
    METHODS by_key                    FOR TESTING.
    METHODS paging                    FOR TESTING.
    METHODS count_per_status          FOR TESTING.
    METHODS read_with_everything      FOR TESTING.
    METHODS read_unknown              FOR TESTING.

ENDCLASS.


CLASS ltcl_search IMPLEMENTATION.

  METHOD setup.
    lth_double=>clear( c_interface ).
    lth_double=>clear( c_other ).
    z2ui5_cl_ifm=>register( VALUE #( name = c_interface direction = `OUT` ) ).
    z2ui5_cl_ifm=>register( VALUE #( name = c_other direction = `OUT` ) ).

    mt_id = VALUE #( ( message( status    = `PROCESSED`
                                timestamp = '20261201100000'
                                key_name  = `ORDER`
                                key_value = `4500000001` ) )
                     ( message( status    = `FAILED`
                                timestamp = '20261202100000'
                                key_name  = `ORDER`
                                key_value = `4500000002` ) )
                     ( message( status    = `FAILED`
                                timestamp = '20261203100000'
                                key_name  = `SUPPLIER`
                                key_value = `4711` ) )
                     ( message( status    = `RECEIVED`
                                timestamp = '20261204100000'
                                key_name  = `ORDER`
                                key_value = `4600000001` ) ) ).
    z2ui5_cl_ifm=>log( interface = c_other
                       payload   = `{}`
                       status    = `FAILED` ).
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

  METHOD teardown.
    lth_double=>clear( c_interface ).
    lth_double=>clear( c_other ).
  ENDMETHOD.

  METHOD message.
    result = z2ui5_cl_ifm=>log( interface = c_interface
                                payload   = |\{"{ key_name }":"{ key_value }"\}|
                                status    = status
                                partner   = `ACME GmbH` ).
    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( result ).
    ls_row-timestamp = timestamp.
    z2ui5_cl_ifm_db=>message_update( ls_row ).
    z2ui5_cl_ifm_db=>key_save( id    = result
                               t_key = VALUE #( ( name = key_name value = key_value ) ) ).
  ENDMETHOD.

  METHOD ids.
    LOOP AT messages REFERENCE INTO DATA(lr_message).
      INSERT lr_message->id INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD by_interface_newest_first.
    DATA(lt_message) = z2ui5_cl_ifm=>search( VALUE #( interface = `test_search` ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( mt_id[ 4 ] ) ( mt_id[ 3 ] ) ( mt_id[ 2 ] ) ( mt_id[ 1 ] ) )
                                        act = ids( lt_message ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_s_message( id        = mt_id[ 3 ]
                                                                                      interface = c_interface
                                                                                      direction = `OUT`
                                                                                      status    = `FAILED`
                                                                                      partner   = `ACME GmbH`
                                                                                      timestamp = '20261203100000'
                                                                                      source    = `STORED` )
                                        act = lt_message[ 2 ] ).
  ENDMETHOD.

  METHOD by_status.
    DATA(lt_message) = z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                      status    = `failed` ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE string_table( ( mt_id[ 3 ] ) ( mt_id[ 2 ] ) )
                                        act = ids( lt_message ) ).
  ENDMETHOD.

  METHOD by_time.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( mt_id[ 3 ] ) ( mt_id[ 2 ] ) )
        act = ids( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                  from      = '20261202000000'
                                                  to        = '20261203235959' ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( mt_id[ 4 ] ) ( mt_id[ 3 ] ) )
        act = ids( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                  from      = '20261203000000' ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( mt_id[ 1 ] ) )
        act = ids( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                  to        = '20261201235959' ) ) ) ).
  ENDMETHOD.

  METHOD by_key.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( mt_id[ 2 ] ) )
        act = ids( z2ui5_cl_ifm=>search( VALUE #( key_name  = `order`
                                                  key_value = `4500000002` ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( mt_id[ 2 ] ) ( mt_id[ 1 ] ) )
        act = ids( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                  key_value = `45*` ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( mt_id[ 3 ] ) )
        act = ids( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                  key_value = `4711` ) ) ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                                        key_value = `NOWHERE` ) ) ).
  ENDMETHOD.

  METHOD paging.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( mt_id[ 4 ] ) ( mt_id[ 3 ] ) )
        act = ids( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                  max_rows  = 2 ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( mt_id[ 2 ] ) ( mt_id[ 1 ] ) )
        act = ids( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                  max_rows  = 2
                                                  offset    = 2 ) ) ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface
                                                                        max_rows  = 2
                                                                        offset    = 4 ) ) ).
  ENDMETHOD.

  METHOD count_per_status.
    DATA(lt_expected) = VALUE z2ui5_if_ifm_types=>ty_t_count( ( status = `RECEIVED`  count = 1 )
                                                              ( status = `PROCESSED` count = 1 )
                                                              ( status = `FAILED`    count = 2 ) ).

    cl_abap_unit_assert=>assert_equals( exp = lt_expected
                                        act = z2ui5_cl_ifm=>count( VALUE #( interface = c_interface ) ) ).
    " the status of the filter is what the numbers choose - it does not count
    cl_abap_unit_assert=>assert_equals( exp = lt_expected
                                        act = z2ui5_cl_ifm=>count( VALUE #( interface = c_interface
                                                                            status    = `FAILED`
                                                                            max_rows  = 1 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_t_count( ( status = `RECEIVED`  count = 0 )
                                                                                    ( status = `PROCESSED` count = 1 )
                                                                                    ( status = `FAILED`    count = 1 ) )
                                        act = z2ui5_cl_ifm=>count( VALUE #( interface = c_interface
                                                                            key_value = `45*` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_t_count( ( status = `RECEIVED`  count = 0 )
                                                                                    ( status = `PROCESSED` count = 0 )
                                                                                    ( status = `FAILED`    count = 0 ) )
                                        act = z2ui5_cl_ifm=>count( VALUE #( key_value = `NOWHERE` ) ) ).
  ENDMETHOD.

  METHOD read_with_everything.
    DATA(lv_id) = mt_id[ 2 ].
    z2ui5_cl_ifm=>change_payload( message_id = lv_id
                                  payload    = `{"ORDER":"4500000003"}` ).

    DATA(ls_detail) = z2ui5_cl_ifm=>read( lv_id ).

    cl_abap_unit_assert=>assert_equals( exp = lv_id
                                        act = ls_detail-message-id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_detail-message-status ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_t_key( ( name = `ORDER` value = `4500000002` ) )
                                        act = ls_detail-t_key ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_detail-t_content ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"ORDER":"4500000002"}`
                                        act = ls_detail-t_content[ 1 ]-payload ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_detail-t_content[ 2 ]-version ).
    cl_abap_unit_assert=>assert_not_initial( ls_detail-t_content[ 2 ]-user ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_detail-t_history ) ).
    cl_abap_unit_assert=>assert_equals( exp = `LOGGED`
                                        act = ls_detail-t_history[ 1 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `CHANGED`
                                        act = ls_detail-t_history[ 2 ]-action ).
  ENDMETHOD.

  METHOD read_unknown.
    TRY.
        z2ui5_cl_ifm=>read( `00000000000000000000000000NOWHERE` ).
        cl_abap_unit_assert=>fail( `a message that is not stored here raises` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


"! delete_before( ): the clean-up of an interface.
CLASS ltcl_delete DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_DELETE`.
    CONSTANTS c_other     TYPE string VALUE `TEST_DELETE_OTHER`.

    "! the messages of c_interface, oldest first
    DATA mt_id TYPE string_table.
    DATA mv_other TYPE string.

    METHODS setup.
    METHODS teardown.

    METHODS message
      IMPORTING
        !interface    TYPE string
        !timestamp    TYPE timestamp
      RETURNING
        VALUE(result) TYPE string.

    METHODS deletes_older         FOR TESTING.
    METHODS deletes_in_packages   FOR TESTING.
    METHODS deletes_nothing       FOR TESTING.

ENDCLASS.


CLASS ltcl_delete IMPLEMENTATION.

  METHOD setup.
    lth_double=>clear( c_interface ).
    lth_double=>clear( c_other ).
    z2ui5_cl_ifm=>register( VALUE #( name = c_interface direction = `IN` ) ).
    z2ui5_cl_ifm=>register( VALUE #( name = c_other direction = `IN` ) ).

    mt_id = VALUE #( ( message( interface = c_interface
                                timestamp = '20261101100000' ) )
                     ( message( interface = c_interface
                                timestamp = '20261102100000' ) )
                     ( message( interface = c_interface
                                timestamp = '20261103100000' ) )
                     ( message( interface = c_interface
                                timestamp = '20261210100000' ) ) ).
    mv_other = message( interface = c_other
                        timestamp = '20261101100000' ).
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

  METHOD teardown.
    lth_double=>clear( c_interface ).
    lth_double=>clear( c_other ).
  ENDMETHOD.

  METHOD message.
    result = z2ui5_cl_ifm=>log( interface = interface
                                payload   = `{}`
                                key       = `4500000001` ).
    DATA(ls_row) = z2ui5_cl_ifm_db=>message_read( result ).
    ls_row-timestamp = timestamp.
    z2ui5_cl_ifm_db=>message_update( ls_row ).
  ENDMETHOD.

  METHOD deletes_older.
    DATA(lv_count) = z2ui5_cl_ifm=>delete_before( interface = `test_delete`
                                                  timestamp = '20261201000000' ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lv_count ).
    LOOP AT mt_id INTO DATA(lv_id) TO 3.
      cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>message_read( lv_id ) ).
      cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>key_read( lv_id ) ).
      cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>content_read_all( lv_id ) ).
      cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>history_read( lv_id ) ).
    ENDLOOP.
    " the newer one and the one of another interface stay, with what belongs to them
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>message_read( mt_id[ 4 ] ) ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>key_read( mt_id[ 4 ] ) ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>message_read( mv_other ) ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>history_read( mv_other ) ).
  ENDMETHOD.

  METHOD deletes_in_packages.
    DATA(lv_count) = z2ui5_cl_ifm=>delete_before( interface    = c_interface
                                                  timestamp    = '20261201000000'
                                                  package_size = 2 ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lv_count ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface ) ) ) ).
  ENDMETHOD.

  METHOD deletes_nothing.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = z2ui5_cl_ifm=>delete_before( interface = c_interface
                                                                           timestamp = '20261101000000' ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( z2ui5_cl_ifm=>search( VALUE #( interface = c_interface ) ) ) ).
  ENDMETHOD.

ENDCLASS.
