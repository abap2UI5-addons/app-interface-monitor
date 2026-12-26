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
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    DATA temp2 TYPE REF TO z2ui5_cl_ifm_app_cfg.
    CREATE OBJECT temp2 TYPE z2ui5_cl_ifm_app_cfg.
    test = z2ui5_cl_ui5_test=>start( temp2 ).
    test->set_model( path = `/FORM/NAME` val = c_name )->event( `SAVE` ).
    cl_abap_unit_assert=>assert_equals( act = z2ui5_cl_ifm=>get_interface( c_name )-direction exp = `IN` ).
    DATA temp1 TYPE string_table.
    CLEAR temp1.
    INSERT c_name INTO TABLE temp1.
    test->event( val = `PICK` t_arg = temp1 ).
    test->set_model( path = `/FORM/DESCRIPTION` val = `Updated` )->event( `SAVE` ).
    cl_abap_unit_assert=>assert_equals( act = z2ui5_cl_ifm=>get_interface( c_name )-description exp = `Updated` ).
    DATA temp3 TYPE string_table.
    CLEAR temp3.
    INSERT c_name INTO TABLE temp3.
    test->event( val = `PICK` t_arg = temp3 ).
    test->event( `DELETE` ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>interface_read( c_name ) ).
    test->event( `CONFIRM` ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( c_name ) ).
  ENDMETHOD.

  METHOD invalid_days.
    DATA test TYPE REF TO z2ui5_cl_ui5_test.
    DATA temp3 TYPE REF TO z2ui5_cl_ifm_app_cfg.
    CREATE OBJECT temp3 TYPE z2ui5_cl_ifm_app_cfg.
    test = z2ui5_cl_ui5_test=>start( temp3 ).
    test->set_model( path = `/FORM/NAME` val = c_name )->set_model( path = `/DAYS` val = `-1` )->event( `SAVE` ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( c_name ) ).
  ENDMETHOD.
ENDCLASS.
