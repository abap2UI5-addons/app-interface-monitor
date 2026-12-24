"! A message as its handler sees it (z2ui5_if_ifm_message): the data it is
"! made with, and the keys and the partner the handler adds. It writes
"! nothing - z2ui5_cl_ifm stores what the handler left in it.
CLASS z2ui5_cl_ifm_message DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_ifm_message.

    "! The longest name of a key.
    CONSTANTS c_key_name_length TYPE i VALUE 30.
    "! The longest value of a key.
    CONSTANTS c_key_value_length TYPE i VALUE 120.
    "! The longest partner.
    CONSTANTS c_partner_length TYPE i VALUE 60.

    "! Makes a message.
    "! @parameter id        | the id
    "! @parameter interface | the interface it belongs to
    "! @parameter payload   | its content
    "! @parameter partner   | the partner it comes from or goes to
    "! @parameter t_key     | its business keys so far
    "! @parameter t_history | its history so far
    METHODS constructor
      IMPORTING
        !id       TYPE clike
        interface TYPE clike
        payload   TYPE string
        partner   TYPE clike OPTIONAL
        t_key     TYPE z2ui5_if_ifm_types=>ty_t_key OPTIONAL
        t_history TYPE z2ui5_if_ifm_types=>ty_t_history OPTIONAL.

  PROTECTED SECTION.

  PRIVATE SECTION.
    DATA mv_id        TYPE string.
    DATA mv_interface TYPE string.
    DATA mv_payload   TYPE string.
    DATA mv_partner   TYPE string.
    DATA mt_key       TYPE z2ui5_if_ifm_types=>ty_t_key.
    DATA mt_history   TYPE z2ui5_if_ifm_types=>ty_t_history.

ENDCLASS.


CLASS z2ui5_cl_ifm_message IMPLEMENTATION.

  METHOD constructor.
    mv_id        = id.
    mv_interface = interface.
    mv_payload   = payload.
    z2ui5_if_ifm_message~set_partner( partner ).
    DATA temp13 LIKE LINE OF t_key.
    DATA lr_key LIKE REF TO temp13.
    LOOP AT t_key REFERENCE INTO lr_key.
      z2ui5_if_ifm_message~add_key( name  = lr_key->name
                                    value = lr_key->value ).
    ENDLOOP.
    mt_history = t_history.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_message~id.
    result = mv_id.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_message~interface.
    result = mv_interface.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_message~payload.
    result = mv_payload.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_message~add_key.
    DATA lv_name TYPE string.
    lv_name = to_upper( condense( name ) ).
    IF lv_name IS INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = `A key needs a name`.
    ENDIF.
    IF strlen( lv_name ) > c_key_name_length.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |The name of key { lv_name } is longer than { c_key_name_length } characters|.
    ENDIF.

    DATA lv_value TYPE string.
    lv_value = condense( value ).
    IF strlen( lv_value ) > c_key_value_length.
      lv_value = substring( val = lv_value
                            len = c_key_value_length ).
    ENDIF.

    DELETE mt_key WHERE name = lv_name.
    DATA temp14 TYPE z2ui5_if_ifm_types=>ty_s_key.
    CLEAR temp14.
    temp14-name = lv_name.
    temp14-value = lv_value.
    INSERT temp14 INTO TABLE mt_key.
    SORT mt_key BY name.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_message~set_partner.
    mv_partner = condense( partner ).
    IF strlen( mv_partner ) > c_partner_length.
      mv_partner = substring( val = mv_partner
                              len = c_partner_length ).
    ENDIF.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_message~partner.
    result = mv_partner.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_message~keys.
    result = mt_key.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_message~history.
    result = mt_history.
  ENDMETHOD.

ENDCLASS.
