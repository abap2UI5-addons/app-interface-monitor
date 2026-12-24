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
        DATA temp1 TYPE REF TO z2ui5_cx_ifm_error.
        CREATE OBJECT temp1 TYPE z2ui5_cx_ifm_error EXPORTING VAL = `Customer 4711 does not exist`.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val      = `Order could not be posted`
            previous = temp1.

      WHEN cs_mode-repeat.
        DATA temp2 TYPE REF TO z2ui5_cx_ifm_error.
        DATA temp4 TYPE REF TO z2ui5_cx_ifm_error.
        CREATE OBJECT temp4 TYPE z2ui5_cx_ifm_error EXPORTING VAL = `Order could not be posted`.
        CREATE OBJECT temp2 TYPE z2ui5_cx_ifm_error EXPORTING val = `Customer 4711 does not exist` previous = temp4.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val      = `Order could not be posted`
            previous = temp2.

      WHEN cs_mode-write_fail.
        DATA temp3 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
        CLEAR temp3.
        temp3-name = c_written.
        z2ui5_cl_ifm_db=>interface_save( temp3 ).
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
    DATA lv_class TYPE string.
    lv_class = |LTD_HANDLER_{ interface }|.
    CREATE OBJECT result EXPORTING MODE = mode.
    DELETE z2ui5_cl_ifm=>gt_double WHERE class = lv_class.
    DATA temp4 TYPE z2ui5_cl_ifm=>ty_s_double.
    CLEAR temp4.
    temp4-class = lv_class.
    temp4-handler = result.
    INSERT temp4 INTO TABLE z2ui5_cl_ifm=>gt_double.
    DATA temp5 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp5.
    temp5-name = interface.
    temp5-direction = z2ui5_if_ifm_types=>cs_direction-in.
    temp5-handler = lv_class.
    z2ui5_cl_ifm=>register( temp5 ).
  ENDMETHOD.

  METHOD clear.
    DATA lt_range TYPE z2ui5_cl_ifm_db=>ty_r_id.

    DATA temp6 TYPE z2ui5_cl_ifm_db=>ty_t_id.
    temp6 = z2ui5_cl_ifm_db=>message_ids_before( interface = interface timestamp = '99991231235959' ).
    DATA lv_id LIKE LINE OF temp6.
    LOOP AT temp6 INTO lv_id.
      DATA temp7 LIKE LINE OF lt_range.
      CLEAR temp7.
      temp7-sign = `I`.
      temp7-option = `EQ`.
      temp7-low = lv_id.
      INSERT temp7 INTO TABLE lt_range.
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
    DATA temp8 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp8.
    temp8-name = `test_registry`.
    temp8-direction = z2ui5_if_ifm_types=>cs_direction-out.
    temp8-responsible = `CLERK`.
    temp8-retention_days = 30.
    temp8-auth_group = `SD`.
    temp8-description = `Invoices to Example AG`.
    z2ui5_cl_ifm=>register( temp8 ).

    DATA temp9 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp9.
    temp9-name = c_interface.
    temp9-direction = `OUT`.
    temp9-responsible = `CLERK`.
    temp9-retention_days = 30.
    temp9-auth_group = `SD`.
    temp9-description = `Invoices to Example AG`.
    cl_abap_unit_assert=>assert_equals( exp = temp9
                                        act = z2ui5_cl_ifm=>get_interface( `Test_Registry` ) ).
  ENDMETHOD.

  METHOD register_changes.
    DATA temp10 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp10.
    temp10-name = c_interface.
    temp10-direction = `IN`.
    temp10-description = `First`.
    z2ui5_cl_ifm=>register( temp10 ).
    DATA temp11 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp11.
    temp11-name = c_interface.
    temp11-direction = `IN`.
    temp11-description = `Second`.
    z2ui5_cl_ifm=>register( temp11 ).

    cl_abap_unit_assert=>assert_equals( exp = `Second`
                                        act = z2ui5_cl_ifm=>get_interface( c_interface )-description ).
  ENDMETHOD.

  METHOD register_without_name.
    TRY.
        DATA temp12 TYPE z2ui5_if_ifm_types=>ty_s_interface.
        CLEAR temp12.
        temp12-direction = `IN`.
        z2ui5_cl_ifm=>register( temp12 ).
        cl_abap_unit_assert=>fail( `an interface needs a name` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD register_name_too_long.
    " 31 characters - the field NAME has 30
    DATA lv_name TYPE string.
    lv_name = `TEST_REGISTRY_NAME_TOO_LONG_31C`.

    TRY.
        DATA temp13 TYPE z2ui5_if_ifm_types=>ty_s_interface.
        CLEAR temp13.
        temp13-name = lv_name.
        temp13-direction = `IN`.
        z2ui5_cl_ifm=>register( temp13 ).
        cl_abap_unit_assert=>fail( `a name longer than 30 characters is refused` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( lv_name ) ).
  ENDMETHOD.

  METHOD register_wrong_direction.
    TRY.
        DATA temp14 TYPE z2ui5_if_ifm_types=>ty_s_interface.
        CLEAR temp14.
        temp14-name = c_interface.
        temp14-direction = `SIDEWAYS`.
        z2ui5_cl_ifm=>register( temp14 ).
        cl_abap_unit_assert=>fail( `the direction is IN or OUT` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD register_handler_unknown.
    TRY.
        DATA temp15 TYPE z2ui5_if_ifm_types=>ty_s_interface.
        CLEAR temp15.
        temp15-name = c_interface.
        temp15-direction = `IN`.
        temp15-handler = `ZCL_ACME_DOES_NOT_EXIST`.
        z2ui5_cl_ifm=>register( temp15 ).
        cl_abap_unit_assert=>fail( `a handler class that does not exist is refused` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( c_interface ) ).
  ENDMETHOD.

  METHOD register_handler_wrong.
    TRY.
        DATA temp16 TYPE z2ui5_if_ifm_types=>ty_s_interface.
        CLEAR temp16.
        temp16-name = c_interface.
        temp16-direction = `IN`.
        temp16-handler = `Z2UI5_CL_IFM_DB`.
        z2ui5_cl_ifm=>register( temp16 ).
        cl_abap_unit_assert=>fail( `a class that is no handler is refused` ).
        DATA lx TYPE REF TO z2ui5_cx_ifm_error.
      CATCH z2ui5_cx_ifm_error INTO lx.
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
    DATA temp17 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp17.
    temp17-name = c_interface.
    temp17-direction = `IN`.
    z2ui5_cl_ifm=>register( temp17 ).

    DATA lt_interface TYPE z2ui5_if_ifm_types=>ty_t_interface.
    lt_interface = z2ui5_cl_ifm=>get_interfaces( ).

    DATA temp1 TYPE xsdboolean.
    DATA temp2 LIKE sy-subrc.
    READ TABLE lt_interface WITH KEY name = c_interface TRANSPORTING NO FIELDS.
    temp2 = sy-subrc.
    temp1 = boolc( temp2 = 0 ).
    cl_abap_unit_assert=>assert_true( temp1 ).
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
    DATA lo_handler TYPE REF TO ltd_handler.
    lo_handler = lth_double=>register( interface = c_interface
                                             mode      = ltd_handler=>cs_mode-ok ).

    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{"order":"4500000001"}`
                                         key       = `4500000001` ).

    cl_abap_unit_assert=>assert_equals( exp = 32
                                        act = strlen( lv_id ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500000001"}`
                                        act = lo_handler->payload ).
    " the handler sees the history so far
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_handler->history ) ).

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `IN`
                                        act = ls_row-direction ).
    cl_abap_unit_assert=>assert_equals( exp = `ACME GmbH`
                                        act = ls_row-partner ).
    cl_abap_unit_assert=>assert_initial( ls_row-error ).
    cl_abap_unit_assert=>assert_not_initial( ls_row-timestamp ).

    DATA lt_key TYPE z2ui5_cl_ifm_db=>ty_t_key.
    lt_key = z2ui5_cl_ifm_db=>key_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_key ) ).
    FIELD-SYMBOLS <temp18> LIKE LINE OF lt_key.
    DATA temp19 LIKE sy-tabix.
    temp19 = sy-tabix.
    READ TABLE lt_key WITH KEY name = `KEY` ASSIGNING <temp18>.
    sy-tabix = temp19.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `4500000001`
                                        act = <temp18>-value ).
    FIELD-SYMBOLS <temp20> LIKE LINE OF lt_key.
    DATA temp21 LIKE sy-tabix.
    temp21 = sy-tabix.
    READ TABLE lt_key WITH KEY name = `SUPPLIER` ASSIGNING <temp20>.
    sy-tabix = temp21.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Example AG`
                                        act = <temp20>-value ).

    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500000001"}`
                                        act = z2ui5_cl_ifm_db=>content_read( id      = lv_id
                                                                             version = 1 )-payload ).

    DATA lt_history TYPE z2ui5_cl_ifm_db=>ty_t_history.
    lt_history = z2ui5_cl_ifm_db=>history_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_history ) ).
    FIELD-SYMBOLS <temp22> LIKE LINE OF lt_history.
    DATA temp23 LIKE sy-tabix.
    temp23 = sy-tabix.
    READ TABLE lt_history INDEX 1 ASSIGNING <temp22>.
    sy-tabix = temp23.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `RECEIVED`
                                        act = <temp22>-action ).
    FIELD-SYMBOLS <temp24> LIKE LINE OF lt_history.
    DATA temp25 LIKE sy-tabix.
    temp25 = sy-tabix.
    READ TABLE lt_history INDEX 2 ASSIGNING <temp24>.
    sy-tabix = temp25.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = <temp24>-action ).
  ENDMETHOD.

  METHOD failed_with_text.
    lth_double=>register( interface = c_interface
                          mode      = ltd_handler=>cs_mode-fail ).

    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}`
                                         partner   = `ACME GmbH` ).

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Order could not be posted; Customer 4711 does not exist`
                                        act = ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `ACME GmbH`
                                        act = ls_row-partner ).
    cl_abap_unit_assert=>assert_initial( ls_row-error_field ).

    DATA lt_history TYPE z2ui5_cl_ifm_db=>ty_t_history.
    lt_history = z2ui5_cl_ifm_db=>history_read( lv_id ).
    FIELD-SYMBOLS <temp26> LIKE LINE OF lt_history.
    DATA temp27 LIKE sy-tabix.
    temp27 = sy-tabix.
    READ TABLE lt_history INDEX 2 ASSIGNING <temp26>.
    sy-tabix = temp27.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = <temp26>-action ).
    FIELD-SYMBOLS <temp28> LIKE LINE OF lt_history.
    DATA temp29 LIKE sy-tabix.
    temp29 = sy-tabix.
    READ TABLE lt_history INDEX 2 ASSIGNING <temp28>.
    sy-tabix = temp29.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = ls_row-error
                                        act = <temp28>-text ).
  ENDMETHOD.

  METHOD failed_rolls_back.
    lth_double=>register( interface = c_interface
                          mode      = ltd_handler=>cs_mode-write_fail ).

    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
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

    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}` ).

    " the text of the chain each once, though not one after the other
    cl_abap_unit_assert=>assert_equals( exp = `Order could not be posted; Customer 4711 does not exist`
                                        act = z2ui5_cl_ifm_db=>message_read( lv_id )-error ).
  ENDMETHOD.

  METHOD failed_with_field.
    lth_double=>register( interface = c_interface
                          mode      = ltd_handler=>cs_mode-field ).

    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}` ).

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 4711 does not exist`
                                        act = ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `CUSTOMER`
                                        act = ls_row-error_field ).
  ENDMETHOD.

  METHOD failed_handler_not_created.
    DATA temp30 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp30.
    temp30-name = c_interface.
    temp30-direction = `IN`.
    temp30-handler_class = `ZCL_ACME_GONE`.
    z2ui5_cl_ifm_db=>interface_save( temp30 ).

    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `{}` ).

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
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
    DATA temp31 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp31.
    temp31-name = c_interface.
    temp31-direction = `OUT`.
    z2ui5_cl_ifm=>register( temp31 ).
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
    DATA temp32 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp32.
    temp32-name = c_interface.
    temp32-direction = z2ui5_if_ifm_types=>cs_direction-out.
    z2ui5_cl_ifm=>register( temp32 ).
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

  METHOD teardown.
    lth_double=>clear( c_interface ).
  ENDMETHOD.

  METHOD processed.
    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>log( interface = c_interface
                                     payload   = `<invoice/>`
                                     key       = `90000001`
                                     partner   = `Example AG` ).

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `OUT`
                                        act = ls_row-direction ).
    cl_abap_unit_assert=>assert_equals( exp = `Example AG`
                                        act = ls_row-partner ).
    cl_abap_unit_assert=>assert_equals( exp = `<invoice/>`
                                        act = z2ui5_cl_ifm_db=>content_read( id      = lv_id
                                                                             version = 1 )-payload ).
    DATA lt_key TYPE z2ui5_cl_ifm_db=>ty_t_key.
    lt_key = z2ui5_cl_ifm_db=>key_read( lv_id ).
    FIELD-SYMBOLS <temp33> LIKE LINE OF lt_key.
    DATA temp34 LIKE sy-tabix.
    temp34 = sy-tabix.
    READ TABLE lt_key INDEX 1 ASSIGNING <temp33>.
    sy-tabix = temp34.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `90000001`
                                        act = <temp33>-value ).
    DATA lt_history TYPE z2ui5_cl_ifm_db=>ty_t_history.
    lt_history = z2ui5_cl_ifm_db=>history_read( lv_id ).
    FIELD-SYMBOLS <temp35> LIKE LINE OF lt_history.
    DATA temp36 LIKE sy-tabix.
    temp36 = sy-tabix.
    READ TABLE lt_history INDEX 1 ASSIGNING <temp35>.
    sy-tabix = temp36.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `LOGGED`
                                        act = <temp35>-action ).
  ENDMETHOD.

  METHOD failed.
    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>log( interface   = c_interface
                                     payload     = `<invoice/>`
                                     status      = z2ui5_if_ifm_types=>cs_status-failed
                                     error       = `Recipient Example AG is not reachable`
                                     error_field = `RECIPIENT` ).

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_equals( exp = `Recipient Example AG is not reachable`
                                        act = ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `RECIPIENT`
                                        act = ls_row-error_field ).
    DATA lt_history TYPE z2ui5_cl_ifm_db=>ty_t_history.
    lt_history = z2ui5_cl_ifm_db=>history_read( lv_id ).
    FIELD-SYMBOLS <temp37> LIKE LINE OF lt_history.
    DATA temp38 LIKE sy-tabix.
    temp38 = sy-tabix.
    READ TABLE lt_history INDEX 1 ASSIGNING <temp37>.
    sy-tabix = temp38.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = ls_row-error
                                        act = <temp37>-text ).
  ENDMETHOD.

  METHOD without_commit.
    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>log( interface = c_interface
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
    DATA lv_id TYPE string.
    lv_id = failed_message( ).
    mo_handler->mode = ltd_handler=>cs_mode-ok.

    z2ui5_cl_ifm=>restart( lv_id ).

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = ls_row-status ).
    cl_abap_unit_assert=>assert_initial( ls_row-error ).
    cl_abap_unit_assert=>assert_equals( exp = `{"customer":"4711"}`
                                        act = mo_handler->payload ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_handler->calls ).

    DATA lt_history TYPE z2ui5_cl_ifm_db=>ty_t_history.
    lt_history = z2ui5_cl_ifm_db=>history_read( lv_id ).
    DATA temp39 TYPE string_table.
    CLEAR temp39.
    DATA ls_history LIKE LINE OF lt_history.
    LOOP AT lt_history INTO ls_history.
      DATA temp5 LIKE LINE OF temp39.
      temp5 = ls_history-action.
      INSERT temp5 INTO TABLE temp39.
    ENDLOOP.
    DATA lt_action LIKE temp39.
    lt_action = temp39.
    DATA temp41 TYPE string_table.
    CLEAR temp41.
    INSERT `RECEIVED` INTO TABLE temp41.
    INSERT `FAILED` INTO TABLE temp41.
    INSERT `RESTARTED` INTO TABLE temp41.
    INSERT `PROCESSED` INTO TABLE temp41.
    cl_abap_unit_assert=>assert_equals( exp = temp41
                                        act = lt_action ).
    " the handler sees the history up to the restart
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( mo_handler->history ) ).
  ENDMETHOD.

  METHOD restart_twice_raises.
    DATA lv_id TYPE string.
    lv_id = failed_message( ).
    mo_handler->mode = ltd_handler=>cs_mode-ok.
    z2ui5_cl_ifm=>restart( lv_id ).

    TRY.
        z2ui5_cl_ifm=>restart( lv_id ).
        cl_abap_unit_assert=>fail( `a processed message is not restarted` ).
        DATA lx TYPE REF TO z2ui5_cx_ifm_error.
      CATCH z2ui5_cx_ifm_error INTO lx.
        cl_abap_unit_assert=>assert_char_cp( exp = `*PROCESSED*`
                                             act = lx->get_text( ) ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = mo_handler->calls ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( z2ui5_cl_ifm_db=>history_read( lv_id ) ) ).
  ENDMETHOD.

  METHOD restart_fails_again.
    DATA lv_id TYPE string.
    lv_id = failed_message( ).
    mo_handler->mode = ltd_handler=>cs_mode-field.

    z2ui5_cl_ifm=>restart( lv_id ).

    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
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
    DATA lv_id_1 TYPE string.
    lv_id_1 = failed_message( ).
    DATA lv_id_2 TYPE string.
    lv_id_2 = failed_message( ).
    mo_handler->mode = ltd_handler=>cs_mode-ok.
    z2ui5_cl_ifm=>restart( lv_id_2 ).
    DATA lv_id_3 TYPE string.
    lv_id_3 = failed_message( ).

    DATA temp43 TYPE string_table.
    CLEAR temp43.
    INSERT lv_id_1 INTO TABLE temp43.
    INSERT lv_id_2 INTO TABLE temp43.
    INSERT lv_id_3 INTO TABLE temp43.
    INSERT `00000000000000000000000000NOWHERE` INTO TABLE temp43.
    DATA lt_result TYPE z2ui5_if_ifm_types=>ty_t_restart.
    lt_result = z2ui5_cl_ifm=>restart_many( temp43 ).

    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lt_result ) ).
    DATA temp45 TYPE z2ui5_if_ifm_types=>ty_s_restart.
    CLEAR temp45.
    temp45-id = lv_id_1.
    temp45-processed = abap_true.
    temp45-status = `PROCESSED`.
    FIELD-SYMBOLS <temp6> LIKE LINE OF lt_result.
    DATA temp7 LIKE sy-tabix.
    temp7 = sy-tabix.
    READ TABLE lt_result INDEX 1 ASSIGNING <temp6>.
    sy-tabix = temp7.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = temp45
                                        act = <temp6> ).
    " processed already: not restarted, and said why
    FIELD-SYMBOLS <temp46> LIKE LINE OF lt_result.
    DATA temp47 LIKE sy-tabix.
    temp47 = sy-tabix.
    READ TABLE lt_result INDEX 2 ASSIGNING <temp46>.
    sy-tabix = temp47.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = lv_id_2
                                        act = <temp46>-id ).
    FIELD-SYMBOLS <temp48> LIKE LINE OF lt_result.
    DATA temp49 LIKE sy-tabix.
    temp49 = sy-tabix.
    READ TABLE lt_result INDEX 2 ASSIGNING <temp48>.
    sy-tabix = temp49.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = <temp48>-processed ).
    FIELD-SYMBOLS <temp50> LIKE LINE OF lt_result.
    DATA temp51 LIKE sy-tabix.
    temp51 = sy-tabix.
    READ TABLE lt_result INDEX 2 ASSIGNING <temp50>.
    sy-tabix = temp51.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `*only a failed message*`
                                         act = <temp50>-error ).
    FIELD-SYMBOLS <temp52> LIKE LINE OF lt_result.
    DATA temp53 LIKE sy-tabix.
    temp53 = sy-tabix.
    READ TABLE lt_result INDEX 3 ASSIGNING <temp52>.
    sy-tabix = temp53.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = abap_true
                                        act = <temp52>-processed ).
    FIELD-SYMBOLS <temp54> LIKE LINE OF lt_result.
    DATA temp55 LIKE sy-tabix.
    temp55 = sy-tabix.
    READ TABLE lt_result INDEX 4 ASSIGNING <temp54>.
    sy-tabix = temp55.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = abap_false
                                        act = <temp54>-processed ).
    FIELD-SYMBOLS <temp56> LIKE LINE OF lt_result.
    DATA temp57 LIKE sy-tabix.
    temp57 = sy-tabix.
    READ TABLE lt_result INDEX 4 ASSIGNING <temp56>.
    sy-tabix = temp57.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_initial( <temp56>-status ).
    FIELD-SYMBOLS <temp58> LIKE LINE OF lt_result.
    DATA temp59 LIKE sy-tabix.
    temp59 = sy-tabix.
    READ TABLE lt_result INDEX 4 ASSIGNING <temp58>.
    sy-tabix = temp59.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `*not stored here*`
                                         act = <temp58>-error ).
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
    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
                                         payload   = `bad` ).

    DATA lv_version TYPE i.
    lv_version = z2ui5_cl_ifm=>change_payload( message_id = lv_id
                                                     payload    = `good` ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lv_version ).
    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_row-version ).
    " still failed: a change does not process
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_row-status ).

    DATA lt_content TYPE z2ui5_cl_ifm_db=>ty_t_content.
    lt_content = z2ui5_cl_ifm_db=>content_read_all( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_content ) ).
    FIELD-SYMBOLS <temp60> LIKE LINE OF lt_content.
    DATA temp61 LIKE sy-tabix.
    temp61 = sy-tabix.
    READ TABLE lt_content INDEX 1 ASSIGNING <temp60>.
    sy-tabix = temp61.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `bad`
                                        act = <temp60>-payload ).
    FIELD-SYMBOLS <temp62> LIKE LINE OF lt_content.
    DATA temp63 LIKE sy-tabix.
    temp63 = sy-tabix.
    READ TABLE lt_content INDEX 2 ASSIGNING <temp62>.
    sy-tabix = temp63.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `good`
                                        act = <temp62>-payload ).
    FIELD-SYMBOLS <temp64> LIKE LINE OF lt_content.
    DATA temp65 LIKE sy-tabix.
    temp65 = sy-tabix.
    READ TABLE lt_content INDEX 2 ASSIGNING <temp64>.
    sy-tabix = temp65.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_not_initial( <temp64>-timestamp ).

    DATA lt_history TYPE z2ui5_cl_ifm_db=>ty_t_history.
    lt_history = z2ui5_cl_ifm_db=>history_read( lv_id ).
    FIELD-SYMBOLS <temp66> LIKE LINE OF lt_history.
    DATA temp67 LIKE sy-tabix.
    temp67 = sy-tabix.
    READ TABLE lt_history INDEX lines( lt_history ) ASSIGNING <temp66>.
    sy-tabix = temp67.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `CHANGED`
                                        act = <temp66>-action ).
    FIELD-SYMBOLS <temp68> LIKE LINE OF lt_history.
    DATA temp69 LIKE sy-tabix.
    temp69 = sy-tabix.
    READ TABLE lt_history INDEX lines( lt_history ) ASSIGNING <temp68>.
    sy-tabix = temp69.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Version 2`
                                        act = <temp68>-text ).
  ENDMETHOD.

  METHOD restart_takes_new.
    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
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
    DATA lv_id TYPE string.
    lv_id = z2ui5_cl_ifm=>process( interface = c_interface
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
    DATA temp70 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp70.
    temp70-name = c_interface.
    temp70-direction = `OUT`.
    z2ui5_cl_ifm=>register( temp70 ).
    DATA temp71 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp71.
    temp71-name = c_other.
    temp71-direction = `OUT`.
    z2ui5_cl_ifm=>register( temp71 ).

    DATA temp72 TYPE string_table.
    CLEAR temp72.
    INSERT message( status = `PROCESSED`
timestamp = '20261201100000'
key_name = `ORDER`
key_value = `4500000001` ) INTO TABLE temp72.
    INSERT message( status = `FAILED`
timestamp = '20261202100000'
key_name = `ORDER`
key_value = `4500000002` ) INTO TABLE temp72.
    INSERT message( status = `FAILED`
timestamp = '20261203100000'
key_name = `SUPPLIER`
key_value = `4711` ) INTO TABLE temp72.
    INSERT message( status = `RECEIVED`
timestamp = '20261204100000'
key_name = `ORDER`
key_value = `4600000001` ) INTO TABLE temp72.
    mt_id = temp72.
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
    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( result ).
    ls_row-timestamp = timestamp.
    z2ui5_cl_ifm_db=>message_update( ls_row ).
    DATA temp74 TYPE z2ui5_cl_ifm_db=>ty_t_key.
    CLEAR temp74.
    DATA temp75 LIKE LINE OF temp74.
    temp75-name = key_name.
    temp75-value = key_value.
    INSERT temp75 INTO TABLE temp74.
    z2ui5_cl_ifm_db=>key_save( id    = result
                               t_key = temp74 ).
  ENDMETHOD.

  METHOD ids.
    DATA temp76 LIKE LINE OF messages.
    DATA lr_message LIKE REF TO temp76.
    LOOP AT messages REFERENCE INTO lr_message.
      INSERT lr_message->id INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD by_interface_newest_first.
    DATA temp77 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp77.
    temp77-interface = `test_search`.
    DATA lt_message TYPE z2ui5_if_ifm_types=>ty_t_message.
    lt_message = z2ui5_cl_ifm=>search( temp77 ).

    DATA temp78 TYPE string_table.
    CLEAR temp78.
    FIELD-SYMBOLS <temp8> LIKE LINE OF mt_id.
    DATA temp9 LIKE sy-tabix.
    temp9 = sy-tabix.
    READ TABLE mt_id INDEX 4 ASSIGNING <temp8>.
    sy-tabix = temp9.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp8> INTO TABLE temp78.
    FIELD-SYMBOLS <temp10> LIKE LINE OF mt_id.
    DATA temp11 LIKE sy-tabix.
    temp11 = sy-tabix.
    READ TABLE mt_id INDEX 3 ASSIGNING <temp10>.
    sy-tabix = temp11.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp10> INTO TABLE temp78.
    FIELD-SYMBOLS <temp12> LIKE LINE OF mt_id.
    DATA temp13 LIKE sy-tabix.
    temp13 = sy-tabix.
    READ TABLE mt_id INDEX 2 ASSIGNING <temp12>.
    sy-tabix = temp13.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp12> INTO TABLE temp78.
    FIELD-SYMBOLS <temp14> LIKE LINE OF mt_id.
    DATA temp15 LIKE sy-tabix.
    temp15 = sy-tabix.
    READ TABLE mt_id INDEX 1 ASSIGNING <temp14>.
    sy-tabix = temp15.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp14> INTO TABLE temp78.
    cl_abap_unit_assert=>assert_equals( exp = temp78
                                        act = ids( lt_message ) ).
    DATA temp80 TYPE z2ui5_if_ifm_types=>ty_s_message.
    CLEAR temp80.
    FIELD-SYMBOLS <temp16> LIKE LINE OF mt_id.
    DATA temp17 LIKE sy-tabix.
    temp17 = sy-tabix.
    READ TABLE mt_id INDEX 3 ASSIGNING <temp16>.
    sy-tabix = temp17.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp80-id = <temp16>.
    temp80-interface = c_interface.
    temp80-direction = `OUT`.
    temp80-status = `FAILED`.
    temp80-partner = `ACME GmbH`.
    temp80-timestamp = '20261203100000'.
    temp80-source = `STORED`.
    FIELD-SYMBOLS <temp18> LIKE LINE OF lt_message.
    DATA temp19 LIKE sy-tabix.
    temp19 = sy-tabix.
    READ TABLE lt_message INDEX 2 ASSIGNING <temp18>.
    sy-tabix = temp19.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = temp80
                                        act = <temp18> ).
  ENDMETHOD.

  METHOD by_status.
    DATA temp81 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp81.
    temp81-interface = c_interface.
    temp81-status = `failed`.
    DATA lt_message TYPE z2ui5_if_ifm_types=>ty_t_message.
    lt_message = z2ui5_cl_ifm=>search( temp81 ).

    DATA temp82 TYPE string_table.
    CLEAR temp82.
    FIELD-SYMBOLS <temp20> LIKE LINE OF mt_id.
    DATA temp21 LIKE sy-tabix.
    temp21 = sy-tabix.
    READ TABLE mt_id INDEX 3 ASSIGNING <temp20>.
    sy-tabix = temp21.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp20> INTO TABLE temp82.
    FIELD-SYMBOLS <temp22> LIKE LINE OF mt_id.
    DATA temp23 LIKE sy-tabix.
    temp23 = sy-tabix.
    READ TABLE mt_id INDEX 2 ASSIGNING <temp22>.
    sy-tabix = temp23.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp22> INTO TABLE temp82.
    cl_abap_unit_assert=>assert_equals( exp = temp82
                                        act = ids( lt_message ) ).
  ENDMETHOD.

  METHOD by_time.
    DATA temp84 TYPE string_table.
    CLEAR temp84.
    FIELD-SYMBOLS <temp24> LIKE LINE OF mt_id.
    DATA temp25 LIKE sy-tabix.
    temp25 = sy-tabix.
    READ TABLE mt_id INDEX 3 ASSIGNING <temp24>.
    sy-tabix = temp25.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp24> INTO TABLE temp84.
    FIELD-SYMBOLS <temp26> LIKE LINE OF mt_id.
    DATA temp27 LIKE sy-tabix.
    temp27 = sy-tabix.
    READ TABLE mt_id INDEX 2 ASSIGNING <temp26>.
    sy-tabix = temp27.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp26> INTO TABLE temp84.
    DATA temp28 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp28.
    temp28-interface = c_interface.
    temp28-from = '20261202000000'.
    temp28-to = '20261203235959'.
    cl_abap_unit_assert=>assert_equals(
        exp = temp84
        act = ids( z2ui5_cl_ifm=>search( temp28 ) ) ).
    DATA temp86 TYPE string_table.
    CLEAR temp86.
    FIELD-SYMBOLS <temp29> LIKE LINE OF mt_id.
    DATA temp30 LIKE sy-tabix.
    temp30 = sy-tabix.
    READ TABLE mt_id INDEX 4 ASSIGNING <temp29>.
    sy-tabix = temp30.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp29> INTO TABLE temp86.
    FIELD-SYMBOLS <temp31> LIKE LINE OF mt_id.
    DATA temp32 LIKE sy-tabix.
    temp32 = sy-tabix.
    READ TABLE mt_id INDEX 3 ASSIGNING <temp31>.
    sy-tabix = temp32.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp31> INTO TABLE temp86.
    DATA temp33 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp33.
    temp33-interface = c_interface.
    temp33-from = '20261203000000'.
    cl_abap_unit_assert=>assert_equals(
        exp = temp86
        act = ids( z2ui5_cl_ifm=>search( temp33 ) ) ).
    DATA temp88 TYPE string_table.
    CLEAR temp88.
    FIELD-SYMBOLS <temp34> LIKE LINE OF mt_id.
    DATA temp35 LIKE sy-tabix.
    temp35 = sy-tabix.
    READ TABLE mt_id INDEX 1 ASSIGNING <temp34>.
    sy-tabix = temp35.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp34> INTO TABLE temp88.
    DATA temp36 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp36.
    temp36-interface = c_interface.
    temp36-to = '20261201235959'.
    cl_abap_unit_assert=>assert_equals(
        exp = temp88
        act = ids( z2ui5_cl_ifm=>search( temp36 ) ) ).
  ENDMETHOD.

  METHOD by_key.
    DATA temp90 TYPE string_table.
    CLEAR temp90.
    FIELD-SYMBOLS <temp37> LIKE LINE OF mt_id.
    DATA temp38 LIKE sy-tabix.
    temp38 = sy-tabix.
    READ TABLE mt_id INDEX 2 ASSIGNING <temp37>.
    sy-tabix = temp38.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp37> INTO TABLE temp90.
    DATA temp39 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp39.
    temp39-key_name = `order`.
    temp39-key_value = `4500000002`.
    cl_abap_unit_assert=>assert_equals(
        exp = temp90
        act = ids( z2ui5_cl_ifm=>search( temp39 ) ) ).
    DATA temp92 TYPE string_table.
    CLEAR temp92.
    FIELD-SYMBOLS <temp40> LIKE LINE OF mt_id.
    DATA temp41 LIKE sy-tabix.
    temp41 = sy-tabix.
    READ TABLE mt_id INDEX 2 ASSIGNING <temp40>.
    sy-tabix = temp41.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp40> INTO TABLE temp92.
    FIELD-SYMBOLS <temp42> LIKE LINE OF mt_id.
    DATA temp43 LIKE sy-tabix.
    temp43 = sy-tabix.
    READ TABLE mt_id INDEX 1 ASSIGNING <temp42>.
    sy-tabix = temp43.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp42> INTO TABLE temp92.
    DATA temp44 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp44.
    temp44-interface = c_interface.
    temp44-key_value = `45*`.
    cl_abap_unit_assert=>assert_equals(
        exp = temp92
        act = ids( z2ui5_cl_ifm=>search( temp44 ) ) ).
    DATA temp94 TYPE string_table.
    CLEAR temp94.
    FIELD-SYMBOLS <temp45> LIKE LINE OF mt_id.
    DATA temp46 LIKE sy-tabix.
    temp46 = sy-tabix.
    READ TABLE mt_id INDEX 3 ASSIGNING <temp45>.
    sy-tabix = temp46.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp45> INTO TABLE temp94.
    DATA temp47 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp47.
    temp47-interface = c_interface.
    temp47-key_value = `4711`.
    cl_abap_unit_assert=>assert_equals(
        exp = temp94
        act = ids( z2ui5_cl_ifm=>search( temp47 ) ) ).
    DATA temp96 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp96.
    temp96-interface = c_interface.
    temp96-key_value = `NOWHERE`.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm=>search( temp96 ) ).
  ENDMETHOD.

  METHOD paging.
    DATA temp97 TYPE string_table.
    CLEAR temp97.
    FIELD-SYMBOLS <temp48> LIKE LINE OF mt_id.
    DATA temp49 LIKE sy-tabix.
    temp49 = sy-tabix.
    READ TABLE mt_id INDEX 4 ASSIGNING <temp48>.
    sy-tabix = temp49.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp48> INTO TABLE temp97.
    FIELD-SYMBOLS <temp50> LIKE LINE OF mt_id.
    DATA temp51 LIKE sy-tabix.
    temp51 = sy-tabix.
    READ TABLE mt_id INDEX 3 ASSIGNING <temp50>.
    sy-tabix = temp51.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp50> INTO TABLE temp97.
    DATA temp52 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp52.
    temp52-interface = c_interface.
    temp52-max_rows = 2.
    cl_abap_unit_assert=>assert_equals(
        exp = temp97
        act = ids( z2ui5_cl_ifm=>search( temp52 ) ) ).
    DATA temp99 TYPE string_table.
    CLEAR temp99.
    FIELD-SYMBOLS <temp53> LIKE LINE OF mt_id.
    DATA temp54 LIKE sy-tabix.
    temp54 = sy-tabix.
    READ TABLE mt_id INDEX 2 ASSIGNING <temp53>.
    sy-tabix = temp54.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp53> INTO TABLE temp99.
    FIELD-SYMBOLS <temp55> LIKE LINE OF mt_id.
    DATA temp56 LIKE sy-tabix.
    temp56 = sy-tabix.
    READ TABLE mt_id INDEX 1 ASSIGNING <temp55>.
    sy-tabix = temp56.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp55> INTO TABLE temp99.
    DATA temp57 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp57.
    temp57-interface = c_interface.
    temp57-max_rows = 2.
    temp57-offset = 2.
    cl_abap_unit_assert=>assert_equals(
        exp = temp99
        act = ids( z2ui5_cl_ifm=>search( temp57 ) ) ).
    DATA temp101 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp101.
    temp101-interface = c_interface.
    temp101-max_rows = 2.
    temp101-offset = 4.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm=>search( temp101 ) ).
  ENDMETHOD.

  METHOD count_per_status.
    DATA temp102 TYPE z2ui5_if_ifm_types=>ty_t_count.
    CLEAR temp102.
    DATA temp103 LIKE LINE OF temp102.
    temp103-status = `RECEIVED`.
    temp103-count = 1.
    INSERT temp103 INTO TABLE temp102.
    temp103-status = `PROCESSED`.
    temp103-count = 1.
    INSERT temp103 INTO TABLE temp102.
    temp103-status = `FAILED`.
    temp103-count = 2.
    INSERT temp103 INTO TABLE temp102.
    DATA lt_expected LIKE temp102.
    lt_expected = temp102.

    DATA temp104 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp104.
    temp104-interface = c_interface.
    cl_abap_unit_assert=>assert_equals( exp = lt_expected
                                        act = z2ui5_cl_ifm=>count( temp104 ) ).
    " the status of the filter is what the numbers choose - it does not count
    DATA temp105 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp105.
    temp105-interface = c_interface.
    temp105-status = `FAILED`.
    temp105-max_rows = 1.
    cl_abap_unit_assert=>assert_equals( exp = lt_expected
                                        act = z2ui5_cl_ifm=>count( temp105 ) ).
    DATA temp106 TYPE z2ui5_if_ifm_types=>ty_t_count.
    CLEAR temp106.
    DATA temp107 LIKE LINE OF temp106.
    temp107-status = `RECEIVED`.
    temp107-count = 0.
    INSERT temp107 INTO TABLE temp106.
    temp107-status = `PROCESSED`.
    temp107-count = 1.
    INSERT temp107 INTO TABLE temp106.
    temp107-status = `FAILED`.
    temp107-count = 1.
    INSERT temp107 INTO TABLE temp106.
    DATA temp58 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp58.
    temp58-interface = c_interface.
    temp58-key_value = `45*`.
    cl_abap_unit_assert=>assert_equals( exp = temp106
                                        act = z2ui5_cl_ifm=>count( temp58 ) ).
    DATA temp108 TYPE z2ui5_if_ifm_types=>ty_t_count.
    CLEAR temp108.
    DATA temp109 LIKE LINE OF temp108.
    temp109-status = `RECEIVED`.
    temp109-count = 0.
    INSERT temp109 INTO TABLE temp108.
    temp109-status = `PROCESSED`.
    temp109-count = 0.
    INSERT temp109 INTO TABLE temp108.
    temp109-status = `FAILED`.
    temp109-count = 0.
    INSERT temp109 INTO TABLE temp108.
    DATA temp59 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp59.
    temp59-key_value = `NOWHERE`.
    cl_abap_unit_assert=>assert_equals( exp = temp108
                                        act = z2ui5_cl_ifm=>count( temp59 ) ).
  ENDMETHOD.

  METHOD read_with_everything.
    DATA lv_id LIKE LINE OF mt_id.
    FIELD-SYMBOLS <temp60> LIKE LINE OF mt_id.
    DATA temp61 LIKE sy-tabix.
    temp61 = sy-tabix.
    READ TABLE mt_id INDEX 2 ASSIGNING <temp60>.
    sy-tabix = temp61.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_id = <temp60>.
    z2ui5_cl_ifm=>change_payload( message_id = lv_id
                                  payload    = `{"ORDER":"4500000003"}` ).

    DATA ls_detail TYPE z2ui5_if_ifm_types=>ty_s_detail.
    ls_detail = z2ui5_cl_ifm=>read( lv_id ).

    cl_abap_unit_assert=>assert_equals( exp = lv_id
                                        act = ls_detail-message-id ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = ls_detail-message-status ).
    DATA temp110 TYPE z2ui5_if_ifm_types=>ty_t_key.
    CLEAR temp110.
    DATA temp111 LIKE LINE OF temp110.
    temp111-name = `ORDER`.
    temp111-value = `4500000002`.
    INSERT temp111 INTO TABLE temp110.
    cl_abap_unit_assert=>assert_equals( exp = temp110
                                        act = ls_detail-t_key ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_detail-t_content ) ).
    FIELD-SYMBOLS <temp112> LIKE LINE OF ls_detail-t_content.
    DATA temp113 LIKE sy-tabix.
    temp113 = sy-tabix.
    READ TABLE ls_detail-t_content INDEX 1 ASSIGNING <temp112>.
    sy-tabix = temp113.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `{"ORDER":"4500000002"}`
                                        act = <temp112>-payload ).
    FIELD-SYMBOLS <temp114> LIKE LINE OF ls_detail-t_content.
    DATA temp115 LIKE sy-tabix.
    temp115 = sy-tabix.
    READ TABLE ls_detail-t_content INDEX 2 ASSIGNING <temp114>.
    sy-tabix = temp115.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = <temp114>-version ).
    FIELD-SYMBOLS <temp116> LIKE LINE OF ls_detail-t_content.
    DATA temp117 LIKE sy-tabix.
    temp117 = sy-tabix.
    READ TABLE ls_detail-t_content INDEX 2 ASSIGNING <temp116>.
    sy-tabix = temp117.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_not_initial( <temp116>-user ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( ls_detail-t_history ) ).
    FIELD-SYMBOLS <temp118> LIKE LINE OF ls_detail-t_history.
    DATA temp119 LIKE sy-tabix.
    temp119 = sy-tabix.
    READ TABLE ls_detail-t_history INDEX 1 ASSIGNING <temp118>.
    sy-tabix = temp119.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `LOGGED`
                                        act = <temp118>-action ).
    FIELD-SYMBOLS <temp120> LIKE LINE OF ls_detail-t_history.
    DATA temp121 LIKE sy-tabix.
    temp121 = sy-tabix.
    READ TABLE ls_detail-t_history INDEX 2 ASSIGNING <temp120>.
    sy-tabix = temp121.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `CHANGED`
                                        act = <temp120>-action ).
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
    DATA temp122 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp122.
    temp122-name = c_interface.
    temp122-direction = `IN`.
    z2ui5_cl_ifm=>register( temp122 ).
    DATA temp123 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp123.
    temp123-name = c_other.
    temp123-direction = `IN`.
    z2ui5_cl_ifm=>register( temp123 ).

    DATA temp124 TYPE string_table.
    CLEAR temp124.
    INSERT message( interface = c_interface
timestamp = '20261101100000' ) INTO TABLE temp124.
    INSERT message( interface = c_interface
timestamp = '20261102100000' ) INTO TABLE temp124.
    INSERT message( interface = c_interface
timestamp = '20261103100000' ) INTO TABLE temp124.
    INSERT message( interface = c_interface
timestamp = '20261210100000' ) INTO TABLE temp124.
    mt_id = temp124.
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
    DATA ls_row TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_row = z2ui5_cl_ifm_db=>message_read( result ).
    ls_row-timestamp = timestamp.
    z2ui5_cl_ifm_db=>message_update( ls_row ).
  ENDMETHOD.

  METHOD deletes_older.
    DATA lv_count TYPE i.
    lv_count = z2ui5_cl_ifm=>delete_before( interface = `test_delete`
                                                  timestamp = '20261201000000' ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lv_count ).
    DATA lv_id LIKE LINE OF mt_id.
    LOOP AT mt_id INTO lv_id TO 3.
      cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>message_read( lv_id ) ).
      cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>key_read( lv_id ) ).
      cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>content_read_all( lv_id ) ).
      cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>history_read( lv_id ) ).
    ENDLOOP.
    " the newer one and the one of another interface stay, with what belongs to them
    FIELD-SYMBOLS <temp126> LIKE LINE OF mt_id.
    DATA temp127 LIKE sy-tabix.
    temp127 = sy-tabix.
    READ TABLE mt_id INDEX 4 ASSIGNING <temp126>.
    sy-tabix = temp127.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>message_read( <temp126> ) ).
    FIELD-SYMBOLS <temp128> LIKE LINE OF mt_id.
    DATA temp129 LIKE sy-tabix.
    temp129 = sy-tabix.
    READ TABLE mt_id INDEX 4 ASSIGNING <temp128>.
    sy-tabix = temp129.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>key_read( <temp128> ) ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>message_read( mv_other ) ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>history_read( mv_other ) ).
  ENDMETHOD.

  METHOD deletes_in_packages.
    DATA lv_count TYPE i.
    lv_count = z2ui5_cl_ifm=>delete_before( interface    = c_interface
                                                  timestamp    = '20261201000000'
                                                  package_size = 2 ).

    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lv_count ).
    DATA temp130 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp130.
    temp130-interface = c_interface.
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm=>search( temp130 ) ) ).
  ENDMETHOD.

  METHOD deletes_nothing.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = z2ui5_cl_ifm=>delete_before( interface = c_interface
                                                                           timestamp = '20261101000000' ) ).
    DATA temp131 TYPE z2ui5_if_ifm_types=>ty_s_filter.
    CLEAR temp131.
    temp131-interface = c_interface.
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( z2ui5_cl_ifm=>search( temp131 ) ) ).
  ENDMETHOD.

ENDCLASS.
