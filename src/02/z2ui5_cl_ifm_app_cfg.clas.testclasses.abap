CLASS ltcl_config DEFINITION FINAL FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.
  PRIVATE SECTION.
    CONSTANTS c_name TYPE string VALUE `TEST_CFG_REGISTRY`.
    METHODS teardown.
    METHODS lifecycle FOR TESTING RAISING cx_static_check.
    METHODS invalid_days FOR TESTING RAISING cx_static_check.
ENDCLASS.

CLASS ltcl_config IMPLEMENTATION.
  METHOD teardown.
    z2ui5_cl_ifm_db=>interface_delete( c_name ).
  ENDMETHOD.

  METHOD lifecycle.
    DATA(test) = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app_cfg( ) ).
    test->set_model( path = `/FORM/NAME` val = c_name )->event( `SAVE` ).
    cl_abap_unit_assert=>assert_equals( act = z2ui5_cl_ifm=>get_interface( c_name )-direction exp = `IN` ).
    test->event( val = `PICK` t_arg = VALUE #( ( c_name ) ) ).
    test->set_model( path = `/FORM/DESCRIPTION` val = `Updated` )->event( `SAVE` ).
    cl_abap_unit_assert=>assert_equals( act = z2ui5_cl_ifm=>get_interface( c_name )-description exp = `Updated` ).
    test->event( val = `PICK` t_arg = VALUE #( ( c_name ) ) ).
    test->event( `DELETE` ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>interface_read( c_name ) ).
    test->event( `CONFIRM` ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( c_name ) ).
  ENDMETHOD.

  METHOD invalid_days.
    DATA(test) = z2ui5_cl_ui5_test=>start( NEW z2ui5_cl_ifm_app_cfg( ) ).
    test->set_model( path = `/FORM/NAME` val = c_name )->set_model( path = `/DAYS` val = `-1` )->event( `SAVE` ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( c_name ) ).
  ENDMETHOD.
ENDCLASS.
