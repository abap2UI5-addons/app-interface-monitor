"! The five tables exist in the database: a row of each is written and read
"! back, and removed again.
CLASS ltcl_tables DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_id TYPE c LENGTH 32 VALUE `00000000000000000000000000TABLES`.
    CONSTANTS c_interface TYPE c LENGTH 30 VALUE `TEST_TABLES`.

    METHODS teardown.
    METHODS interface_row FOR TESTING.
    METHODS message_row   FOR TESTING.
    METHODS key_row       FOR TESTING.
    METHODS content_row   FOR TESTING.
    METHODS history_row   FOR TESTING.

ENDCLASS.


CLASS ltcl_tables IMPLEMENTATION.

  METHOD teardown.
    DELETE FROM z2ui5_t_ifm_01 WHERE name = @c_interface.
    DELETE FROM z2ui5_t_ifm_02 WHERE id = @c_id.
    DELETE FROM z2ui5_t_ifm_03 WHERE id = @c_id.
    DELETE FROM z2ui5_t_ifm_04 WHERE id = @c_id.
    DELETE FROM z2ui5_t_ifm_05 WHERE id = @c_id.
  ENDMETHOD.

  METHOD interface_row.
    DATA(ls_row) = VALUE z2ui5_cl_ifm_db=>ty_s_interface( name           = c_interface
                                                          direction      = `IN`
                                                          handler_class  = `ZCL_ACME_ORDER`
                                                          responsible    = `CLERK`
                                                          retention_days = 30
                                                          auth_group     = `SD`
                                                          description    = `Orders of ACME GmbH` ).
    INSERT z2ui5_t_ifm_01 FROM @ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    SELECT SINGLE * FROM z2ui5_t_ifm_01 WHERE name = @c_interface INTO @DATA(ls_read).
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

  METHOD message_row.
    DATA(ls_row) = VALUE z2ui5_cl_ifm_db=>ty_s_message( id          = c_id
                                                        interface   = c_interface
                                                        direction   = `IN`
                                                        status      = `FAILED`
                                                        partner     = `ACME GmbH`
                                                        timestamp   = '20261216120000'
                                                        error       = `Customer 4711 does not exist`
                                                        error_field = `CUSTOMER`
                                                        version     = 1 ).
    INSERT z2ui5_t_ifm_02 FROM @ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    SELECT SINGLE * FROM z2ui5_t_ifm_02 WHERE id = @c_id INTO @DATA(ls_read).
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

  METHOD key_row.
    DATA(ls_row) = VALUE z2ui5_cl_ifm_db=>ty_s_key( id    = c_id
                                                    name  = `ORDER`
                                                    value = `4500000001` ).
    INSERT z2ui5_t_ifm_03 FROM @ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    SELECT SINGLE * FROM z2ui5_t_ifm_03 WHERE id = @c_id AND name = `ORDER` INTO @DATA(ls_read).
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

  METHOD content_row.
    DATA(ls_row) = VALUE z2ui5_cl_ifm_db=>ty_s_content( id        = c_id
                                                        version   = 1
                                                        payload   = `{"customer":"4711"}`
                                                        uname     = `CLERK`
                                                        timestamp = '20261216120000' ).
    INSERT z2ui5_t_ifm_04 FROM @ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    SELECT SINGLE * FROM z2ui5_t_ifm_04 WHERE id = @c_id AND version = 1 INTO @DATA(ls_read).
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

  METHOD history_row.
    DATA(ls_row) = VALUE z2ui5_cl_ifm_db=>ty_s_history( id        = c_id
                                                        counter   = 1
                                                        timestamp = '20261216120000'
                                                        uname     = `CLERK`
                                                        action    = `RECEIVED`
                                                        text      = `Received from ACME GmbH` ).
    INSERT z2ui5_t_ifm_05 FROM @ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    SELECT SINGLE * FROM z2ui5_t_ifm_05 WHERE id = @c_id AND counter = 1 INTO @DATA(ls_read).
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

ENDCLASS.
