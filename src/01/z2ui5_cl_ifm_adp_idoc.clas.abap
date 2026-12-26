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
      DATA lt_status TYPE z2ui5_cl_ifm_context=>ty_t_idoc_status.
      lt_status = z2ui5_cl_ifm_context=>idoc_get_status( row-docnum ).
      IF lt_status IS NOT INITIAL.
        FIELD-SYMBOLS <temp1> LIKE LINE OF lt_status.
        DATA temp2 LIKE sy-tabix.
        temp2 = sy-tabix.
        READ TABLE lt_status INDEX lines( lt_status ) ASSIGNING <temp1>.
        sy-tabix = temp2.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        result-error = <temp1>-text.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_adapter~read_messages.
    IF filter-key_name IS NOT INITIAL OR filter-key_value IS NOT INITIAL OR allowed( `03` ) = abap_false.
      RETURN.
    ENDIF.
    DATA lt_type TYPE z2ui5_cl_ifm_context=>ty_t_range.
    IF filter-interface IS NOT INITIAL.
      DATA temp3 TYPE z2ui5_cl_ifm_context=>ty_t_range.
      CLEAR temp3.
      DATA temp4 LIKE LINE OF temp3.
      temp4-sign = `I`.
      temp4-option = `EQ`.
      temp4-low = to_upper( condense( filter-interface ) ).
      INSERT temp4 INTO TABLE temp3.
      lt_type = temp3.
    ENDIF.
    DATA temp5 TYPE z2ui5_cl_ifm_context=>ty_t_range.
    CLEAR temp5.
    DATA temp6 LIKE LINE OF temp5.
    temp6-sign = `I`.
    temp6-option = `EQ`.
    temp6-low = `2`.
    INSERT temp6 INTO TABLE temp5.
    DATA lt_rows TYPE z2ui5_cl_ifm_context=>ty_t_idoc.
    lt_rows = z2ui5_cl_ifm_context=>idoc_search(
        t_direction    = temp5
        t_message_type = lt_type
        max_rows       = 200 ).
    DATA ls_row LIKE LINE OF lt_rows.
    LOOP AT lt_rows INTO ls_row.
      IF filter-status IS NOT INITIAL AND status( ls_row-status ) <> to_upper( condense( filter-status ) ).
        CONTINUE.
      ENDIF.
      DATA ls_msg TYPE z2ui5_if_ifm_types=>ty_s_message.
      ls_msg = map( ls_row ).
      IF ( filter-from IS INITIAL OR ls_msg-timestamp >= filter-from )
         AND ( filter-to IS INITIAL OR ls_msg-timestamp <= filter-to ).
        INSERT ls_msg INTO TABLE result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_adapter~read.
    IF allowed( `03` ) = abap_true AND strlen( message_id ) = 21
       AND message_id(5) = `IDOC:` AND message_id+5 CO `0123456789`.
      DATA temp7 TYPE z2ui5_cl_ifm_context=>ty_t_range.
      CLEAR temp7.
      DATA temp8 LIKE LINE OF temp7.
      temp8-sign = `I`.
      temp8-option = `EQ`.
      temp8-low = message_id+5.
      INSERT temp8 INTO TABLE temp7.
      DATA temp1 TYPE z2ui5_cl_ifm_context=>ty_t_range.
      CLEAR temp1.
      DATA temp2 LIKE LINE OF temp1.
      temp2-sign = `I`.
      temp2-option = `EQ`.
      temp2-low = `2`.
      INSERT temp2 INTO TABLE temp1.
      DATA lt_rows TYPE z2ui5_cl_ifm_context=>ty_t_idoc.
      lt_rows = z2ui5_cl_ifm_context=>idoc_search(
          t_docnum    = temp7
          t_direction = temp1
          max_rows    = 1 ).
      IF lt_rows IS NOT INITIAL.
        FIELD-SYMBOLS <temp9> LIKE LINE OF lt_rows.
        DATA temp10 LIKE sy-tabix.
        temp10 = sy-tabix.
        READ TABLE lt_rows INDEX 1 ASSIGNING <temp9>.
        sy-tabix = temp10.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        result = map( <temp9> ).
        RETURN.
      ENDIF.
    ENDIF.
    RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `IDoc unavailable`.
  ENDMETHOD.

  METHOD z2ui5_if_ifm_adapter~restart.
    DATA ls_msg TYPE z2ui5_if_ifm_types=>ty_s_message.
    ls_msg = z2ui5_if_ifm_adapter~read( message_id ).
    IF ls_msg-status <> z2ui5_if_ifm_types=>cs_status-failed OR allowed( `16` ) = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `IDoc retry unavailable`.
    ENDIF.
    DATA lv_number TYPE string.
    lv_number = substring( val = message_id off = 5 ).
    z2ui5_cl_ifm_context=>idoc_reprocess( lv_number ).
  ENDMETHOD.
ENDCLASS.
