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

ENDCLASS.


CLASS ltcl_app_msg IMPLEMENTATION.

  METHOD setup.
    clear( ).
    z2ui5_cl_ifm=>register( VALUE #( name      = c_interface
                                     direction = z2ui5_if_ifm_types=>cs_direction-in ) ).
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

ENDCLASS.
