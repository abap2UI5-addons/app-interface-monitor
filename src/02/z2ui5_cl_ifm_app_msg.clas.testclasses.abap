"! One message on screen, driven through the framework.
CLASS ltcl_app_msg DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_APP_MSG`.

    DATA mv_failed    TYPE string.
    DATA mv_processed TYPE string.

    METHODS setup.
    METHODS teardown.
    METHODS clear.

    METHODS failed_message    FOR TESTING RAISING cx_static_check.
    METHODS processed_message FOR TESTING RAISING cx_static_check.
    METHODS unknown_message   FOR TESTING RAISING cx_static_check.
    METHODS buttons_failed     FOR TESTING RAISING cx_static_check.
    METHODS buttons_processed  FOR TESTING RAISING cx_static_check.
    METHODS edit_and_save      FOR TESTING RAISING cx_static_check.
    METHODS save_unchanged     FOR TESTING RAISING cx_static_check.
    METHODS cancel             FOR TESTING RAISING cx_static_check.
    METHODS restart_fails      FOR TESTING RAISING cx_static_check.
    METHODS restart_refused    FOR TESTING RAISING cx_static_check.

    METHODS app
      IMPORTING
        !test         TYPE REF TO z2ui5_cl_ui5_test
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_ifm_app_msg.

ENDCLASS.


CLASS ltcl_app_msg IMPLEMENTATION.

  METHOD setup.
    clear( ).
    " a handler class that cannot be created: a restart fails again - no
    " handler class exists outside the test includes (AGENTS.md, 2.3)
    DATA temp1 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp1.
    temp1-name = c_interface.
    temp1-direction = `IN`.
    temp1-handler_class = `ZCL_ACME_GONE`.
    z2ui5_cl_ifm_db=>interface_save( temp1 ).
    mv_failed = z2ui5_cl_ifm=>log( interface   = c_interface
                                   payload     = `{"order":"4500000001","customer":"4711"}`
                                   status      = z2ui5_if_ifm_types=>cs_status-failed
                                   error       = `Customer 4711 does not exist`
                                   error_field = `CUSTOMER`
                                   key         = `4500000001`
                                   partner     = `ACME GmbH` ).
    mv_processed = z2ui5_cl_ifm=>log( interface = c_interface
                                      payload   = `<order><customer>Example AG</customer></order>` ).
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

  METHOD teardown.
    clear( ).
  ENDMETHOD.

  METHOD clear.
    z2ui5_cl_ifm=>delete_before( interface = c_interface
                                 timestamp = '99991231235959' ).
    z2ui5_cl_ifm_db=>interface_delete( c_interface ).
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

  METHOD failed_message.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    DATA temp2 TYPE REF TO z2ui5_cl_ifm_app_msg.
    temp2 ?= test->app( ).
    DATA lo_app LIKE temp2.
    lo_app = temp2.
    DATA temp3 TYPE z2ui5_cl_ifm_app_msg=>ty_s_head.
    CLEAR temp3.
    temp3-id = mv_failed.
    temp3-status = `FAILED`.
    temp3-status_state = `Error`.
    temp3-interface = c_interface.
    temp3-direction = `IN`.
    temp3-partner = `ACME GmbH`.
    temp3-time = lo_app->s_head-time.
    temp3-version = 1.
    temp3-error = `Customer 4711 does not exist`.
    temp3-error_field = `Field: CUSTOMER`.
    temp3-has_error = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = temp3
                                        act = lo_app->s_head ).
    cl_abap_unit_assert=>assert_not_initial( lo_app->s_head-time ).
    DATA temp4 TYPE z2ui5_if_ifm_types=>ty_t_key.
    CLEAR temp4.
    DATA temp5 LIKE LINE OF temp4.
    temp5-name = `KEY`.
    temp5-value = `4500000001`.
    INSERT temp5 INTO TABLE temp4.
    cl_abap_unit_assert=>assert_equals( exp = temp4
                                        act = lo_app->t_key ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_ifm_pretty=>json( `{"order":"4500000001","customer":"4711"}` )
                                        act = lo_app->content ).
    DATA temp1 TYPE xsdboolean.
    temp1 = boolc( lo_app->content CS |\n  "customer": "4711"| ).
    cl_abap_unit_assert=>assert_true( temp1 ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_app->t_history ) ).
    FIELD-SYMBOLS <temp6> LIKE LINE OF lo_app->t_history.
    DATA temp7 LIKE sy-tabix.
    temp7 = sy-tabix.
    READ TABLE lo_app->t_history INDEX 1 ASSIGNING <temp6>.
    sy-tabix = temp7.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Logged`
                                        act = <temp6>-action ).
    FIELD-SYMBOLS <temp8> LIKE LINE OF lo_app->t_history.
    DATA temp9 LIKE sy-tabix.
    temp9 = sy-tabix.
    READ TABLE lo_app->t_history INDEX 1 ASSIGNING <temp8>.
    sy-tabix = temp9.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Customer 4711 does not exist`
                                        act = <temp8>-text ).

    DATA lv_xml TYPE string.
    lv_xml = test->view_xml( ).
    DATA temp6 TYPE xsdboolean.
    temp6 = boolc( lv_xml CS `MessageStrip` ).
    cl_abap_unit_assert=>assert_true( temp6 ).
    DATA temp8 TYPE xsdboolean.
    temp8 = boolc( lv_xml CS `showNavButton="true"` ).
    cl_abap_unit_assert=>assert_true( temp8 ).
  ENDMETHOD.

  METHOD processed_message.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_processed ) ).

    DATA temp10 TYPE REF TO z2ui5_cl_ifm_app_msg.
    temp10 ?= test->app( ).
    DATA lo_app LIKE temp10.
    lo_app = temp10.
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lo_app->s_head-status_state ).
    cl_abap_unit_assert=>assert_false( lo_app->s_head-has_error ).
    cl_abap_unit_assert=>assert_initial( lo_app->s_head-error_field ).
    cl_abap_unit_assert=>assert_initial( lo_app->t_key ).
    cl_abap_unit_assert=>assert_equals( exp = |<order>\n  <customer>Example AG</customer>\n</order>|
                                        act = lo_app->content ).
  ENDMETHOD.

  METHOD unknown_message.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( `00000000000000000000000000NOWHERE` ) ).

    DATA lt_message TYPE z2ui5_cl_ui5_test=>ty_t_message.
    lt_message = test->messages( ).
    FIELD-SYMBOLS <temp11> LIKE LINE OF lt_message.
    DATA temp12 LIKE sy-tabix.
    temp12 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp11>.
    sy-tabix = temp12.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = <temp11>-type ).
    FIELD-SYMBOLS <temp13> LIKE LINE OF lt_message.
    DATA temp14 LIKE sy-tabix.
    temp14 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp13>.
    sy-tabix = temp14.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `*not stored here*`
                                         act = <temp13>-text ).
  ENDMETHOD.

  METHOD app.
    DATA temp15 TYPE REF TO z2ui5_cl_ifm_app_msg.
    temp15 ?= test->app( ).
    result = temp15.
  ENDMETHOD.

  METHOD buttons_failed.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    DATA temp16 TYPE z2ui5_cl_ifm_app_msg=>ty_s_ui.
    CLEAR temp16.
    temp16-show_edit = abap_true.
    temp16-show_restart = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = temp16
                                        act = app( test )->s_ui ).
    DATA lv_xml TYPE string.
    lv_xml = test->view_xml( ).
    DATA temp9 TYPE xsdboolean.
    temp9 = boolc( lv_xml CS `Process again` ).
    cl_abap_unit_assert=>assert_true( temp9 ).
  ENDMETHOD.

  METHOD buttons_processed.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_processed ) ).

    cl_abap_unit_assert=>assert_initial( app( test )->s_ui ).
  ENDMETHOD.

  METHOD edit_and_save.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    test->event( `EDIT` ).
    DATA temp17 TYPE z2ui5_cl_ifm_app_msg=>ty_s_ui.
    CLEAR temp17.
    temp17-edit = abap_true.
    temp17-show_save = abap_true.
    cl_abap_unit_assert=>assert_equals( exp = temp17
                                        act = app( test )->s_ui ).

    test->set_model( path = `/CONTENT`
                     val  = `{"order":"4500000001","customer":"4712"}` )->event( `SAVE` ).

    DATA lt_message TYPE z2ui5_cl_ui5_test=>ty_t_message.
    lt_message = test->messages( ).
    FIELD-SYMBOLS <temp18> LIKE LINE OF lt_message.
    DATA temp19 LIKE sy-tabix.
    temp19 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp18>.
    sy-tabix = temp19.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Saved as version 2`
                                        act = <temp18>-text ).
    DATA lo_app TYPE REF TO z2ui5_cl_ifm_app_msg.
    lo_app = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lo_app->s_head-version ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_ifm_pretty=>json( `{"order":"4500000001","customer":"4712"}` )
                                        act = lo_app->content ).
    cl_abap_unit_assert=>assert_false( lo_app->s_ui-edit ).
    cl_abap_unit_assert=>assert_true( lo_app->s_ui-show_restart ).
    FIELD-SYMBOLS <temp20> LIKE LINE OF lo_app->t_history.
    DATA temp21 LIKE sy-tabix.
    temp21 = sy-tabix.
    READ TABLE lo_app->t_history INDEX lines( lo_app->t_history ) ASSIGNING <temp20>.
    sy-tabix = temp21.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Changed`
                                        act = <temp20>-action ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500000001","customer":"4712"}`
                                        act = z2ui5_cl_ifm_db=>content_read( id      = mv_failed
                                                                             version = 2 )-payload ).
  ENDMETHOD.

  METHOD save_unchanged.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    test->event( `EDIT` )->event( `SAVE` ).

    DATA lt_message TYPE z2ui5_cl_ui5_test=>ty_t_message.
    lt_message = test->messages( ).
    FIELD-SYMBOLS <temp22> LIKE LINE OF lt_message.
    DATA temp23 LIKE sy-tabix.
    temp23 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp22>.
    sy-tabix = temp23.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `No changes`
                                        act = <temp22>-text ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = app( test )->s_head-version ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm_db=>content_read_all( mv_failed ) ) ).
  ENDMETHOD.

  METHOD cancel.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).
    DATA lv_shown TYPE string.
    lv_shown = app( test )->content.

    test->event( `EDIT` )->set_model( path = `/CONTENT`
                                      val  = `typed and thrown away` )->event( `CANCEL` ).

    DATA lo_app TYPE REF TO z2ui5_cl_ifm_app_msg.
    lo_app = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = lv_shown
                                        act = lo_app->content ).
    cl_abap_unit_assert=>assert_false( lo_app->s_ui-edit ).
    cl_abap_unit_assert=>assert_true( lo_app->s_ui-show_edit ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm_db=>content_read_all( mv_failed ) ) ).
  ENDMETHOD.

  METHOD restart_fails.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    test->event( `RESTART` ).

    DATA lt_message TYPE z2ui5_cl_ui5_test=>ty_t_message.
    lt_message = test->messages( ).
    FIELD-SYMBOLS <temp24> LIKE LINE OF lt_message.
    DATA temp25 LIKE sy-tabix.
    temp25 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp24>.
    sy-tabix = temp25.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = <temp24>-type ).
    FIELD-SYMBOLS <temp26> LIKE LINE OF lt_message.
    DATA temp27 LIKE sy-tabix.
    temp27 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp26>.
    sy-tabix = temp27.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `Failed again: The handler class ZCL_ACME_GONE cannot be created*`
                                         act = <temp26>-text ).
    DATA lo_app TYPE REF TO z2ui5_cl_ifm_app_msg.
    lo_app = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = lo_app->s_head-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `The handler class ZCL_ACME_GONE*`
                                         act = lo_app->s_head-error ).
    DATA lv_lines TYPE i.
    lv_lines = lines( lo_app->t_history ).
    FIELD-SYMBOLS <temp28> LIKE LINE OF lo_app->t_history.
    DATA temp29 LIKE sy-tabix.
    temp29 = sy-tabix.
    READ TABLE lo_app->t_history INDEX lv_lines - 1 ASSIGNING <temp28>.
    sy-tabix = temp29.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Restarted`
                                        act = <temp28>-action ).
    FIELD-SYMBOLS <temp30> LIKE LINE OF lo_app->t_history.
    DATA temp31 LIKE sy-tabix.
    temp31 = sy-tabix.
    READ TABLE lo_app->t_history INDEX lv_lines ASSIGNING <temp30>.
    sy-tabix = temp31.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Failed`
                                        act = <temp30>-action ).
  ENDMETHOD.

  METHOD restart_refused.
    " the button is not there for a processed message - the event is refused all the same
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_processed ) ).

    test->event( `RESTART` ).

    DATA lt_message TYPE z2ui5_cl_ui5_test=>ty_t_message.
    lt_message = test->messages( ).
    FIELD-SYMBOLS <temp32> LIKE LINE OF lt_message.
    DATA temp33 LIKE sy-tabix.
    temp33 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp32>.
    sy-tabix = temp33.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = <temp32>-type ).
    FIELD-SYMBOLS <temp34> LIKE LINE OF lt_message.
    DATA temp35 LIKE sy-tabix.
    temp35 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp34>.
    sy-tabix = temp35.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `*only a failed message*`
                                         act = <temp34>-text ).
  ENDMETHOD.

ENDCLASS.
