"! The interface monitor - one message: its header (status, interface,
"! partner, time), the error with its field, the business keys, the
"! current content - indented when it is JSON or XML - and the history.
"! Called from the list (z2ui5_cl_ifm_app), which it goes back to.
CLASS z2ui5_cl_ifm_app_msg DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_app.

    TYPES:
      "! The header of the message.
      BEGIN OF ty_s_head,
        id           TYPE string,
        status       TYPE string,
        "! the value state of the status: Success, Error, Information
        status_state TYPE string,
        interface    TYPE string,
        direction    TYPE string,
        partner      TYPE string,
        "! the time, in the time zone of the user
        time         TYPE string,
        "! the number of the content version shown
        version      TYPE i,
        error        TYPE string,
        error_field  TYPE string,
        "! abap_true when there is an error to show
        has_error    TYPE abap_bool,
      END OF ty_s_head.

    TYPES:
      "! An entry of the history.
      BEGIN OF ty_s_history,
        time   TYPE string,
        user   TYPE string,
        action TYPE string,
        text   TYPE string,
      END OF ty_s_history.
    TYPES ty_t_history TYPE STANDARD TABLE OF ty_s_history WITH DEFAULT KEY.

    TYPES:
      "! What the screen offers - set in ABAP, bound to visible and editable.
      BEGIN OF ty_s_ui,
        "! the content is being corrected
        edit         TYPE abap_bool,
        show_edit    TYPE abap_bool,
        show_save    TYPE abap_bool,
        show_restart TYPE abap_bool,
      END OF ty_s_ui.

    DATA s_head    TYPE ty_s_head.
    DATA s_ui      TYPE ty_s_ui.
    DATA t_key     TYPE z2ui5_if_ifm_types=>ty_t_key.
    "! the current content version, indented
    DATA content   TYPE string.
    DATA t_history TYPE ty_t_history.

    "! The app for one message - what the list hands to nav_app_call( ).
    "! @parameter message_id | the id of the message
    "! @parameter result     | the app
    CLASS-METHODS factory
      IMPORTING
        message_id    TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO z2ui5_cl_ifm_app_msg.

  PROTECTED SECTION.
    DATA client TYPE REF TO z2ui5_if_client.
    DATA message_id TYPE string.
    "! the content as it was put on screen - what Save compares with
    DATA content_shown TYPE string.
    "! abap_true for a failed message stored here: it may be corrected and processed again
    DATA can_change TYPE abap_bool.

    METHODS view_display.
    METHODS on_event.
    METHODS model_init.

    "! Reads the message and everything that belongs to it.
    METHODS model_read.

    "! Sets what the screen offers.
    METHODS ui_set.

    "! Stores the corrected content as a new version.
    METHODS save.

    "! Processes the message again and says what came of it.
    METHODS restart.

  PRIVATE SECTION.
ENDCLASS.


CLASS z2ui5_cl_ifm_app_msg IMPLEMENTATION.

  METHOD factory.

    CREATE OBJECT result.
    result->message_id = message_id.

  ENDMETHOD.

  METHOD z2ui5_if_app~main.

    me->client = client.
    IF client->check_on_init( ) IS NOT INITIAL.
      model_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ) IS NOT INITIAL.
      view_display( ).
    ELSEIF client->check_on_event( ) IS NOT INITIAL.
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA view TYPE REF TO z2ui5_cl_ui5_view_builder.
    view = z2ui5_cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    DATA page TYPE REF TO z2ui5_cl_ui5_view_builder.
    page = view->ele( `Shell`
        )->ele( `Page`
            )->a( n = `title`           v = client->_bind( s_head-interface )
            )->a( n = `showNavButton`   v = `true`
            )->a( n = `navButtonPress`  v = client->_event_nav_app_leave( ) ).

    page->ele( `ObjectHeader`
        )->a( n = `title`           v = client->_bind( s_head-interface )
        )->a( n = `numberUnit`      v = client->_bind( s_head-direction )

        )->ele( `statuses`
            )->tag( `ObjectStatus`
                )->a( n = `text`  v = client->_bind( s_head-status )
                )->a( n = `state` v = client->_bind( s_head-status_state )
        )->end(
        )->ele( `attributes`
            )->tag( `ObjectAttribute`
                )->a( n = `title` v = `Partner`
                )->a( n = `text`  v = client->_bind( s_head-partner )
            )->tag( `ObjectAttribute`
                )->a( n = `title` v = `Time`
                )->a( n = `text`  v = client->_bind( s_head-time )
            )->tag( `ObjectAttribute`
                )->a( n = `title` v = `Message`
                )->a( n = `text`  v = client->_bind( s_head-id ) ).

    page->ele( `MessageStrip`
        )->a( n = `type`     v = `Error`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( s_head-has_error )
        )->a( n = `text`     v = client->_bind( s_head-error ) ).

    page->tag( `Text`
        )->a( n = `text`    v = client->_bind( s_head-error_field )
        )->a( n = `visible` v = client->_bind( s_head-has_error ) ).

    page->ele( `Panel`
        )->a( n = `headerText` v = `Keys`

        )->ele( `Table`
            )->a( n = `items`      v = client->_bind( t_key )
            )->a( n = `noDataText` v = `No keys`

            )->ele( `columns`
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Name`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(

            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->ele( `cells`
                        )->tag( `Text`
                            )->a( n = `text` v = `{NAME}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{VALUE}` ).

    page->ele( `Panel`
        )->a( n = `headerText` v = `Content`

        )->tag( `TextArea`
            )->a( n = `value`    v = client->_bind( content )
            )->a( n = `editable` v = client->_bind( s_ui-edit )
            )->a( n = `width`    v = `100%`
            )->a( n = `rows`     v = `16` ).

    page->ele( `Panel`
        )->a( n = `headerText` v = `History`

        )->ele( `Table`
            )->a( n = `items` v = client->_bind( t_history )

            )->ele( `columns`
                )->ele( `Column`
                    )->a( n = `width` v = `11rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Time`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `8rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `User`
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `8rem`

                    )->tag( `Text`
                        )->a( n = `text` v = `Action`
                )->end(
                )->ele( `Column`
                    )->tag( `Text`
                        )->a( n = `text` v = `Text`
                )->end(
            )->end(

            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->ele( `cells`
                        )->tag( `Text`
                            )->a( n = `text` v = `{TIME}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{USER}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{ACTION}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{TEXT}` ).

    page->ele( `footer`
        )->ele( `OverflowToolbar`
            )->tag( `ToolbarSpacer`
            )->tag( `Button`
                )->a( n = `text`    v = `Edit`
                )->a( n = `icon`    v = `sap-icon://edit`
                )->a( n = `visible` v = client->_bind( s_ui-show_edit )
                )->a( n = `press`   v = client->_event( `EDIT` )
            )->tag( `Button`
                )->a( n = `text`    v = `Save`
                )->a( n = `type`    v = `Emphasized`
                )->a( n = `visible` v = client->_bind( s_ui-show_save )
                )->a( n = `press`   v = client->_event( `SAVE` )
            )->tag( `Button`
                )->a( n = `text`    v = `Cancel`
                )->a( n = `visible` v = client->_bind( s_ui-show_save )
                )->a( n = `press`   v = client->_event( `CANCEL` )
            )->tag( `Button`
                )->a( n = `text`    v = `Process again`
                )->a( n = `type`    v = `Emphasized`
                )->a( n = `icon`    v = `sap-icon://refresh`
                )->a( n = `visible` v = client->_bind( s_ui-show_restart )
                )->a( n = `press`   v = client->_event( `RESTART` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    TRY.
        CASE client->get_event( ).
          WHEN `EDIT`.
            s_ui-edit = abap_true.
            ui_set( ).
          WHEN `CANCEL`.
            content = content_shown.
            s_ui-edit = abap_false.
            ui_set( ).
          WHEN `SAVE`.
            save( ).
          WHEN `RESTART`.
            restart( ).
        ENDCASE.
        DATA lx_error TYPE REF TO cx_root.
      CATCH cx_root INTO lx_error.
        client->message_box_display( text = lx_error->get_text( )
                                     type = `error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD save.

    IF content = content_shown.
      client->message_toast_display( `No changes` ).
    ELSE.
      DATA lv_version TYPE i.
      lv_version = z2ui5_cl_ifm=>change_payload( message_id = message_id
                                                       payload    = content ).
      client->message_toast_display( |Saved as version { lv_version }| ).
    ENDIF.
    s_ui-edit = abap_false.
    model_read( ).

  ENDMETHOD.

  METHOD restart.

    z2ui5_cl_ifm=>restart( message_id ).
    model_read( ).
    IF s_head-status = z2ui5_if_ifm_types=>cs_status-processed.
      client->message_toast_display( `Processed` ).
    ELSE.
      client->message_box_display( text = |Failed again: { s_head-error }|
                                   type = `error` ).
    ENDIF.

  ENDMETHOD.

  METHOD ui_set.

    DATA temp10 TYPE xsdboolean.
    temp10 = boolc( can_change = abap_true AND s_ui-edit = abap_false ).
    s_ui-show_edit    = temp10.
    DATA temp11 TYPE xsdboolean.
    temp11 = boolc( can_change = abap_true AND s_ui-edit = abap_true ).
    s_ui-show_save    = temp11.
    DATA temp12 TYPE xsdboolean.
    temp12 = boolc( s_ui-show_edit = abap_true OR
( message_id CP `IDOC:*` AND s_head-status = z2ui5_if_ifm_types=>cs_status-failed ) ).
    s_ui-show_restart = temp12.

  ENDMETHOD.

  METHOD model_init.

    TRY.
        model_read( ).
        DATA lx_error TYPE REF TO cx_root.
      CATCH cx_root INTO lx_error.
        client->message_box_display( text = lx_error->get_text( )
                                     type = `error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD model_read.

    DATA ls_detail TYPE z2ui5_if_ifm_types=>ty_s_detail.
    ls_detail = z2ui5_cl_ifm=>read( message_id ).

    DATA lv_zone TYPE string.
    lv_zone = z2ui5_cl_ifm_context=>time_get_user_timezone( ).
    DATA ls_message LIKE ls_detail-message.
    ls_message = ls_detail-message.
    DATA lv_version TYPE i.
    lv_version = lines( ls_detail-t_content ).
    CLEAR s_head.
    s_head-id = ls_message-id.
    s_head-status = ls_message-status.
    DATA temp1 TYPE z2ui5_cl_ifm_app_msg=>ty_s_head-status_state.
    CASE ls_message-status.
      WHEN z2ui5_if_ifm_types=>cs_status-processed.
        temp1 = `Success`.
      WHEN z2ui5_if_ifm_types=>cs_status-failed.
        temp1 = `Error`.
      WHEN OTHERS.
        temp1 = `Information`.
    ENDCASE.
    s_head-status_state = temp1.
    s_head-interface = ls_message-interface.
    s_head-direction = ls_message-direction.
    s_head-partner = ls_message-partner.
    DATA temp2 TYPE timestampl.
    temp2 = ls_message-timestamp.
    s_head-time = z2ui5_cl_ifm_context=>time_get_text_by_stampl( val = temp2
time_zone = lv_zone ).
    s_head-error = ls_message-error.
    DATA temp3 TYPE z2ui5_cl_ifm_app_msg=>ty_s_head-error_field.
    IF ls_message-error_field IS NOT INITIAL.
      temp3 = |Field: { ls_message-error_field }|.
    ELSE.
      CLEAR temp3.
    ENDIF.
    s_head-error_field = temp3.
    DATA temp13 TYPE xsdboolean.
    temp13 = boolc( ls_message-error IS NOT INITIAL ).
    s_head-has_error = temp13.

    t_key = ls_detail-t_key.

    CLEAR content.
    IF lv_version > 0.
      FIELD-SYMBOLS <temp36> LIKE LINE OF ls_detail-t_content.
      DATA temp37 LIKE sy-tabix.
      temp37 = sy-tabix.
      READ TABLE ls_detail-t_content INDEX lv_version ASSIGNING <temp36>.
      sy-tabix = temp37.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      s_head-version = <temp36>-version.
      FIELD-SYMBOLS <temp38> LIKE LINE OF ls_detail-t_content.
      DATA temp39 LIKE sy-tabix.
      temp39 = sy-tabix.
      READ TABLE ls_detail-t_content INDEX lv_version ASSIGNING <temp38>.
      sy-tabix = temp39.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      content = z2ui5_cl_ifm_pretty=>pretty( <temp38>-payload ).
    ENDIF.

    content_shown = content.
    DATA temp14 TYPE xsdboolean.
    temp14 = boolc( ls_message-status = z2ui5_if_ifm_types=>cs_status-failed
AND ls_message-source = z2ui5_if_ifm_types=>cs_source-stored ).
    can_change = temp14.
    ui_set( ).

    CLEAR t_history.
    DATA temp40 LIKE LINE OF ls_detail-t_history.
    DATA lr_history LIKE REF TO temp40.
    LOOP AT ls_detail-t_history REFERENCE INTO lr_history.
      DATA temp41 TYPE z2ui5_cl_ifm_app_msg=>ty_s_history.
      CLEAR temp41.
      DATA temp4 TYPE timestampl.
      temp4 = lr_history->timestamp.
      temp41-time = z2ui5_cl_ifm_context=>time_get_text_by_stampl( val = temp4 time_zone = lv_zone ).
      temp41-user = lr_history->user.
      temp41-action = to_mixed( lr_history->action ).
      temp41-text = lr_history->text.
      INSERT temp41 INTO TABLE t_history.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
