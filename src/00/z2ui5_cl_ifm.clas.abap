"! The interface monitor - what an interface, the app and the adapters call:
"! the registry of interfaces, the processing and logging of messages, their
"! restart, correction, search and clean-up. Names no SAP API (everything
"! system-specific goes through z2ui5_cl_ifm_context) and no SQL (that is
"! z2ui5_cl_ifm_db).
CLASS z2ui5_cl_ifm DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! The interface a handler class implements.
    CONSTANTS c_handler_interface TYPE string VALUE `Z2UI5_IF_IFM_HANDLER`.

    "! Registers an interface, or changes it when it is registered already.
    "! The name and the handler class are kept in upper case.
    "! Raises z2ui5_cx_ifm_error for no name, another direction, or a
    "! handler class that does not exist or does not implement
    "! z2ui5_if_ifm_handler.
    "! @parameter interface | the interface: a name, the direction IN or OUT, and - if its
    "!                        messages are processed here - a class implementing
    "!                        z2ui5_if_ifm_handler
    CLASS-METHODS register
      IMPORTING
        !interface TYPE z2ui5_if_ifm_types=>ty_s_interface.

    "! Reads a registered interface. Raises z2ui5_cx_ifm_error when it is not
    "! registered.
    "! @parameter name   | the name of the interface, in any case
    "! @parameter result | the interface
    CLASS-METHODS get_interface
      IMPORTING
        !name         TYPE clike
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_interface.

    "! Lists the registered interfaces.
    "! @parameter result | the interfaces, by name
    CLASS-METHODS get_interfaces
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_interface.

  PROTECTED SECTION.

  PRIVATE SECTION.
    CLASS-METHODS interface_of_row
      IMPORTING
        !row          TYPE z2ui5_cl_ifm_db=>ty_s_interface
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_interface.

ENDCLASS.


CLASS z2ui5_cl_ifm IMPLEMENTATION.

  METHOD register.
    DATA(ls_interface) = interface.
    ls_interface-name    = to_upper( condense( ls_interface-name ) ).
    ls_interface-handler = to_upper( condense( ls_interface-handler ) ).

    IF ls_interface-name IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = `An interface needs a name`.
    ENDIF.
    IF strlen( ls_interface-name ) > 30.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |The name { ls_interface-name } is longer than 30 characters|.
    ENDIF.
    IF ls_interface-direction <> z2ui5_if_ifm_types=>cs_direction-in
       AND ls_interface-direction <> z2ui5_if_ifm_types=>cs_direction-out.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { ls_interface-name }: the direction is IN or OUT, not { ls_interface-direction }|.
    ENDIF.
    IF ls_interface-handler IS NOT INITIAL
       AND z2ui5_cl_ifm_context=>rtti_check_class_impl_intf( class = ls_interface-handler
                                                             intf  = c_handler_interface ) = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { ls_interface-name }: class { ls_interface-handler } does not implement { c_handler_interface }|.
    ENDIF.

    z2ui5_cl_ifm_db=>interface_save( VALUE #( name           = ls_interface-name
                                              direction      = ls_interface-direction
                                              handler_class  = ls_interface-handler
                                              responsible    = ls_interface-responsible
                                              retention_days = ls_interface-retention_days
                                              auth_group     = ls_interface-auth_group
                                              description    = ls_interface-description ) ).
  ENDMETHOD.

  METHOD get_interface.
    DATA(ls_row) = z2ui5_cl_ifm_db=>interface_read( to_upper( condense( name ) ) ).
    IF ls_row IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Interface { name } is not registered|.
    ENDIF.
    result = interface_of_row( ls_row ).
  ENDMETHOD.

  METHOD get_interfaces.
    LOOP AT z2ui5_cl_ifm_db=>interface_read_all( ) REFERENCE INTO DATA(lr_row).
      INSERT interface_of_row( lr_row->* ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD interface_of_row.
    result = VALUE #( name           = condense( row-name )
                      direction      = condense( row-direction )
                      handler        = condense( row-handler_class )
                      responsible    = condense( row-responsible )
                      retention_days = row-retention_days
                      auth_group     = condense( row-auth_group )
                      description    = condense( row-description ) ).
  ENDMETHOD.

ENDCLASS.
