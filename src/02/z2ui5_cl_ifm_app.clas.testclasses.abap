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
    z2ui5_cl_ifm=>register( VALUE #( name        = c_interface
                                     direction   = z2ui5_if_ifm_types=>cs_direction-in
                                     description = `Orders of ACME GmbH` ) ).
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
    result = CAST #( test->app( ) ).
  ENDMETHOD.

  METHOD ids.
    LOOP AT rows REFERENCE INTO DATA(lr_row).
      INSERT lr_row->id INTO TABLE result.
    ENDLOOP.
    SORT result.
  ENDMETHOD.

  METHOD start_shows_list.
    DATA(test) = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app( ) ).

    DATA(lv_xml) = test->view_xml( ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_xml CS `SegmentedButton` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_xml CS `ColumnListItem` ) ).

    DATA(lo_app) = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_ifm_app=>c_page_size
                                        act = lines( lo_app->t_row ) ).
    cl_abap_unit_assert=>assert_true( lo_app->more_visible ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lo_app->t_interface[ name = c_interface ] ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 4
                                        act = lines( lo_app->t_status ) ).
    cl_abap_unit_assert=>assert_initial( lo_app->t_status[ 1 ]-key ).
  ENDMETHOD.

  METHOD filter_by_status.
    DATA(test) = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app( ) ).

    test->set_model( path = `/S_FILTER/INTERFACE`
                     val  = c_interface
        )->set_model( path = `/S_FILTER/STATUS`
                      val  = z2ui5_if_ifm_types=>cs_status-failed
        )->event( `FILTER` ).

    DATA(lo_app) = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_app->t_row ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_app=>ty_s_row( id           = mt_id[ lines( mt_id ) ]
                                                                                status       = `FAILED`
                                                                                status_state = `Error`
                                                                                interface    = c_interface
                                                                                time         = lo_app->t_row[ 1 ]-time
                                                                                error        = `Customer 4711 does not exist` )
                                        act = lo_app->t_row[ 1 ] ).
    cl_abap_unit_assert=>assert_not_initial( lo_app->t_row[ 1 ]-time ).
    cl_abap_unit_assert=>assert_false( lo_app->more_visible ).
    cl_abap_unit_assert=>assert_equals( exp = `Failed (1)`
                                        act = lo_app->t_status[ key = `FAILED` ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = |Processed ({ z2ui5_cl_ifm_app=>c_page_size + 2 })|
                                        act = lo_app->t_status[ key = `PROCESSED` ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = test->model( `/S_FILTER/STATUS` ) ).
  ENDMETHOD.

  METHOD filter_by_key.
    DATA(test) = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app( ) ).

    test->set_model( path = `/S_FILTER/KEY_NAME`
                     val  = `key`
        )->set_model( path = `/S_FILTER/KEY_VALUE`
                      val  = `5*`
        )->set_model( path = `/S_FILTER/DATE_FROM`
                      val  = `20000101`
        )->event( `FILTER` ).

    " 5, 50, 51, 52 - the keys of the processed messages that start with 5
    DATA(lt_exp) = VALUE string_table( ( mt_id[ 5 ] ) ( mt_id[ 50 ] ) ( mt_id[ 51 ] ) ( mt_id[ 52 ] ) ).
    SORT lt_exp.
    cl_abap_unit_assert=>assert_equals( exp = lt_exp
                                        act = ids( app( test )->t_row ) ).
  ENDMETHOD.

  METHOD filter_wrong_date.
    DATA(test) = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app( ) ).

    test->set_model( path = `/S_FILTER/DATE_TO`
                     val  = `20261332`
        )->event( `FILTER` ).

    DATA(lt_message) = test->messages( ).
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = lt_message[ 1 ]-type ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*20261332 is no date*`
                                         act = lt_message[ 1 ]-text ).
  ENDMETHOD.

  METHOD more.
    DATA(test) = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app( ) ).
    test->set_model( path = `/S_FILTER/INTERFACE`
                     val  = c_interface )->event( `FILTER` ).

    test->event( `MORE` ).

    " the second page adds the rest, none twice
    DATA(lo_app) = app( test ).
    DATA(lt_exp) = mt_id.
    SORT lt_exp.
    cl_abap_unit_assert=>assert_equals( exp = lt_exp
                                        act = ids( lo_app->t_row ) ).
    cl_abap_unit_assert=>assert_false( lo_app->more_visible ).
  ENDMETHOD.

  METHOD select.
    DATA(test) = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app( ) ).
    DATA(lv_id) = mt_id[ lines( mt_id ) ].
    test->set_model( path = `/S_FILTER/INTERFACE`
                     val  = c_interface
        )->set_model( path = `/S_FILTER/STATUS`
                      val  = z2ui5_if_ifm_types=>cs_status-failed
        )->event( `FILTER` ).

    test->event( val   = `SELECT`
                 t_arg = VALUE #( ( lv_id ) ) ).

    " the message is on screen ...
    DATA(lo_message) = CAST z2ui5_cl_ifm_app_msg( test->nav_called( ) ).
    cl_abap_unit_assert=>assert_equals( exp = lv_id
                                        act = lo_message->s_head-id ).
    cl_abap_unit_assert=>assert_true( xsdbool( test->view_xml( ) CS `ObjectHeader` ) ).

    " ... and back in the list the filter is kept
    test->leave( ).

    DATA(lo_app) = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = c_interface
                                        act = lo_app->s_filter-interface ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = lo_app->s_filter-status ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_app->t_row ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( test->view_xml( ) CS `SegmentedButton` ) ).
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
    z2ui5_cl_ifm_db=>interface_save( VALUE #( name          = c_interface
                                              direction     = `IN`
                                              handler_class = `ZCL_ACME_GONE` ) ).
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
    result = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app( ) ).
    result->set_model( path = `/S_FILTER/INTERFACE`
                       val  = c_interface )->event( `FILTER` ).
  ENDMETHOD.

  METHOD ticked_failed_again.
    DATA(test) = start( ).

    " all three ticked: two failed, one processed
    test->set_model( path = `/T_ROW/0/SELECTED`
                     val  = abap_true
        )->set_model( path = `/T_ROW/1/SELECTED`
                      val  = abap_true
        )->set_model( path = `/T_ROW/2/SELECTED`
                      val  = abap_true
        )->event( `RESTART_MANY` ).

    DATA(lo_app) = CAST z2ui5_cl_ifm_app( test->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_app=>ty_s_restart( failed  = 2
                                                                                    skipped = 1 )
                                        act = lo_app->s_restart ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lo_app->t_failed ) ).
    cl_abap_unit_assert=>assert_equals( exp = c_interface
                                        act = lo_app->t_failed[ 1 ]-interface ).
    cl_abap_unit_assert=>assert_char_cp( exp = `The handler class ZCL_ACME_GONE cannot be created*`
                                         act = lo_app->t_failed[ 1 ]-error ).

    DATA(lv_popup) = test->popup_xml( ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_popup CS `Failed again` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_popup CS `Processed` ) ).

    " the list is read again: the filter stays, the ticks and the old errors go
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lo_app->t_row ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lo_app->t_row[ selected = abap_true ] ) ) ).
    LOOP AT mt_failed INTO DATA(lv_id).
      DATA(lt_history) = z2ui5_cl_ifm_db=>history_read( lv_id ).
      cl_abap_unit_assert=>assert_equals( exp = `RESTARTED`
                                          act = lt_history[ lines( lt_history ) - 1 ]-action ).
      cl_abap_unit_assert=>assert_char_cp( exp = `The handler class ZCL_ACME_GONE*`
                                           act = lo_app->t_row[ id = lv_id ]-error ).
    ENDLOOP.
  ENDMETHOD.

  METHOD none_ticked.
    DATA(test) = start( ).

    test->event( `RESTART_MANY` ).

    DATA(lt_message) = test->messages( ).
    cl_abap_unit_assert=>assert_equals( exp = `Tick the failed messages to process again`
                                        act = lt_message[ 1 ]-text ).
    cl_abap_unit_assert=>assert_initial( test->popup_xml( ) ).
  ENDMETHOD.

ENDCLASS.
