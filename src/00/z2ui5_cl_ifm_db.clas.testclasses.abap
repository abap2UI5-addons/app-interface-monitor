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
    z2ui5_cl_ifm_db=>message_insert( VALUE #( id        = c_id_1
                                              interface = c_interface
                                              status    = `PROCESSED`
                                              timestamp = '20261201100000' ) ).
    z2ui5_cl_ifm_db=>message_insert( VALUE #( id        = c_id_2
                                              interface = c_interface
                                              status    = `FAILED`
                                              timestamp = '20261202100000' ) ).
    z2ui5_cl_ifm_db=>message_insert( VALUE #( id        = c_id_3
                                              interface = c_interface
                                              status    = `FAILED`
                                              timestamp = '20261203100000' ) ).
  ENDMETHOD.

  METHOD teardown.
    clear( ).
  ENDMETHOD.

  METHOD clear.
    DELETE FROM z2ui5_t_ifm_01 WHERE name = @c_interface.
    DELETE FROM z2ui5_t_ifm_02 WHERE interface = @c_interface.
    DELETE FROM z2ui5_t_ifm_03 WHERE id LIKE '0000000000000000000000000000DB%'.
    DELETE FROM z2ui5_t_ifm_04 WHERE id LIKE '0000000000000000000000000000DB%'.
    DELETE FROM z2ui5_t_ifm_05 WHERE id LIKE '0000000000000000000000000000DB%'.
  ENDMETHOD.

  METHOD where_interface.
    result-t_interface = VALUE #( ( sign = `I` option = `EQ` low = c_interface ) ).
  ENDMETHOD.

  METHOD interface_save_and_read.
    z2ui5_cl_ifm_db=>interface_save( VALUE #( name        = c_interface
                                              description = `First` ) ).
    z2ui5_cl_ifm_db=>interface_save( VALUE #( name        = c_interface
                                              description = `Second` ) ).

    cl_abap_unit_assert=>assert_equals( exp = `Second`
                                        act = z2ui5_cl_ifm_db=>interface_read( c_interface )-description ).
  ENDMETHOD.

  METHOD interface_read_unknown.
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>interface_read( `TEST_DB_UNKNOWN` ) ).
  ENDMETHOD.

  METHOD interface_read_all.
    z2ui5_cl_ifm_db=>interface_save( VALUE #( name = c_interface ) ).

    DATA(lt_interface) = z2ui5_cl_ifm_db=>interface_read_all( ).

    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_interface[ name = c_interface ] ) ) ).
  ENDMETHOD.

  METHOD interface_delete.
    z2ui5_cl_ifm_db=>interface_save( VALUE #( name = c_interface ) ).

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
        z2ui5_cl_ifm_db=>message_insert( VALUE #( id = c_id_1 ) ).
        cl_abap_unit_assert=>fail( `a message is inserted once` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD message_update.
    DATA(ls_message) = z2ui5_cl_ifm_db=>message_read( c_id_2 ).
    ls_message-status = `PROCESSED`.

    z2ui5_cl_ifm_db=>message_update( ls_message ).

    cl_abap_unit_assert=>assert_equals( exp = `PROCESSED`
                                        act = z2ui5_cl_ifm_db=>message_read( c_id_2 )-status ).
  ENDMETHOD.

  METHOD message_update_unknown.
    TRY.
        z2ui5_cl_ifm_db=>message_update( VALUE #( id = `0000000000000000000000000000DB99` ) ).
        cl_abap_unit_assert=>fail( `an unknown message is not changed` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD message_search.
    DATA(ls_where) = where_interface( ).
    ls_where-t_status = VALUE #( ( sign = `I` option = `EQ` low = `FAILED` ) ).

    DATA(lt_message) = z2ui5_cl_ifm_db=>message_search( ls_where ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_equals( exp = c_id_3
                                        act = lt_message[ 1 ]-id ).
    cl_abap_unit_assert=>assert_equals( exp = c_id_2
                                        act = lt_message[ 2 ]-id ).
  ENDMETHOD.

  METHOD message_search_max_rows.
    DATA(ls_where) = where_interface( ).
    ls_where-t_timestamp = VALUE #( ( sign = `I` option = `LE` low = '20261202235959' ) ).

    DATA(lt_message) = z2ui5_cl_ifm_db=>message_search( where    = ls_where
                                                        max_rows = 1 ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_message ) ).
    cl_abap_unit_assert=>assert_equals( exp = c_id_2
                                        act = lt_message[ 1 ]-id ).
  ENDMETHOD.

  METHOD message_count.
    DATA(lt_count) = z2ui5_cl_ifm_db=>message_count( where_interface( ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_db=>ty_t_count( ( status = `FAILED`    number = 2 )
                                                                                 ( status = `PROCESSED` number = 1 ) )
                                        act = lt_count ).
  ENDMETHOD.

  METHOD message_ids_before.
    DATA(lt_id) = z2ui5_cl_ifm_db=>message_ids_before( interface = c_interface
                                                       timestamp = '20261203000000' ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_db=>ty_t_id( ( c_id_1 ) ( c_id_2 ) )
                                        act = lt_id ).

    lt_id = z2ui5_cl_ifm_db=>message_ids_before( interface = c_interface
                                                 timestamp = '20261203000000'
                                                 max_rows  = 1 ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_db=>ty_t_id( ( c_id_1 ) )
                                        act = lt_id ).
  ENDMETHOD.

  METHOD message_delete.
    z2ui5_cl_ifm_db=>key_save( id    = c_id_1
                               t_key = VALUE #( ( name = `ORDER` value = `1` ) ) ).
    z2ui5_cl_ifm_db=>content_insert( VALUE #( id = c_id_1 version = 1 ) ).
    z2ui5_cl_ifm_db=>history_insert( VALUE #( id = c_id_1 counter = 1 ) ).

    z2ui5_cl_ifm_db=>message_delete( VALUE #( ( sign = `I` option = `EQ` low = c_id_1 ) ) ).
    z2ui5_cl_ifm_db=>message_delete( VALUE #( ) ).

    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>message_read( c_id_1 ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>key_read( c_id_1 ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>content_read_all( c_id_1 ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>history_read( c_id_1 ) ).
    cl_abap_unit_assert=>assert_not_initial( z2ui5_cl_ifm_db=>message_read( c_id_2 ) ).
  ENDMETHOD.

  METHOD key_save_and_read.
    z2ui5_cl_ifm_db=>key_save( id    = c_id_1
                               t_key = VALUE #( ( name = `ORDER` value = `1` ) ) ).
    z2ui5_cl_ifm_db=>key_save( id    = c_id_1
                               t_key = VALUE #( ( name = `SUPPLIER` value = `ACME GmbH` )
                                                ( name = `ORDER`    value = `2` ) ) ).

    DATA(lt_key) = z2ui5_cl_ifm_db=>key_read( c_id_1 ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_db=>ty_t_key( ( id = c_id_1 name = `ORDER`    value = `2` )
                                                                               ( id = c_id_1 name = `SUPPLIER` value = `ACME GmbH` ) )
                                        act = lt_key ).
  ENDMETHOD.

  METHOD key_ids.
    z2ui5_cl_ifm_db=>key_save( id    = c_id_1
                               t_key = VALUE #( ( name = `ORDER` value = `4711` ) ) ).
    z2ui5_cl_ifm_db=>key_save( id    = c_id_2
                               t_key = VALUE #( ( name = `ORDER` value = `4712` ) ( name = `SUPPLIER` value = `4711` ) ) ).

    DATA(lt_id) = z2ui5_cl_ifm_db=>key_ids( t_name  = VALUE #( ( sign = `I` option = `EQ` low = `ORDER` ) )
                                            t_value = VALUE #( ( sign = `I` option = `CP` low = `471*` ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_db=>ty_t_id( ( c_id_1 ) ( c_id_2 ) )
                                        act = lt_id ).

    lt_id = z2ui5_cl_ifm_db=>key_ids( t_name  = VALUE #( )
                                      t_value = VALUE #( ( sign = `I` option = `EQ` low = `4711` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_cl_ifm_db=>ty_t_id( ( c_id_1 ) ( c_id_2 ) )
                                        act = lt_id ).
  ENDMETHOD.

  METHOD content.
    z2ui5_cl_ifm_db=>content_insert( VALUE #( id = c_id_1 version = 2 payload = `second` ) ).
    z2ui5_cl_ifm_db=>content_insert( VALUE #( id = c_id_1 version = 1 payload = `first` ) ).

    cl_abap_unit_assert=>assert_equals( exp = `second`
                                        act = z2ui5_cl_ifm_db=>content_read( id      = c_id_1
                                                                             version = 2 )-payload ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_db=>content_read( id      = c_id_1
                                                                        version = 3 ) ).
    DATA(lt_content) = z2ui5_cl_ifm_db=>content_read_all( c_id_1 ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_content ) ).
    cl_abap_unit_assert=>assert_equals( exp = `first`
                                        act = lt_content[ 1 ]-payload ).
  ENDMETHOD.

  METHOD content_insert_twice.
    z2ui5_cl_ifm_db=>content_insert( VALUE #( id = c_id_1 version = 1 ) ).
    TRY.
        z2ui5_cl_ifm_db=>content_insert( VALUE #( id = c_id_1 version = 1 ) ).
        cl_abap_unit_assert=>fail( `a version is inserted once` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD history.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = z2ui5_cl_ifm_db=>history_max_counter( c_id_1 ) ).

    z2ui5_cl_ifm_db=>history_insert( VALUE #( id = c_id_1 counter = 2 action = `FAILED` ) ).
    z2ui5_cl_ifm_db=>history_insert( VALUE #( id = c_id_1 counter = 1 action = `RECEIVED` ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = z2ui5_cl_ifm_db=>history_max_counter( c_id_1 ) ).
    DATA(lt_history) = z2ui5_cl_ifm_db=>history_read( c_id_1 ).
    cl_abap_unit_assert=>assert_equals( exp = `RECEIVED`
                                        act = lt_history[ 1 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `FAILED`
                                        act = lt_history[ 2 ]-action ).
  ENDMETHOD.

  METHOD history_insert_twice.
    z2ui5_cl_ifm_db=>history_insert( VALUE #( id = c_id_1 counter = 1 ) ).
    TRY.
        z2ui5_cl_ifm_db=>history_insert( VALUE #( id = c_id_1 counter = 1 ) ).
        cl_abap_unit_assert=>fail( `a counter is inserted once` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
