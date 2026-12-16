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
    result = NEW z2ui5_cl_ifm_message( id        = `ID1`
                                       interface = `WEBSHOP_ORDER`
                                       payload   = `{"customer":"4711"}`
                                       partner   = `ACME GmbH`
                                       t_key     = VALUE #( ( name = `order` value = `4500000001` ) ) ).
  ENDMETHOD.

  METHOD id_interface_payload.
    DATA(lo_message) = message( ).

    cl_abap_unit_assert=>assert_equals( exp = `ID1`
                                        act = lo_message->id( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `WEBSHOP_ORDER`
                                        act = lo_message->interface( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"customer":"4711"}`
                                        act = lo_message->payload( ) ).
  ENDMETHOD.

  METHOD keys_of_constructor.
    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_t_key( ( name = `ORDER` value = `4500000001` ) )
                                        act = message( )->keys( ) ).
  ENDMETHOD.

  METHOD add_key.
    DATA(lo_message) = message( ).

    lo_message->add_key( name  = `Supplier`
                         value = `Example AG` ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_t_key( ( name = `ORDER`    value = `4500000001` )
                                                                                  ( name = `SUPPLIER` value = `Example AG` ) )
                                        act = lo_message->keys( ) ).
  ENDMETHOD.

  METHOD add_key_changes_value.
    DATA(lo_message) = message( ).

    lo_message->add_key( name  = `ORDER`
                         value = `4500000002` ).

    cl_abap_unit_assert=>assert_equals( exp = VALUE z2ui5_if_ifm_types=>ty_t_key( ( name = `ORDER` value = `4500000002` ) )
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
    DATA(lo_message) = message( ).

    lo_message->add_key( name  = `TEXT`
                         value = repeat( val = `x`
                                         occ = 200 ) ).

    DATA(lt_key) = lo_message->keys( ).
    cl_abap_unit_assert=>assert_equals( exp = 120
                                        act = strlen( lt_key[ name = `TEXT` ]-value ) ).
  ENDMETHOD.

  METHOD set_partner.
    DATA(lo_message) = message( ).
    cl_abap_unit_assert=>assert_equals( exp = `ACME GmbH`
                                        act = lo_message->partner( ) ).

    lo_message->set_partner( `Example AG` ).

    cl_abap_unit_assert=>assert_equals( exp = `Example AG`
                                        act = lo_message->partner( ) ).
  ENDMETHOD.

  METHOD history.
    DATA(lt_history) = VALUE z2ui5_if_ifm_types=>ty_t_history( ( timestamp = '20261216120000'
                                                                 user      = `CLERK`
                                                                 action    = z2ui5_if_ifm_types=>cs_action-received ) ).

    DATA(lo_message) = NEW z2ui5_cl_ifm_message( id        = `ID1`
                                                 interface = `WEBSHOP_ORDER`
                                                 payload   = ``
                                                 t_history = lt_history ).

    cl_abap_unit_assert=>assert_equals( exp = lt_history
                                        act = lo_message->z2ui5_if_ifm_message~history( ) ).
    cl_abap_unit_assert=>assert_initial( message( )->history( ) ).
  ENDMETHOD.

ENDCLASS.
