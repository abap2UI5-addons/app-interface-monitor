"! Maintain the interface registry. Native adapters remain separate.
CLASS z2ui5_cl_ifm_app_cfg DEFINITION PUBLIC CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_app.
    DATA entries TYPE z2ui5_if_ifm_types=>ty_t_interface.
    DATA form TYPE z2ui5_if_ifm_types=>ty_s_interface.
    DATA days TYPE string.
    DATA notice TYPE string.
    DATA editing TYPE abap_bool.
  PROTECTED SECTION.
    DATA confirming TYPE abap_bool.
    DATA original TYPE z2ui5_if_ifm_types=>ty_s_interface.
    METHODS reset_form.
    METHODS save.
    METHODS check_current.
ENDCLASS.

CLASS z2ui5_cl_ifm_app_cfg IMPLEMENTATION.
  METHOD reset_form.
    CLEAR: original, form, editing, confirming.
    form-direction = `IN`.
    days = `0`.
  ENDMETHOD.

  METHOD check_current.
    IF original-name IS INITIAL OR original <> z2ui5_cl_ifm=>get_interface( original-name ).
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `Select the current entry again`.
    ENDIF.
  ENDMETHOD.

  METHOD save.
    form-name = to_upper( condense( form-name ) ).
    form-direction = to_upper( condense( form-direction ) ).
    IF days IS INITIAL OR days CN `0123456789` OR strlen( days ) > 9.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `Enter one to nine digits for retention`.
    ENDIF.
    IF strlen( form-handler ) > 30 OR strlen( form-responsible ) > 12
       OR strlen( form-auth_group ) > 10 OR strlen( form-description ) > 80.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `A field exceeds its database length`.
    ENDIF.
    IF original-name IS INITIAL.
      DATA lt_entries TYPE z2ui5_if_ifm_types=>ty_t_interface.
      lt_entries = z2ui5_cl_ifm=>get_interfaces( ).
      DATA temp5 LIKE sy-subrc.
      READ TABLE lt_entries WITH KEY name = form-name TRANSPORTING NO FIELDS.
      temp5 = sy-subrc.
      IF temp5 = 0.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `Name already registered. Select the entry to edit it.`.
      ENDIF.
    ELSE.
      check_current( ).
      IF form-name <> original-name.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `The name cannot change`.
      ENDIF.
    ENDIF.
    form-retention_days = days.
    z2ui5_cl_ifm=>register( form ).
    z2ui5_cl_ifm_sys=>db_commit( ).
    notice = |Saved { form-name }|.
    reset_form( ).
  ENDMETHOD.

  METHOD z2ui5_if_app~main.
    DATA lt_arg TYPE string_table.
    IF z2ui5_cl_ifm_context=>auth_check( object = `Z2UI5_IFM` field = `ZIFMSRC`
                                         value = `CONFIG` activity = `02` ) = abap_false.
      client->message_box_display( `Interface configuration is restricted` ).
      RETURN.
    ENDIF.
    CLEAR notice.
    IF client->check_on_init( ) IS NOT INITIAL.
      reset_form( ).
    ENDIF.
    TRY.
        CASE client->get_event( ).
          WHEN `NEW`.
            reset_form( ).
          WHEN `PICK`.
            lt_arg = client->get( )-t_event_arg.
            FIELD-SYMBOLS <temp6> LIKE LINE OF lt_arg.
            DATA temp7 LIKE sy-tabix.
            temp7 = sy-tabix.
            READ TABLE lt_arg INDEX 1 ASSIGNING <temp6>.
            sy-tabix = temp7.
            IF sy-subrc <> 0.
              ASSERT 1 = 0.
            ENDIF.
            original = z2ui5_cl_ifm=>get_interface( <temp6> ).
            form = original.
            days = |{ form-retention_days }|.
            editing = abap_true.
            confirming = abap_false.
          WHEN `SAVE`.
            save( ).
          WHEN `DELETE`.
            check_current( ).
            confirming = abap_true.
            notice = |Remove { original-name } from the registry? Messages are kept.|.
          WHEN `CANCEL`.
            confirming = abap_false.
          WHEN `CONFIRM`.
            IF confirming = abap_true.
              check_current( ).
              DATA temp8 TYPE z2ui5_if_ifm_types=>ty_s_filter.
              CLEAR temp8.
              temp8-interface = original-name.
              temp8-max_rows = 1.
              IF z2ui5_cl_ifm=>search( temp8 ) IS NOT INITIAL.
                RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `This interface still has messages`.
              ENDIF.
              z2ui5_cl_ifm_db=>interface_delete( original-name ).
              z2ui5_cl_ifm_sys=>db_commit( ).
              notice = |Removed { original-name }|.
              reset_form( ).
            ENDIF.
        ENDCASE.
        DATA lx TYPE REF TO cx_root.
      CATCH cx_root INTO lx.
        confirming = abap_false.
        notice = lx->get_text( ).
    ENDTRY.
    entries = z2ui5_cl_ifm=>get_interfaces( ).
    DATA view TYPE REF TO z2ui5_cl_ui5_view_builder.
    view = z2ui5_cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns` v = `sap.m`
            )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
            )->a( n = `height` v = `100%` ).
    DATA page TYPE REF TO z2ui5_cl_ui5_view_builder.
    page = view->ele( `Page`
        )->a( n = `title` v = `Interface configuration`
        )->a( n = `class` v = `sapUiContentPadding`
        )->a( n = `showNavButton` b = client->check_app_prev_stack( )
        )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).
    page->tag( `Text` )->a( n = `text` v = client->_bind( notice ) ).
    IF confirming = abap_true.
      page->tag( `Button` )->a( n = `text` v = `Confirm deletion` )->a( n = `press` v = client->_event( `CONFIRM` ) ).
      page->tag( `Button` )->a( n = `text` v = `Cancel` )->a( n = `press` v = client->_event( `CANCEL` ) ).
    ELSE.
      page->tag( `Label` )->a( n = `text` v = `Interface` ).
      DATA temp1 TYPE xsdboolean.
      temp1 = boolc( editing = abap_false ).
      page->tag( `Input`
          )->a( n = `maxLength` v = `30`
          )->a( n = `value` v = client->_bind( form-name )
          )->a( n = `editable` b = temp1 ).
      page->tag( `Label` )->a( n = `text` v = `Direction (IN or OUT)` ).
      page->tag( `Input`
          )->a( n = `maxLength` v = `3`
          )->a( n = `value` v = client->_bind( form-direction ) ).
      page->tag( `Label` )->a( n = `text` v = `Handler class (optional)` ).
      page->tag( `Input`
          )->a( n = `maxLength` v = `30`
          )->a( n = `value` v = client->_bind( form-handler ) ).
      page->tag( `Label` )->a( n = `text` v = `Responsible user` ).
      page->tag( `Input`
          )->a( n = `maxLength` v = `12`
          )->a( n = `value` v = client->_bind( form-responsible ) ).
      page->tag( `Label` )->a( n = `text` v = `Retention in days (0 keeps messages)` ).
      page->tag( `Input`
          )->a( n = `maxLength` v = `9`
          )->a( n = `value` v = client->_bind( days ) ).
      page->tag( `Label` )->a( n = `text` v = `Authorization group` ).
      page->tag( `Input`
          )->a( n = `maxLength` v = `10`
          )->a( n = `value` v = client->_bind( form-auth_group ) ).
      page->tag( `Label` )->a( n = `text` v = `Description` ).
      page->tag( `Input`
          )->a( n = `maxLength` v = `80`
          )->a( n = `value` v = client->_bind( form-description ) ).
      page->tag( `Button` )->a( n = `text` v = `New` )->a( n = `press` v = client->_event( `NEW` ) ).
      page->tag( `Button` )->a( n = `text` v = `Save` )->a( n = `press` v = client->_event( `SAVE` ) ).
      page->tag( `Button`
          )->a( n = `text` v = `Delete`
          )->a( n = `enabled` v = client->_bind( editing )
          )->a( n = `press` v = client->_event( `DELETE` ) ).
      page->ele( `List`
          )->a( n = `headerText` v = `Registered interfaces`
          )->a( n = `items` v = client->_bind( entries )
          )->tag( `StandardListItem`
              )->a( n = `title` v = `{NAME}`
              )->a( n = `description` v = `{DESCRIPTION}`
              )->a( n = `info` v = `{DIRECTION}`
              )->a( n = `type` v = `Navigation`
              )->a( n = `press` v = client->_event( val = `PICK` arg = `${NAME}` ) ).
    ENDIF.
    client->view_display( view->stringify( ) ).
  ENDMETHOD.
ENDCLASS.
