"! The message as its handler sees it.
CLASS ltcl_message DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS message
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_if_ifm_message.

    METHODS id_interface_payload  FOR TESTING.
    METHODS keys_of_constructor   FOR TESTING.
    METHODS add_key               FOR TESTING.
    METHODS add_key_changes_value FOR TESTING.
    METHODS add_key_without_name  FOR TESTING.
    METHODS add_key_long_name     FOR TESTING.
    METHODS add_key_long_value    FOR TESTING.
    METHODS set_partner           FOR TESTING.
    METHODS history               FOR TESTING.

ENDCLASS.


CLASS ltcl_message IMPLEMENTATION.

  METHOD message.
    DATA temp1 TYPE z2ui5_if_ifm_types=>ty_t_key.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-name = `order`.
    temp2-value = `4500000001`.
    INSERT temp2 INTO TABLE temp1.
    CREATE OBJECT result TYPE z2ui5_cl_ifm_message EXPORTING id = `ID1` interface = `WEBSHOP_ORDER` payload = `{"customer":"4711"}` partner = `ACME GmbH` t_key = temp1.
  ENDMETHOD.

  METHOD id_interface_payload.
    DATA lo_message TYPE REF TO z2ui5_if_ifm_message.
    lo_message = message( ).

    cl_abap_unit_assert=>assert_equals( exp = `ID1`
                                        act = lo_message->id( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `WEBSHOP_ORDER`
                                        act = lo_message->interface( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"customer":"4711"}`
                                        act = lo_message->payload( ) ).
  ENDMETHOD.

  METHOD keys_of_constructor.
    DATA temp3 TYPE z2ui5_if_ifm_types=>ty_t_key.
    CLEAR temp3.
    DATA temp4 LIKE LINE OF temp3.
    temp4-name = `ORDER`.
    temp4-value = `4500000001`.
    INSERT temp4 INTO TABLE temp3.
    cl_abap_unit_assert=>assert_equals( exp = temp3
                                        act = message( )->keys( ) ).
  ENDMETHOD.

  METHOD add_key.
    DATA lo_message TYPE REF TO z2ui5_if_ifm_message.
    lo_message = message( ).

    lo_message->add_key( name  = `Supplier`
                         value = `Example AG` ).

    DATA temp5 TYPE z2ui5_if_ifm_types=>ty_t_key.
    CLEAR temp5.
    DATA temp6 LIKE LINE OF temp5.
    temp6-name = `ORDER`.
    temp6-value = `4500000001`.
    INSERT temp6 INTO TABLE temp5.
    temp6-name = `SUPPLIER`.
    temp6-value = `Example AG`.
    INSERT temp6 INTO TABLE temp5.
    cl_abap_unit_assert=>assert_equals( exp = temp5
                                        act = lo_message->keys( ) ).
  ENDMETHOD.

  METHOD add_key_changes_value.
    DATA lo_message TYPE REF TO z2ui5_if_ifm_message.
    lo_message = message( ).

    lo_message->add_key( name  = `ORDER`
                         value = `4500000002` ).

    DATA temp7 TYPE z2ui5_if_ifm_types=>ty_t_key.
    CLEAR temp7.
    DATA temp8 LIKE LINE OF temp7.
    temp8-name = `ORDER`.
    temp8-value = `4500000002`.
    INSERT temp8 INTO TABLE temp7.
    cl_abap_unit_assert=>assert_equals( exp = temp7
                                        act = lo_message->keys( ) ).
  ENDMETHOD.

  METHOD add_key_without_name.
    TRY.
        message( )->add_key( name  = ``
                             value = `1` ).
        cl_abap_unit_assert=>fail( `a key needs a name` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD add_key_long_name.
    TRY.
        message( )->add_key( name  = `A_NAME_LONGER_THAN_THIRTY_CHARS`
                             value = `1` ).
        cl_abap_unit_assert=>fail( `a name has at most 30 characters` ).
      CATCH z2ui5_cx_ifm_error ##NO_HANDLER.
    ENDTRY.
  ENDMETHOD.

  METHOD add_key_long_value.
    DATA lo_message TYPE REF TO z2ui5_if_ifm_message.
    lo_message = message( ).

    lo_message->add_key( name  = `TEXT`
                         value = repeat( val = `x`
                                         occ = 200 ) ).

    DATA lt_key TYPE z2ui5_if_ifm_types=>ty_t_key.
    lt_key = lo_message->keys( ).
    FIELD-SYMBOLS <temp9> LIKE LINE OF lt_key.
    DATA temp10 LIKE sy-tabix.
    temp10 = sy-tabix.
    READ TABLE lt_key WITH KEY name = `TEXT` ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = strlen( <temp9>-value ) ).
  ENDMETHOD.

  METHOD set_partner.
    DATA lo_message TYPE REF TO z2ui5_if_ifm_message.
    lo_message = message( ).
    cl_abap_unit_assert=>assert_equals( exp = `ACME GmbH`
                                        act = lo_message->partner( ) ).

    lo_message->set_partner( `Example AG` ).

    cl_abap_unit_assert=>assert_equals( exp = `Example AG`
                                        act = lo_message->partner( ) ).
  ENDMETHOD.

  METHOD history.
    DATA temp11 TYPE z2ui5_if_ifm_types=>ty_t_history.
    CLEAR temp11.
    DATA temp12 LIKE LINE OF temp11.
    temp12-timestamp = '20261216120000'.
    temp12-user = `CLERK`.
    temp12-action = z2ui5_if_ifm_types=>cs_action-received.
    INSERT temp12 INTO TABLE temp11.
    DATA lt_history LIKE temp11.
    lt_history = temp11.

    DATA lo_message TYPE REF TO z2ui5_cl_ifm_message.
    CREATE OBJECT lo_message TYPE z2ui5_cl_ifm_message EXPORTING id = `ID1` interface = `WEBSHOP_ORDER` payload = `` t_history = lt_history.

    cl_abap_unit_assert=>assert_equals( exp = lt_history
                                        act = lo_message->z2ui5_if_ifm_message~history( ) ).
    cl_abap_unit_assert=>assert_initial( message( )->history( ) ).
  ENDMETHOD.

ENDCLASS.
