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
    TYPES ty_t_history TYPE STANDARD TABLE OF ty_s_history WITH EMPTY KEY.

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

    result = NEW #( ).
    result->message_id = message_id.

  ENDMETHOD.

  METHOD z2ui5_if_app~main.

    me->client = client.
    IF client->check_on_init( ).
      model_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD view_display.

    DATA(view) = z2ui5_cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    DATA(page) = view->ele( `Shell`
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
      CATCH cx_root INTO DATA(lx_error).
        client->message_box_display( text = lx_error->get_text( )
                                     type = `error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD save.

    IF content = content_shown.
      client->message_toast_display( `No changes` ).
    ELSE.
      DATA(lv_version) = z2ui5_cl_ifm=>change_payload( message_id = message_id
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

    s_ui-show_edit    = xsdbool( can_change = abap_true AND s_ui-edit = abap_false ).
    s_ui-show_save    = xsdbool( can_change = abap_true AND s_ui-edit = abap_true ).
    s_ui-show_restart = xsdbool( s_ui-show_edit = abap_true OR
                                  ( message_id CP `IDOC:*` AND s_head-status = z2ui5_if_ifm_types=>cs_status-failed ) ).

  ENDMETHOD.

  METHOD model_init.

    TRY.
        model_read( ).
      CATCH cx_root INTO DATA(lx_error).
        client->message_box_display( text = lx_error->get_text( )
                                     type = `error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD model_read.

    DATA(ls_detail) = z2ui5_cl_ifm=>read( message_id ).

    DATA(lv_zone) = z2ui5_cl_ifm_context=>time_get_user_timezone( ).
    DATA(ls_message) = ls_detail-message.
    DATA(lv_version) = lines( ls_detail-t_content ).
    s_head = VALUE #( id           = ls_message-id
                      status       = ls_message-status
                      status_state = SWITCH #( ls_message-status
                                               WHEN z2ui5_if_ifm_types=>cs_status-processed THEN `Success`
                                               WHEN z2ui5_if_ifm_types=>cs_status-failed    THEN `Error`
                                               ELSE `Information` )
                      interface    = ls_message-interface
                      direction    = ls_message-direction
                      partner      = ls_message-partner
                      time         = z2ui5_cl_ifm_context=>time_get_text_by_stampl( val       = CONV #( ls_message-timestamp )
                                                                                    time_zone = lv_zone )
                      error        = ls_message-error
                      error_field  = COND #( WHEN ls_message-error_field IS NOT INITIAL
                                              THEN |Field: { ls_message-error_field }| )
                      has_error    = xsdbool( ls_message-error IS NOT INITIAL ) ).

    t_key = ls_detail-t_key.

    CLEAR content.
    IF lv_version > 0.
      s_head-version = ls_detail-t_content[ lv_version ]-version.
      content = z2ui5_cl_ifm_pretty=>pretty( ls_detail-t_content[ lv_version ]-payload ).
    ENDIF.

    content_shown = content.
    can_change = xsdbool( ls_message-status = z2ui5_if_ifm_types=>cs_status-failed
                          AND ls_message-source = z2ui5_if_ifm_types=>cs_source-stored ).
    ui_set( ).

    CLEAR t_history.
    LOOP AT ls_detail-t_history REFERENCE INTO DATA(lr_history).
      INSERT VALUE #( time   = z2ui5_cl_ifm_context=>time_get_text_by_stampl( val       = CONV #( lr_history->timestamp )
                                                                              time_zone = lv_zone )
                      user   = lr_history->user
                      action = to_mixed( lr_history->action )
                      text   = lr_history->text ) INTO TABLE t_history.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
