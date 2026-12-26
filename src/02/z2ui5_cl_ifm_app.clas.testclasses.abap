"! The list, driven through the framework as the browser drives it.
CLASS ltcl_app DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_APP_LIST`.

    "! the messages, oldest first
    DATA mt_id TYPE string_table.

    METHODS setup.
    METHODS teardown.
    METHODS clear.

    METHODS app
      IMPORTING
        !test         TYPE REF TO z2ui5_cl_ui5_test
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_ifm_app.

    "! The ids of the rows, sorted.
    METHODS ids
      IMPORTING
        !rows         TYPE z2ui5_cl_ifm_app=>ty_t_row
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS start_shows_list    FOR TESTING RAISING cx_static_check.
    METHODS filter_by_status    FOR TESTING RAISING cx_static_check.
    METHODS filter_by_key       FOR TESTING RAISING cx_static_check.
    METHODS filter_wrong_date   FOR TESTING RAISING cx_static_check.
    METHODS more                FOR TESTING RAISING cx_static_check.
    METHODS select              FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_app IMPLEMENTATION.

  METHOD setup.
    clear( ).
    DATA temp1 TYPE z2ui5_if_ifm_types=>ty_s_interface.
    CLEAR temp1.
    temp1-name = c_interface.
    temp1-direction = z2ui5_if_ifm_types=>cs_direction-in.
    temp1-description = `Orders of ACME GmbH`.
    z2ui5_cl_ifm=>register( temp1 ).
    DO z2ui5_cl_ifm_app=>c_page_size + 2 TIMES.
      INSERT z2ui5_cl_ifm=>log( interface = c_interface
                                payload   = `{}`
                                key       = |{ sy-index }|
                                partner   = `ACME GmbH` ) INTO TABLE mt_id.
    ENDDO.
    INSERT z2ui5_cl_ifm=>log( interface   = c_interface
                              payload     = `{}`
                              status      = z2ui5_if_ifm_types=>cs_status-failed
                              error       = `Customer 4711 does not exist`
                              error_field = `CUSTOMER`
                              key         = `4711` ) INTO TABLE mt_id.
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

  METHOD app.
    DATA temp2 TYPE REF TO z2ui5_cl_ifm_app.
    temp2 ?= test->app( ).
    result = temp2.
  ENDMETHOD.

  METHOD ids.
    DATA temp3 LIKE LINE OF rows.
    DATA lr_row LIKE REF TO temp3.
    LOOP AT rows REFERENCE INTO lr_row.
      INSERT lr_row->id INTO TABLE result.
    ENDLOOP.
    SORT result.
  ENDMETHOD.

  METHOD start_shows_list.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    DATA temp1 TYPE REF TO z2ui5_cl_ifm_app.
    CREATE OBJECT temp1 TYPE z2ui5_cl_ifm_app.
    test = z2ui5_cl_ui5_test=>start( temp1 ).

    DATA lv_xml TYPE string.
    lv_xml = test->view_xml( ).
    DATA temp2 TYPE xsdboolean.
    temp2 = boolc( lv_xml CS `SegmentedButton` ).
    cl_abap_unit_assert=>assert_true( temp2 ).
    DATA temp3 TYPE xsdboolean.
    temp3 = boolc( lv_xml CS `ColumnListItem` ).
    cl_abap_unit_assert=>assert_true( temp3 ).

    DATA lo_app TYPE REF TO z2ui5_cl_ifm_app.
    lo_app = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_ifm_app=>c_page_size
                                        act = lines( lo_app->t_row ) ).
    cl_abap_unit_assert=>assert_true( lo_app->more_visible ).
    DATA temp4 TYPE xsdboolean.
    DATA temp6 LIKE sy-subrc.
    DATA temp7 LIKE sy-subrc.
    DATA temp8 LIKE sy-tabix.
    temp7 = sy-subrc.
    temp8 = sy-tabix.
    READ TABLE lo_app->t_interface WITH KEY name = c_interface TRANSPORTING NO FIELDS.
    temp6 = sy-subrc.
    sy-subrc = temp7.
    sy-tabix = temp8.
    temp4 = boolc( temp6 = 0 ).
    cl_abap_unit_assert=>assert_true( temp4 ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lo_app->t_status ) ).
    FIELD-SYMBOLS <temp4> LIKE LINE OF lo_app->t_status.
    DATA temp5 LIKE sy-tabix.
    temp5 = sy-tabix.
    READ TABLE lo_app->t_status INDEX 1 ASSIGNING <temp4>.
    sy-tabix = temp5.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_initial( <temp4>-key ).
  ENDMETHOD.

  METHOD filter_by_status.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    DATA temp2 TYPE REF TO z2ui5_cl_ifm_app.
    CREATE OBJECT temp2 TYPE z2ui5_cl_ifm_app.
    test = z2ui5_cl_ui5_test=>start( temp2 ).

    test->set_model( path = `/S_FILTER/INTERFACE`
                     val  = c_interface
        )->set_model( path = `/S_FILTER/STATUS`
                      val  = z2ui5_if_ifm_types=>cs_status-failed
        )->event( `FILTER` ).

    DATA lo_app TYPE REF TO z2ui5_cl_ifm_app.
    lo_app = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_app->t_row ) ).
    DATA temp6 TYPE z2ui5_cl_ifm_app=>ty_s_row.
    CLEAR temp6.
    FIELD-SYMBOLS <temp3> LIKE LINE OF mt_id.
    DATA temp4 LIKE sy-tabix.
    temp4 = sy-tabix.
    READ TABLE mt_id INDEX lines( mt_id ) ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp6-id = <temp3>.
    temp6-status = `FAILED`.
    temp6-status_state = `Error`.
    temp6-interface = c_interface.
    FIELD-SYMBOLS <temp5> LIKE LINE OF lo_app->t_row.
    DATA temp7 LIKE sy-tabix.
    temp7 = sy-tabix.
    READ TABLE lo_app->t_row INDEX 1 ASSIGNING <temp5>.
    sy-tabix = temp7.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp6-time = <temp5>-time.
    temp6-error = `Customer 4711 does not exist`.
    FIELD-SYMBOLS <temp8> LIKE LINE OF lo_app->t_row.
    DATA temp9 LIKE sy-tabix.
    temp9 = sy-tabix.
    READ TABLE lo_app->t_row INDEX 1 ASSIGNING <temp8>.
    sy-tabix = temp9.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = temp6
                                        act = <temp8> ).
    FIELD-SYMBOLS <temp7> LIKE LINE OF lo_app->t_row.
    DATA temp8 LIKE sy-tabix.
    temp8 = sy-tabix.
    READ TABLE lo_app->t_row INDEX 1 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_not_initial( <temp7>-time ).
    cl_abap_unit_assert=>assert_false( lo_app->more_visible ).
    FIELD-SYMBOLS <temp9> LIKE LINE OF lo_app->t_status.
    DATA temp10 LIKE sy-tabix.
    temp10 = sy-tabix.
    READ TABLE lo_app->t_status WITH KEY key = `FAILED` ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Failed (1)`
                                        act = <temp9>-text ).
    FIELD-SYMBOLS <temp11> LIKE LINE OF lo_app->t_status.
    DATA temp12 LIKE sy-tabix.
    temp12 = sy-tabix.
    READ TABLE lo_app->t_status WITH KEY key = `PROCESSED` ASSIGNING <temp11>.
    sy-tabix = temp12.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = |Processed ({ z2ui5_cl_ifm_app=>c_page_size + 2 })|
                                        act = <temp11>-text ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = test->model( `/S_FILTER/STATUS` ) ).
  ENDMETHOD.

  METHOD filter_by_key.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    DATA temp10 TYPE REF TO z2ui5_cl_ifm_app.
    CREATE OBJECT temp10 TYPE z2ui5_cl_ifm_app.
    test = z2ui5_cl_ui5_test=>start( temp10 ).

    test->set_model( path = `/S_FILTER/KEY_NAME`
                     val  = `key`
        )->set_model( path = `/S_FILTER/KEY_VALUE`
                      val  = `5*`
        )->set_model( path = `/S_FILTER/DATE_FROM`
                      val  = `20000101`
        )->event( `FILTER` ).

    " 5, 50, 51, 52 - the keys of the processed messages that start with 5
    DATA temp13 TYPE string_table.
    CLEAR temp13.
    FIELD-SYMBOLS <temp11> LIKE LINE OF mt_id.
    DATA temp12 LIKE sy-tabix.
    temp12 = sy-tabix.
    READ TABLE mt_id INDEX 5 ASSIGNING <temp11>.
    sy-tabix = temp12.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp11> INTO TABLE temp13.
    FIELD-SYMBOLS <temp13> LIKE LINE OF mt_id.
    DATA temp14 LIKE sy-tabix.
    temp14 = sy-tabix.
    READ TABLE mt_id INDEX 50 ASSIGNING <temp13>.
    sy-tabix = temp14.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp13> INTO TABLE temp13.
    FIELD-SYMBOLS <temp15> LIKE LINE OF mt_id.
    DATA temp16 LIKE sy-tabix.
    temp16 = sy-tabix.
    READ TABLE mt_id INDEX 51 ASSIGNING <temp15>.
    sy-tabix = temp16.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp15> INTO TABLE temp13.
    FIELD-SYMBOLS <temp17> LIKE LINE OF mt_id.
    DATA temp18 LIKE sy-tabix.
    temp18 = sy-tabix.
    READ TABLE mt_id INDEX 52 ASSIGNING <temp17>.
    sy-tabix = temp18.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    INSERT <temp17> INTO TABLE temp13.
    DATA lt_exp LIKE temp13.
    lt_exp = temp13.
    SORT lt_exp.
    cl_abap_unit_assert=>assert_equals( exp = lt_exp
                                        act = ids( app( test )->t_row ) ).
  ENDMETHOD.

  METHOD filter_wrong_date.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    DATA temp19 TYPE REF TO z2ui5_cl_ifm_app.
    CREATE OBJECT temp19 TYPE z2ui5_cl_ifm_app.
    test = z2ui5_cl_ui5_test=>start( temp19 ).

    test->set_model( path = `/S_FILTER/DATE_TO`
                     val  = `20261332`
        )->event( `FILTER` ).

    DATA lt_message TYPE z2ui5_cl_ui5_test=>ty_t_message.
    lt_message = test->messages( ).
    FIELD-SYMBOLS <temp15> LIKE LINE OF lt_message.
    DATA temp16 LIKE sy-tabix.
    temp16 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp15>.
    sy-tabix = temp16.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = <temp15>-type ).
    FIELD-SYMBOLS <temp17> LIKE LINE OF lt_message.
    DATA temp18 LIKE sy-tabix.
    temp18 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp17>.
    sy-tabix = temp18.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `*20261332 is no date*`
                                         act = <temp17>-text ).
  ENDMETHOD.

  METHOD more.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    DATA temp20 TYPE REF TO z2ui5_cl_ifm_app.
    CREATE OBJECT temp20 TYPE z2ui5_cl_ifm_app.
    test = z2ui5_cl_ui5_test=>start( temp20 ).
    test->set_model( path = `/S_FILTER/INTERFACE`
                     val  = c_interface )->event( `FILTER` ).

    test->event( `MORE` ).

    " the second page adds the rest, none twice
    DATA lo_app TYPE REF TO z2ui5_cl_ifm_app.
    lo_app = app( test ).
    DATA lt_exp LIKE mt_id.
    lt_exp = mt_id.
    SORT lt_exp.
    cl_abap_unit_assert=>assert_equals( exp = lt_exp
                                        act = ids( lo_app->t_row ) ).
    cl_abap_unit_assert=>assert_false( lo_app->more_visible ).
  ENDMETHOD.

  METHOD select.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    DATA temp22 TYPE REF TO z2ui5_cl_ifm_app.
    CREATE OBJECT temp22 TYPE z2ui5_cl_ifm_app.
    test = z2ui5_cl_ui5_test=>start( temp22 ).
    DATA lv_id LIKE LINE OF mt_id.
    FIELD-SYMBOLS <temp23> LIKE LINE OF mt_id.
    DATA temp24 LIKE sy-tabix.
    temp24 = sy-tabix.
    READ TABLE mt_id INDEX lines( mt_id ) ASSIGNING <temp23>.
    sy-tabix = temp24.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_id = <temp23>.
    test->set_model( path = `/S_FILTER/INTERFACE`
                     val  = c_interface
        )->set_model( path = `/S_FILTER/STATUS`
                      val  = z2ui5_if_ifm_types=>cs_status-failed
        )->event( `FILTER` ).

    DATA temp19 TYPE string_table.
    CLEAR temp19.
    INSERT lv_id INTO TABLE temp19.
    test->event( val   = `SELECT`
                 t_arg = temp19 ).

    " the message is on screen ...
    DATA temp21 TYPE REF TO z2ui5_cl_ifm_app_msg.
    temp21 ?= test->nav_called( ).
    DATA lo_message LIKE temp21.
    lo_message = temp21.
    cl_abap_unit_assert=>assert_equals( exp = lv_id
                                        act = lo_message->s_head-id ).
    DATA temp5 TYPE xsdboolean.
    temp5 = boolc( test->view_xml( ) CS `ObjectHeader` ).
    cl_abap_unit_assert=>assert_true( temp5 ).

    " ... and back in the list the filter is kept
    test->leave( ).

    DATA lo_app TYPE REF TO z2ui5_cl_ifm_app.
    lo_app = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = c_interface
                                        act = lo_app->s_filter-interface ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = lo_app->s_filter-status ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_app->t_row ) ).
    DATA temp6 TYPE xsdboolean.
    temp6 = boolc( test->view_xml( ) CS `SegmentedButton` ).
    cl_abap_unit_assert=>assert_true( temp6 ).
  ENDMETHOD.

ENDCLASS.


"! Process again for the ticked rows of the list.
CLASS ltcl_restart_many DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_APP_RESTART`.

    DATA mt_failed TYPE string_table.

    METHODS setup.
    METHODS teardown.
    METHODS clear.

    METHODS start
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_ui5_test.

    METHODS ticked_failed_again FOR TESTING RAISING cx_static_check.
    METHODS none_ticked         FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_restart_many IMPLEMENTATION.

  METHOD setup.
    clear( ).
    " a handler class that cannot be created: a restart fails again - no
    " handler class exists outside the test includes (AGENTS.md, 2.3)
    DATA temp22 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp22.
    temp22-name = c_interface.
    temp22-direction = `IN`.
    temp22-handler_class = `ZCL_ACME_GONE`.
    z2ui5_cl_ifm_db=>interface_save( temp22 ).
    DO 2 TIMES.
      INSERT z2ui5_cl_ifm=>log( interface = c_interface
                                payload   = `{}`
                                status    = z2ui5_if_ifm_types=>cs_status-failed
                                error     = `Customer 4711 does not exist` ) INTO TABLE mt_failed.
    ENDDO.
    z2ui5_cl_ifm=>log( interface = c_interface
                       payload   = `{}` ).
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

  METHOD start.
    DATA temp23 TYPE REF TO z2ui5_cl_ifm_app.
    CREATE OBJECT temp23 TYPE z2ui5_cl_ifm_app.
    result = z2ui5_cl_ui5_test=>start( temp23 ).
    result->set_model( path = `/S_FILTER/INTERFACE`
                       val  = c_interface )->event( `FILTER` ).
  ENDMETHOD.

  METHOD ticked_failed_again.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = start( ).

    " all three ticked: two failed, one processed
    test->set_model( path = `/T_ROW/0/SELECTED`
                     val  = abap_true
        )->set_model( path = `/T_ROW/1/SELECTED`
                      val  = abap_true
        )->set_model( path = `/T_ROW/2/SELECTED`
                      val  = abap_true
        )->event( `RESTART_MANY` ).

    DATA temp24 TYPE REF TO z2ui5_cl_ifm_app.
    temp24 ?= test->app( ).
    DATA lo_app LIKE temp24.
    lo_app = temp24.
    DATA temp25 TYPE z2ui5_cl_ifm_app=>ty_s_restart.
    CLEAR temp25.
    temp25-failed = 2.
    temp25-skipped = 1.
    cl_abap_unit_assert=>assert_equals( exp = temp25
                                        act = lo_app->s_restart ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lo_app->t_failed ) ).
    FIELD-SYMBOLS <temp26> LIKE LINE OF lo_app->t_failed.
    DATA temp27 LIKE sy-tabix.
    temp27 = sy-tabix.
    READ TABLE lo_app->t_failed INDEX 1 ASSIGNING <temp26>.
    sy-tabix = temp27.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = c_interface
                                        act = <temp26>-interface ).
    FIELD-SYMBOLS <temp28> LIKE LINE OF lo_app->t_failed.
    DATA temp29 LIKE sy-tabix.
    temp29 = sy-tabix.
    READ TABLE lo_app->t_failed INDEX 1 ASSIGNING <temp28>.
    sy-tabix = temp29.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `The handler class ZCL_ACME_GONE cannot be created*`
                                         act = <temp28>-error ).

    DATA lv_popup TYPE string.
    lv_popup = test->popup_xml( ).
    DATA temp7 TYPE xsdboolean.
    temp7 = boolc( lv_popup CS `Failed again` ).
    cl_abap_unit_assert=>assert_true( temp7 ).
    DATA temp8 TYPE xsdboolean.
    temp8 = boolc( lv_popup CS `Processed` ).
    cl_abap_unit_assert=>assert_true( temp8 ).

    " the list is read again: the filter stays, the ticks and the old errors go
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lo_app->t_row ) ).
    DATA temp9 TYPE xsdboolean.
    DATA temp10 LIKE sy-subrc.
    DATA temp11 LIKE sy-subrc.
    DATA temp12 LIKE sy-tabix.
    temp11 = sy-subrc.
    temp12 = sy-tabix.
    READ TABLE lo_app->t_row WITH KEY selected = abap_true TRANSPORTING NO FIELDS.
    temp10 = sy-subrc.
    sy-subrc = temp11.
    sy-tabix = temp12.
    temp9 = boolc( temp10 = 0 ).
    cl_abap_unit_assert=>assert_false( temp9 ).
    DATA lv_id LIKE LINE OF mt_failed.
    LOOP AT mt_failed INTO lv_id.
      DATA lt_history TYPE z2ui5_cl_ifm_db=>ty_t_history.
      lt_history = z2ui5_cl_ifm_db=>history_read( lv_id ).
      FIELD-SYMBOLS <temp30> LIKE LINE OF lt_history.
      DATA temp31 LIKE sy-tabix.
      temp31 = sy-tabix.
      READ TABLE lt_history INDEX lines( lt_history ) - 1 ASSIGNING <temp30>.
      sy-tabix = temp31.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      cl_abap_unit_assert=>assert_equals( exp = `RESTARTED`
                                          act = <temp30>-action ).
      FIELD-SYMBOLS <temp32> LIKE LINE OF lo_app->t_row.
      DATA temp33 LIKE sy-tabix.
      temp33 = sy-tabix.
      READ TABLE lo_app->t_row WITH KEY id = lv_id ASSIGNING <temp32>.
      sy-tabix = temp33.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      cl_abap_unit_assert=>assert_char_cp( exp = `The handler class ZCL_ACME_GONE*`
                                           act = <temp32>-error ).
    ENDLOOP.
  ENDMETHOD.

  METHOD none_ticked.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    test = start( ).

    test->event( `RESTART_MANY` ).

    DATA lt_message TYPE z2ui5_cl_ui5_test=>ty_t_message.
    lt_message = test->messages( ).
    FIELD-SYMBOLS <temp34> LIKE LINE OF lt_message.
    DATA temp35 LIKE sy-tabix.
    temp35 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp34>.
    sy-tabix = temp35.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Tick the failed messages to process again`
                                        act = <temp34>-text ).
    cl_abap_unit_assert=>assert_initial( test->popup_xml( ) ).
  ENDMETHOD.

ENDCLASS.
