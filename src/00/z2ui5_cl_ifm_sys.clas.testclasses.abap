"! A commit keeps what a rollback after it would undo.
CLASS ltcl_sys DEFINITION FINAL
  FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE string VALUE `TEST_SYS_COMMIT`.

    METHODS teardown.
    METHODS db_commit FOR TESTING.

ENDCLASS.


CLASS ltcl_sys IMPLEMENTATION.

  METHOD teardown.
    z2ui5_cl_ifm_db=>interface_delete( c_interface ).
    z2ui5_cl_ifm_sys=>db_commit( ).
  ENDMETHOD.

  METHOD db_commit.
    DATA temp1 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp1.
    temp1-name = c_interface.
    z2ui5_cl_ifm_db=>interface_save( temp1 ).

    z2ui5_cl_ifm_sys=>db_commit( ).
    z2ui5_cl_ifm_context=>db_rollback( ).

    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>interface_read( c_interface ) ).
  ENDMETHOD.

ENDCLASS.
