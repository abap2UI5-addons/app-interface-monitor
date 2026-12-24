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
    DELETE FROM z2ui5_t_ifm_01 WHERE name = c_interface.
    DELETE FROM z2ui5_t_ifm_02 WHERE id = c_id.
    DELETE FROM z2ui5_t_ifm_03 WHERE id = c_id.
    DELETE FROM z2ui5_t_ifm_04 WHERE id = c_id.
    DELETE FROM z2ui5_t_ifm_05 WHERE id = c_id.
  ENDMETHOD.

  METHOD interface_row.
    DATA temp1 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp1.
    temp1-name = c_interface.
    temp1-direction = `IN`.
    temp1-handler_class = `ZCL_ACME_ORDER`.
    temp1-responsible = `CLERK`.
    temp1-retention_days = 30.
    temp1-auth_group = `SD`.
    temp1-description = `Orders of ACME GmbH`.
    DATA ls_row LIKE temp1.
    ls_row = temp1.
    INSERT z2ui5_t_ifm_01 FROM ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    DATA ls_read TYPE z2ui5_t_ifm_01.
    SELECT SINGLE * FROM z2ui5_t_ifm_01 INTO ls_read WHERE name = c_interface.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

  METHOD message_row.
    DATA temp2 TYPE z2ui5_cl_ifm_db=>ty_s_message.
    CLEAR temp2.
    temp2-id = c_id.
    temp2-interface = c_interface.
    temp2-direction = `IN`.
    temp2-status = `FAILED`.
    temp2-partner = `ACME GmbH`.
    temp2-timestamp = '20261216120000'.
    temp2-error = `Customer 4711 does not exist`.
    temp2-error_field = `CUSTOMER`.
    temp2-version = 1.
    DATA ls_row LIKE temp2.
    ls_row = temp2.
    INSERT z2ui5_t_ifm_02 FROM ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    DATA ls_read TYPE z2ui5_t_ifm_02.
    SELECT SINGLE * FROM z2ui5_t_ifm_02 INTO ls_read WHERE id = c_id.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

  METHOD key_row.
    DATA temp3 TYPE z2ui5_cl_ifm_db=>ty_s_key.
    CLEAR temp3.
    temp3-id = c_id.
    temp3-name = `ORDER`.
    temp3-value = `4500000001`.
    DATA ls_row LIKE temp3.
    ls_row = temp3.
    INSERT z2ui5_t_ifm_03 FROM ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    DATA ls_read TYPE z2ui5_t_ifm_03.
    SELECT SINGLE * FROM z2ui5_t_ifm_03 INTO ls_read WHERE id = c_id AND name = `ORDER`.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

  METHOD content_row.
    DATA temp4 TYPE z2ui5_cl_ifm_db=>ty_s_content.
    CLEAR temp4.
    temp4-id = c_id.
    temp4-version = 1.
    temp4-payload = `{"customer":"4711"}`.
    temp4-uname = `CLERK`.
    temp4-timestamp = '20261216120000'.
    DATA ls_row LIKE temp4.
    ls_row = temp4.
    INSERT z2ui5_t_ifm_04 FROM ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    DATA ls_read TYPE z2ui5_t_ifm_04.
    SELECT SINGLE * FROM z2ui5_t_ifm_04 INTO ls_read WHERE id = c_id AND version = 1.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

  METHOD history_row.
    DATA temp5 TYPE z2ui5_cl_ifm_db=>ty_s_history.
    CLEAR temp5.
    temp5-id = c_id.
    temp5-counter = 1.
    temp5-timestamp = '20261216120000'.
    temp5-uname = `CLERK`.
    temp5-action = `RECEIVED`.
    temp5-text = `Received from ACME GmbH`.
    DATA ls_row LIKE temp5.
    ls_row = temp5.
    INSERT z2ui5_t_ifm_05 FROM ls_row.
    cl_abap_unit_assert=>assert_subrc( ).

    DATA ls_read TYPE z2ui5_t_ifm_05.
    SELECT SINGLE * FROM z2ui5_t_ifm_05 INTO ls_read WHERE id = c_id AND counter = 1.
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = ls_row
                                        act = ls_read ).
  ENDMETHOD.

ENDCLASS.


"! Every method of z2ui5_cl_ifm_db, against the database.
CLASS ltcl_db DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS c_interface TYPE c LENGTH 30 VALUE `TEST_DB`.
    CONSTANTS c_id_1 TYPE c LENGTH 32 VALUE `0000000000000000000000000000DB01`.
    CONSTANTS c_id_2 TYPE c LENGTH 32 VALUE `0000000000000000000000000000DB02`.
    CONSTANTS c_id_3 TYPE c LENGTH 32 VALUE `0000000000000000000000000000DB03`.

    METHODS setup.
    METHODS teardown.
    METHODS clear.

    METHODS interface_save_and_read FOR TESTING.
    METHODS interface_read_unknown  FOR TESTING.
    METHODS interface_read_all      FOR TESTING.
    METHODS interface_delete        FOR TESTING.
    METHODS message_read            FOR TESTING.
    METHODS message_insert_twice    FOR TESTING.
    METHODS message_update          FOR TESTING.
    METHODS message_update_unknown  FOR TESTING.
    METHODS message_search          FOR TESTING.
    METHODS message_search_max_rows FOR TESTING.
    METHODS message_count           FOR TESTING.
    METHODS message_ids_before      FOR TESTING.
    METHODS message_delete          FOR TESTING.
    METHODS key_save_and_read       FOR TESTING.
    METHODS key_ids                 FOR TESTING.
    METHODS content                 FOR TESTING.
    METHODS content_insert_twice    FOR TESTING.
    METHODS history                 FOR TESTING.
    METHODS history_insert_twice    FOR TESTING.

    METHODS where_interface
      RETURNING
        VALUE(result) TYPE z2ui5_cl_ifm_db=>ty_s_where.

ENDCLASS.


CLASS ltcl_db IMPLEMENTATION.

  METHOD setup.
    clear( ).
    DATA temp6 TYPE z2ui5_cl_ifm_db=>ty_s_message.
    CLEAR temp6.
    temp6-id = c_id_1.
    temp6-interface = c_interface.
    temp6-status = `PROCESSED`.
    temp6-timestamp = '20261201100000'.
    z2ui5_cl_ifm_db=>message_insert( temp6 ).
    DATA temp7 TYPE z2ui5_cl_ifm_db=>ty_s_message.
    CLEAR temp7.
    temp7-id = c_id_2.
    temp7-interface = c_interface.
    temp7-status = `FAILED`.
    temp7-timestamp = '20261202100000'.
    z2ui5_cl_ifm_db=>message_insert( temp7 ).
    DATA temp8 TYPE z2ui5_cl_ifm_db=>ty_s_message.
    CLEAR temp8.
    temp8-id = c_id_3.
    temp8-interface = c_interface.
    temp8-status = `FAILED`.
    temp8-timestamp = '20261203100000'.
    z2ui5_cl_ifm_db=>message_insert( temp8 ).
  ENDMETHOD.

  METHOD teardown.
    clear( ).
  ENDMETHOD.

  METHOD clear.
    DELETE FROM z2ui5_t_ifm_01 WHERE name = c_interface.
    DELETE FROM z2ui5_t_ifm_02 WHERE interface = c_interface.
    DELETE FROM z2ui5_t_ifm_03 WHERE id LIKE '0000000000000000000000000000DB%'.
    DELETE FROM z2ui5_t_ifm_04 WHERE id LIKE '0000000000000000000000000000DB%'.
    DELETE FROM z2ui5_t_ifm_05 WHERE id LIKE '0000000000000000000000000000DB%'.
  ENDMETHOD.

  METHOD where_interface.
    DATA temp9 TYPE z2ui5_cl_ifm_db=>ty_r_interface.
    CLEAR temp9.
    DATA temp10 LIKE LINE OF temp9.
    temp10-sign = `I`.
    temp10-option = `EQ`.
    temp10-low = c_interface.
    INSERT temp10 INTO TABLE temp9.
    result-t_interface = temp9.
  ENDMETHOD.

  METHOD interface_save_and_read.
    DATA temp11 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp11.
    temp11-name = c_interface.
    temp11-description = `First`.
    z2ui5_cl_ifm_db=>interface_save( temp11 ).
    DATA temp12 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp12.
    temp12-name = c_interface.
    temp12-description = `Second`.
    z2ui5_cl_ifm_db=>interface_save( temp12 ).

    cl_abap_unit_assert=>assert_equals( exp = `Second`
                                        act = z2ui5_cl_ifm_db=>interface_read( c_interface )-description ).
  ENDMETHOD.

  METHOD interface_read_unknown.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( `TEST_DB_UNKNOWN` ) ).
  ENDMETHOD.

  METHOD interface_read_all.
    DATA temp13 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp13.
    temp13-name = c_interface.
    z2ui5_cl_ifm_db=>interface_save( temp13 ).

    DATA lt_interface TYPE z2ui5_cl_ifm_db=>ty_t_interface.
    lt_interface = z2ui5_cl_ifm_db=>interface_read_all( ).

    DATA temp1 TYPE xsdboolean.
    DATA temp2 LIKE sy-subrc.
    READ TABLE lt_interface WITH KEY name = c_interface TRANSPORTING NO FIELDS.
    temp2 = sy-subrc.
    temp1 = boolc( temp2 = 0 ).
    cl_abap_unit_assert=>assert_true( temp1 ).
  ENDMETHOD.

  METHOD interface_delete.
    DATA temp14 TYPE z2ui5_cl_ifm_db=>ty_s_interface.
    CLEAR temp14.
    temp14-name = c_interface.
    z2ui5_cl_ifm_db=>interface_save( temp14 ).

    z2ui5_cl_ifm_db=>interface_delete( c_interface ).

    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( c_interface ) ).
  ENDMETHOD.

  METHOD message_read.
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = z2ui5_cl_ifm_db=>message_read( c_id_2 )-status ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>message_read( `0000000000000000000000000000DB99` ) ).
  ENDMETHOD.

  METHOD message_insert_twice.
    TRY.
        DATA temp15 TYPE z2ui5_cl_ifm_db=>ty_s_message.
        CLEAR temp15.
        temp15-id = c_id_1.
        z2ui5_cl_ifm_db=>message_insert( temp15 ).
        cl_abap_unit_assert=>fail( `a message is inserted once` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD message_update.
    DATA ls_message TYPE z2ui5_cl_ifm_db=>ty_s_message.
    ls_message = z2ui5_cl_ifm_db=>message_read( c_id_2 ).
    ls_message-status = `PROCESSED`.

    z2ui5_cl_ifm_db=>message_update( ls_message ).

    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = z2ui5_cl_ifm_db=>message_read( c_id_2 )-status ).
  ENDMETHOD.

  METHOD message_update_unknown.
    TRY.
        DATA temp16 TYPE z2ui5_cl_ifm_db=>ty_s_message.
        CLEAR temp16.
        temp16-id = `0000000000000000000000000000DB99`.
        z2ui5_cl_ifm_db=>message_update( temp16 ).
        cl_abap_unit_assert=>fail( `an unknown message is not changed` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD message_search.
    DATA ls_where TYPE z2ui5_cl_ifm_db=>ty_s_where.
    ls_where = where_interface( ).
    DATA temp17 TYPE z2ui5_cl_ifm_db=>ty_r_status.
    CLEAR temp17.
    DATA temp18 LIKE LINE OF temp17.
    temp18-sign = `I`.
    temp18-option = `EQ`.
    temp18-low = `FAILED`.
    INSERT temp18 INTO TABLE temp17.
    ls_where-t_status = temp17.

    DATA lt_message TYPE z2ui5_cl_ifm_db=>ty_t_message.
    lt_message = z2ui5_cl_ifm_db=>message_search( ls_where ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).
    FIELD-SYMBOLS <temp19> LIKE LINE OF lt_message.
    DATA temp20 LIKE sy-tabix.
    temp20 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp19>.
    sy-tabix = temp20.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = c_id_3
                                        act = <temp19>-id ).
    FIELD-SYMBOLS <temp21> LIKE LINE OF lt_message.
    DATA temp22 LIKE sy-tabix.
    temp22 = sy-tabix.
    READ TABLE lt_message INDEX 2 ASSIGNING <temp21>.
    sy-tabix = temp22.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = c_id_2
                                        act = <temp21>-id ).
  ENDMETHOD.

  METHOD message_search_max_rows.
    DATA ls_where TYPE z2ui5_cl_ifm_db=>ty_s_where.
    ls_where = where_interface( ).
    DATA temp23 TYPE z2ui5_cl_ifm_db=>ty_r_timestamp.
    CLEAR temp23.
    DATA temp24 LIKE LINE OF temp23.
    temp24-sign = `I`.
    temp24-option = `LE`.
    temp24-low = '20261202235959'.
    INSERT temp24 INTO TABLE temp23.
    ls_where-t_timestamp = temp23.

    DATA lt_message TYPE z2ui5_cl_ifm_db=>ty_t_message.
    lt_message = z2ui5_cl_ifm_db=>message_search( where    = ls_where
                                                        max_rows = 1 ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    FIELD-SYMBOLS <temp25> LIKE LINE OF lt_message.
    DATA temp26 LIKE sy-tabix.
    temp26 = sy-tabix.
    READ TABLE lt_message INDEX 1 ASSIGNING <temp25>.
    sy-tabix = temp26.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = c_id_2
                                        act = <temp25>-id ).
  ENDMETHOD.

  METHOD message_count.
    DATA lt_count TYPE z2ui5_cl_ifm_db=>ty_t_count.
    lt_count = z2ui5_cl_ifm_db=>message_count( where_interface( ) ).

    DATA temp27 TYPE z2ui5_cl_ifm_db=>ty_t_count.
    CLEAR temp27.
    DATA temp28 LIKE LINE OF temp27.
    temp28-status = `FAILED`.
    temp28-number = 2.
    INSERT temp28 INTO TABLE temp27.
    temp28-status = `PROCESSED`.
    temp28-number = 1.
    INSERT temp28 INTO TABLE temp27.
    cl_abap_unit_assert=>assert_equals( exp = temp27
                                        act = lt_count ).
  ENDMETHOD.

  METHOD message_ids_before.
    DATA lt_id TYPE z2ui5_cl_ifm_db=>ty_t_id.
    lt_id = z2ui5_cl_ifm_db=>message_ids_before( interface = c_interface
                                                       timestamp = '20261203000000' ).

    DATA temp29 TYPE z2ui5_cl_ifm_db=>ty_t_id.
    CLEAR temp29.
    INSERT c_id_1 INTO TABLE temp29.
    INSERT c_id_2 INTO TABLE temp29.
    cl_abap_unit_assert=>assert_equals( exp = temp29
                                        act = lt_id ).

    lt_id = z2ui5_cl_ifm_db=>message_ids_before( interface = c_interface
                                                 timestamp = '20261203000000'
                                                 max_rows  = 1 ).
    DATA temp31 TYPE z2ui5_cl_ifm_db=>ty_t_id.
    CLEAR temp31.
    INSERT c_id_1 INTO TABLE temp31.
    cl_abap_unit_assert=>assert_equals( exp = temp31
                                        act = lt_id ).
  ENDMETHOD.

  METHOD message_delete.
    DATA temp33 TYPE z2ui5_cl_ifm_db=>ty_t_key.
    CLEAR temp33.
    DATA temp34 LIKE LINE OF temp33.
    temp34-name = `ORDER`.
    temp34-value = `1`.
    INSERT temp34 INTO TABLE temp33.
    z2ui5_cl_ifm_db=>key_save( id    = c_id_1
                               t_key = temp33 ).
    DATA temp35 TYPE z2ui5_cl_ifm_db=>ty_s_content.
    CLEAR temp35.
    temp35-id = c_id_1.
    temp35-version = 1.
    z2ui5_cl_ifm_db=>content_insert( temp35 ).
    DATA temp36 TYPE z2ui5_cl_ifm_db=>ty_s_history.
    CLEAR temp36.
    temp36-id = c_id_1.
    temp36-counter = 1.
    z2ui5_cl_ifm_db=>history_insert( temp36 ).

    DATA temp37 TYPE z2ui5_cl_ifm_db=>ty_r_id.
    CLEAR temp37.
    DATA temp38 LIKE LINE OF temp37.
    temp38-sign = `I`.
    temp38-option = `EQ`.
    temp38-low = c_id_1.
    INSERT temp38 INTO TABLE temp37.
    z2ui5_cl_ifm_db=>message_delete( temp37 ).
    DATA temp39 TYPE z2ui5_cl_ifm_db=>ty_r_id.
    CLEAR temp39.
    z2ui5_cl_ifm_db=>message_delete( temp39 ).

    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>message_read( c_id_1 ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>key_read( c_id_1 ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>content_read_all( c_id_1 ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>history_read( c_id_1 ) ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>message_read( c_id_2 ) ).
  ENDMETHOD.

  METHOD key_save_and_read.
    DATA temp40 TYPE z2ui5_cl_ifm_db=>ty_t_key.
    CLEAR temp40.
    DATA temp41 LIKE LINE OF temp40.
    temp41-name = `ORDER`.
    temp41-value = `1`.
    INSERT temp41 INTO TABLE temp40.
    z2ui5_cl_ifm_db=>key_save( id    = c_id_1
                               t_key = temp40 ).
    DATA temp42 TYPE z2ui5_cl_ifm_db=>ty_t_key.
    CLEAR temp42.
    DATA temp43 LIKE LINE OF temp42.
    temp43-name = `SUPPLIER`.
    temp43-value = `ACME GmbH`.
    INSERT temp43 INTO TABLE temp42.
    temp43-name = `ORDER`.
    temp43-value = `2`.
    INSERT temp43 INTO TABLE temp42.
    z2ui5_cl_ifm_db=>key_save( id    = c_id_1
                               t_key = temp42 ).

    DATA lt_key TYPE z2ui5_cl_ifm_db=>ty_t_key.
    lt_key = z2ui5_cl_ifm_db=>key_read( c_id_1 ).

    DATA temp44 TYPE z2ui5_cl_ifm_db=>ty_t_key.
    CLEAR temp44.
    DATA temp45 LIKE LINE OF temp44.
    temp45-id = c_id_1.
    temp45-name = `ORDER`.
    temp45-value = `2`.
    INSERT temp45 INTO TABLE temp44.
    temp45-id = c_id_1.
    temp45-name = `SUPPLIER`.
    temp45-value = `ACME GmbH`.
    INSERT temp45 INTO TABLE temp44.
    cl_abap_unit_assert=>assert_equals( exp = temp44
                                        act = lt_key ).
  ENDMETHOD.

  METHOD key_ids.
    DATA temp46 TYPE z2ui5_cl_ifm_db=>ty_t_key.
    CLEAR temp46.
    DATA temp47 LIKE LINE OF temp46.
    temp47-name = `ORDER`.
    temp47-value = `4711`.
    INSERT temp47 INTO TABLE temp46.
    z2ui5_cl_ifm_db=>key_save( id    = c_id_1
                               t_key = temp46 ).
    DATA temp48 TYPE z2ui5_cl_ifm_db=>ty_t_key.
    CLEAR temp48.
    DATA temp49 LIKE LINE OF temp48.
    temp49-name = `ORDER`.
    temp49-value = `4712`.
    INSERT temp49 INTO TABLE temp48.
    temp49-name = `SUPPLIER`.
    temp49-value = `4711`.
    INSERT temp49 INTO TABLE temp48.
    z2ui5_cl_ifm_db=>key_save( id    = c_id_2
                               t_key = temp48 ).

    DATA temp50 TYPE z2ui5_cl_ifm_db=>ty_r_key_name.
    CLEAR temp50.
    DATA temp51 LIKE LINE OF temp50.
    temp51-sign = `I`.
    temp51-option = `EQ`.
    temp51-low = `ORDER`.
    INSERT temp51 INTO TABLE temp50.
    DATA temp1 TYPE z2ui5_cl_ifm_db=>ty_r_key_value.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-sign = `I`.
    temp2-option = `CP`.
    temp2-low = `471*`.
    INSERT temp2 INTO TABLE temp1.
    DATA lt_id TYPE z2ui5_cl_ifm_db=>ty_t_id.
    lt_id = z2ui5_cl_ifm_db=>key_ids( t_name  = temp50
                                            t_value = temp1 ).

    DATA temp52 TYPE z2ui5_cl_ifm_db=>ty_t_id.
    CLEAR temp52.
    INSERT c_id_1 INTO TABLE temp52.
    INSERT c_id_2 INTO TABLE temp52.
    cl_abap_unit_assert=>assert_equals( exp = temp52
                                        act = lt_id ).

    DATA temp54 TYPE z2ui5_cl_ifm_db=>ty_r_key_name.
    CLEAR temp54.
    DATA temp3 TYPE z2ui5_cl_ifm_db=>ty_r_key_value.
    CLEAR temp3.
    DATA temp4 LIKE LINE OF temp3.
    temp4-sign = `I`.
    temp4-option = `EQ`.
    temp4-low = `4711`.
    INSERT temp4 INTO TABLE temp3.
    lt_id = z2ui5_cl_ifm_db=>key_ids( t_name  = temp54
                                      t_value = temp3 ).
    DATA temp55 TYPE z2ui5_cl_ifm_db=>ty_t_id.
    CLEAR temp55.
    INSERT c_id_1 INTO TABLE temp55.
    INSERT c_id_2 INTO TABLE temp55.
    cl_abap_unit_assert=>assert_equals( exp = temp55
                                        act = lt_id ).
  ENDMETHOD.

  METHOD content.
    DATA temp57 TYPE z2ui5_cl_ifm_db=>ty_s_content.
    CLEAR temp57.
    temp57-id = c_id_1.
    temp57-version = 2.
    temp57-payload = `second`.
    z2ui5_cl_ifm_db=>content_insert( temp57 ).
    DATA temp58 TYPE z2ui5_cl_ifm_db=>ty_s_content.
    CLEAR temp58.
    temp58-id = c_id_1.
    temp58-version = 1.
    temp58-payload = `first`.
    z2ui5_cl_ifm_db=>content_insert( temp58 ).

    cl_abap_unit_assert=>assert_equals( exp = `second`
                                        act = z2ui5_cl_ifm_db=>content_read( id      = c_id_1
                                                                             version = 2 )-payload ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>content_read( id      = c_id_1
                                                                        version = 3 ) ).
    DATA lt_content TYPE z2ui5_cl_ifm_db=>ty_t_content.
    lt_content = z2ui5_cl_ifm_db=>content_read_all( c_id_1 ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_content ) ).
    FIELD-SYMBOLS <temp59> LIKE LINE OF lt_content.
    DATA temp60 LIKE sy-tabix.
    temp60 = sy-tabix.
    READ TABLE lt_content INDEX 1 ASSIGNING <temp59>.
    sy-tabix = temp60.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `first`
                                        act = <temp59>-payload ).
  ENDMETHOD.

  METHOD content_insert_twice.
    DATA temp61 TYPE z2ui5_cl_ifm_db=>ty_s_content.
    CLEAR temp61.
    temp61-id = c_id_1.
    temp61-version = 1.
    z2ui5_cl_ifm_db=>content_insert( temp61 ).
    TRY.
        DATA temp62 TYPE z2ui5_cl_ifm_db=>ty_s_content.
        CLEAR temp62.
        temp62-id = c_id_1.
        temp62-version = 1.
        z2ui5_cl_ifm_db=>content_insert( temp62 ).
        cl_abap_unit_assert=>fail( `a version is inserted once` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD history.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = z2ui5_cl_ifm_db=>history_max_counter( c_id_1 ) ).

    DATA temp63 TYPE z2ui5_cl_ifm_db=>ty_s_history.
    CLEAR temp63.
    temp63-id = c_id_1.
    temp63-counter = 2.
    temp63-action = `FAILED`.
    z2ui5_cl_ifm_db=>history_insert( temp63 ).
    DATA temp64 TYPE z2ui5_cl_ifm_db=>ty_s_history.
    CLEAR temp64.
    temp64-id = c_id_1.
    temp64-counter = 1.
    temp64-action = `RECEIVED`.
    z2ui5_cl_ifm_db=>history_insert( temp64 ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = z2ui5_cl_ifm_db=>history_max_counter( c_id_1 ) ).
    DATA lt_history TYPE z2ui5_cl_ifm_db=>ty_t_history.
    lt_history = z2ui5_cl_ifm_db=>history_read( c_id_1 ).
    FIELD-SYMBOLS <temp65> LIKE LINE OF lt_history.
    DATA temp66 LIKE sy-tabix.
    temp66 = sy-tabix.
    READ TABLE lt_history INDEX 1 ASSIGNING <temp65>.
    sy-tabix = temp66.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `RECEIVED`
                                        act = <temp65>-action ).
    FIELD-SYMBOLS <temp67> LIKE LINE OF lt_history.
    DATA temp68 LIKE sy-tabix.
    temp68 = sy-tabix.
    READ TABLE lt_history INDEX 2 ASSIGNING <temp67>.
    sy-tabix = temp68.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = <temp67>-action ).
  ENDMETHOD.

  METHOD history_insert_twice.
    DATA temp69 TYPE z2ui5_cl_ifm_db=>ty_s_history.
    CLEAR temp69.
    temp69-id = c_id_1.
    temp69-counter = 1.
    z2ui5_cl_ifm_db=>history_insert( temp69 ).
    TRY.
        DATA temp70 TYPE z2ui5_cl_ifm_db=>ty_s_history.
        CLEAR temp70.
        temp70-id = c_id_1.
        temp70-counter = 1.
        z2ui5_cl_ifm_db=>history_insert( temp70 ).
        cl_abap_unit_assert=>fail( `a counter is inserted once` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
