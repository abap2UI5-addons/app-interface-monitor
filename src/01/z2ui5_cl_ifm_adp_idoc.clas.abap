"! The latest 200 inbound IDocs. Requires explicit display and retry grants.
CLASS z2ui5_cl_ifm_adp_idoc DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_ifm_adapter.
    "! Translate the inbound control record status.
    CLASS-METHODS status IMPORTING code TYPE string RETURNING VALUE(result) TYPE string.
  PRIVATE SECTION.
    METHODS map IMPORTING row TYPE z2ui5_cl_ifm_context=>ty_s_idoc
                RETURNING VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_message.
    METHODS allowed IMPORTING activity TYPE string RETURNING VALUE(result) TYPE abap_bool.
ENDCLASS.

CLASS z2ui5_cl_ifm_adp_idoc IMPLEMENTATION.
  METHOD z2ui5_if_ifm_adapter~name.
    result = `IDOC`.
  ENDMETHOD.

  METHOD allowed.
    IF z2ui5_cl_ifm_context=>check_abap_cloud( ) = abap_true OR z2ui5_cl_ifm_context=>rtti_check_type_exists( `EDIDC` ) = abap_false.
      RETURN.
    ENDIF.
    result = z2ui5_cl_ifm_context=>auth_check( object   = `Z2UI5_IFM`
                                                field    = `ZIFMSRC`
                                                value    = `IDOC`
                                                activity = activity ).
  ENDMETHOD.

  METHOD status.
    CASE code.
      WHEN `51` OR `56` OR `60` OR `61` OR `63` OR `65`.
        result = z2ui5_if_ifm_types=>cs_status-failed.
      WHEN `53`.
        result = z2ui5_if_ifm_types=>cs_status-processed.
      WHEN OTHERS.
        result = z2ui5_if_ifm_types=>cs_status-received.
    ENDCASE.
  ENDMETHOD.

  METHOD map.
    result-id = |IDOC:{ row-docnum }|.
    result-source = `IDOC`.
    result-interface = row-message_type.
    result-partner = row-sender_partner.
    result-direction = z2ui5_if_ifm_types=>cs_direction-in.
    result-status = status( row-status ).
    result-timestamp = z2ui5_cl_ifm_context=>time_get_stampl_by_date_time( date = row-created_date
                                                                           time = row-created_time ).
    IF result-status = z2ui5_if_ifm_types=>cs_status-failed.
      DATA(lt_status) = z2ui5_cl_ifm_context=>idoc_get_status( row-docnum ).
      IF lt_status IS NOT INITIAL.
        result-error = lt_status[ lines( lt_status ) ]-text.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_adapter~read_messages.
    IF filter-key_name IS NOT INITIAL OR filter-key_value IS NOT INITIAL OR allowed( `03` ) = abap_false.
      RETURN.
    ENDIF.
    DATA lt_type TYPE z2ui5_cl_ifm_context=>ty_t_range.
    IF filter-interface IS NOT INITIAL.
      lt_type = VALUE #( ( sign = `I` option = `EQ` low = to_upper( condense( filter-interface ) ) ) ).
    ENDIF.
    DATA(lt_rows) = z2ui5_cl_ifm_context=>idoc_search(
        t_direction    = VALUE #( ( sign = `I` option = `EQ` low = `2` ) )
        t_message_type = lt_type
        max_rows       = 200 ).
    LOOP AT lt_rows INTO DATA(ls_row).
      IF filter-status IS NOT INITIAL AND status( ls_row-status ) <> to_upper( condense( filter-status ) ).
        CONTINUE.
      ENDIF.
      DATA(ls_msg) = map( ls_row ).
      IF ( filter-from IS INITIAL OR ls_msg-timestamp >= filter-from )
         AND ( filter-to IS INITIAL OR ls_msg-timestamp <= filter-to ).
        INSERT ls_msg INTO TABLE result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_adapter~read.
    IF allowed( `03` ) = abap_true AND strlen( message_id ) = 21
       AND message_id(5) = `IDOC:` AND message_id+5 CO `0123456789`.
      DATA(lt_rows) = z2ui5_cl_ifm_context=>idoc_search(
          t_docnum    = VALUE #( ( sign = `I` option = `EQ` low = message_id+5 ) )
          t_direction = VALUE #( ( sign = `I` option = `EQ` low = `2` ) )
          max_rows    = 1 ).
      IF lt_rows IS NOT INITIAL.
        result = map( lt_rows[ 1 ] ).
        RETURN.
      ENDIF.
    ENDIF.
    RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `IDoc unavailable`.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_adapter~restart.
    DATA(ls_msg) = z2ui5_if_ifm_adapter~read( message_id ).
    IF ls_msg-status <> z2ui5_if_ifm_types=>cs_status-failed OR allowed( `16` ) = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `IDoc retry unavailable`.
    ENDIF.
    DATA(lv_number) = substring( val = message_id off = 5 ).
    z2ui5_cl_ifm_context=>idoc_reprocess( lv_number ).
  ENDMETHOD.
ENDCLASS.
