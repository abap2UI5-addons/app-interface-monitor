CLASS ltcl_idoc DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    METHODS states FOR TESTING.
    METHODS invalid_id FOR TESTING.
ENDCLASS.

CLASS ltcl_idoc IMPLEMENTATION.
  METHOD states.
    DATA lo_adapter TYPE REF TO z2ui5_if_ifm_adapter.
    CREATE OBJECT lo_adapter TYPE z2ui5_cl_ifm_adp_idoc.
    cl_abap_unit_assert=>assert_equals( act = lo_adapter->name( ) exp = `IDOC` ).
    cl_abap_unit_assert=>assert_equals( act = z2ui5_cl_ifm_adp_idoc=>status( `51` ) exp = `FAILED` ).
    cl_abap_unit_assert=>assert_equals( act = z2ui5_cl_ifm_adp_idoc=>status( `53` ) exp = `PROCESSED` ).
    cl_abap_unit_assert=>assert_equals( act = z2ui5_cl_ifm_adp_idoc=>status( `64` ) exp = `RECEIVED` ).
  ENDMETHOD.

  METHOD invalid_id.
    DATA lo_adapter TYPE REF TO z2ui5_cl_ifm_adp_idoc.
    CREATE OBJECT lo_adapter TYPE z2ui5_cl_ifm_adp_idoc.
    TRY.
        lo_adapter->z2ui5_if_ifm_adapter~read( `IDOC:bad` ).
        cl_abap_unit_assert=>fail( ).
      CATCH z2ui5_cx_ifm_error.
        RETURN.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
