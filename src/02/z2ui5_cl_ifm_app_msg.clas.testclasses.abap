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
    z2ui5_cl_ifm_db=>interface_save( VALUE #( name          = c_interface
                                              direction     = `IN`
                                              handler_class = `ZCL_ACME_GONE` ) ).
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
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    DATA(lo_app) = CAST z2ui5_cl_ifm_app_msg( test->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_app_msg=>ty_s_head( id           = mv_failed
                                                                                     status       = `FAILED`
                                                                                     status_state = `Error`
                                                                                     interface    = c_interface
                                                                                     direction    = `IN`
                                                                                     partner      = `ACME GmbH`
                                                                                     time         = lo_app->s_head-time
                                                                                     version      = 1
                                                                                     error        = `Customer 4711 does not exist`
                                                                                     error_field  = `Field: CUSTOMER`
                                                                                     has_error    = abap_true )
                                        act = lo_app->s_head ).
    cl_abap_unit_assert=>assert_not_initial( lo_app->s_head-time ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_t_key( ( name = `KEY` value = `4500000001` ) )
                                        act = lo_app->t_key ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_ifm_pretty=>json( `{"order":"4500000001","customer":"4711"}` )
                                        act = lo_app->content ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo_app->content CS |\n  "customer": "4711"| ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lo_app->t_history ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Logged`
                                        act = lo_app->t_history[ 1 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `Customer 4711 does not exist`
                                        act = lo_app->t_history[ 1 ]-text ).

    DATA(lv_xml) = test->view_xml( ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_xml CS `MessageStrip` ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_xml CS `showNavButton="true"` ) ).
  ENDMETHOD.

  METHOD processed_message.
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_processed ) ).

    DATA(lo_app) = CAST z2ui5_cl_ifm_app_msg( test->app( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lo_app->s_head-status_state ).
    cl_abap_unit_assert=>assert_false( lo_app->s_head-has_error ).
    cl_abap_unit_assert=>assert_initial( lo_app->s_head-error_field ).
    cl_abap_unit_assert=>assert_initial( lo_app->t_key ).
    cl_abap_unit_assert=>assert_equals( exp = |<order>\n  <customer>Example AG</customer>\n</order>|
                                        act = lo_app->content ).
  ENDMETHOD.

  METHOD unknown_message.
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( `00000000000000000000000000NOWHERE` ) ).

    DATA(lt_message) = test->messages( ).
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = lt_message[ 1 ]-type ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*not stored here*`
                                         act = lt_message[ 1 ]-text ).
  ENDMETHOD.

  METHOD app.
    result = CAST #( test->app( ) ).
  ENDMETHOD.

  METHOD buttons_failed.
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_app_msg=>ty_s_ui( show_edit    = abap_true
                                                                                   show_restart = abap_true )
                                        act = app( test )->s_ui ).
    DATA(lv_xml) = test->view_xml( ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_xml CS `Process again` ) ).
  ENDMETHOD.

  METHOD buttons_processed.
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_processed ) ).

    cl_abap_unit_assert=>assert_initial( app( test )->s_ui ).
  ENDMETHOD.

  METHOD edit_and_save.
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    test->event( `EDIT` ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_app_msg=>ty_s_ui( edit      = abap_true
                                                                                   show_save = abap_true )
                                        act = app( test )->s_ui ).

    test->set_model( path = `/CONTENT`
                     val  = `{"order":"4500000001","customer":"4712"}` )->event( `SAVE` ).

    DATA(lt_message) = test->messages( ).
    cl_abap_unit_assert=>assert_equals( exp = `Saved as version 2`
                                        act = lt_message[ 1 ]-text ).
    DATA(lo_app) = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lo_app->s_head-version ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_ifm_pretty=>json( `{"order":"4500000001","customer":"4712"}` )
                                        act = lo_app->content ).
    cl_abap_unit_assert=>assert_false( lo_app->s_ui-edit ).
    cl_abap_unit_assert=>assert_true( lo_app->s_ui-show_restart ).
    cl_abap_unit_assert=>assert_equals( exp = `Changed`
                                        act = lo_app->t_history[ lines( lo_app->t_history ) ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `{"order":"4500000001","customer":"4712"}`
                                        act = z2ui5_cl_ifm_db=>content_read( id      = mv_failed
                                                                             version = 2 )-payload ).
  ENDMETHOD.

  METHOD save_unchanged.
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    test->event( `EDIT` )->event( `SAVE` ).

    DATA(lt_message) = test->messages( ).
    cl_abap_unit_assert=>assert_equals( exp = `No changes`
                                        act = lt_message[ 1 ]-text ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = app( test )->s_head-version ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm_db=>content_read_all( mv_failed ) ) ).
  ENDMETHOD.

  METHOD cancel.
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).
    DATA(lv_shown) = app( test )->content.

    test->event( `EDIT` )->set_model( path = `/CONTENT`
                                      val  = `typed and thrown away` )->event( `CANCEL` ).

    DATA(lo_app) = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = lv_shown
                                        act = lo_app->content ).
    cl_abap_unit_assert=>assert_false( lo_app->s_ui-edit ).
    cl_abap_unit_assert=>assert_true( lo_app->s_ui-show_edit ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( z2ui5_cl_ifm_db=>content_read_all( mv_failed ) ) ).
  ENDMETHOD.

  METHOD restart_fails.
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_failed ) ).

    test->event( `RESTART` ).

    DATA(lt_message) = test->messages( ).
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = lt_message[ 1 ]-type ).
    cl_abap_unit_assert=>assert_char_cp( exp = `Failed again: The handler class ZCL_ACME_GONE cannot be created*`
                                         act = lt_message[ 1 ]-text ).
    DATA(lo_app) = app( test ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = lo_app->s_head-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `The handler class ZCL_ACME_GONE*`
                                         act = lo_app->s_head-error ).
    DATA(lv_lines) = lines( lo_app->t_history ).
    cl_abap_unit_assert=>assert_equals( exp = `Restarted`
                                        act = lo_app->t_history[ lv_lines - 1 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `Failed`
                                        act = lo_app->t_history[ lv_lines ]-action ).
  ENDMETHOD.

  METHOD restart_refused.
    " the button is not there for a processed message - the event is refused all the same
    DATA(test) = z2ui5_cl_ui5_test=>start( z2ui5_cl_ifm_app_msg=>factory( mv_processed ) ).

    test->event( `RESTART` ).

    DATA(lt_message) = test->messages( ).
    cl_abap_unit_assert=>assert_equals( exp = `error`
                                        act = lt_message[ 1 ]-type ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*only a failed message*`
                                         act = lt_message[ 1 ]-text ).
  ENDMETHOD.

ENDCLASS.
