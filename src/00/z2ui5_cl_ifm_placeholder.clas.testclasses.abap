CLASS ltcl_test DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS name FOR TESTING.

ENDCLASS.


CLASS ltcl_test IMPLEMENTATION.

  METHOD name.
    cl_abap_unit_assert=>assert_equals( exp = `IFM`
                                        act = z2ui5_cl_ifm_placeholder=>name( ) ).
  ENDMETHOD.

ENDCLASS.
