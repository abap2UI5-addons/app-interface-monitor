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
