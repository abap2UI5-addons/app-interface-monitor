"! The interface monitor - the list: a filter bar, the number of messages
"! per status, the messages of the filter, newest first, a page at a time.
"! A press on a row opens the message. Start it with
"! ?app_start=z2ui5_cl_ifm_app.
CLASS z2ui5_cl_ifm_app DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES z2ui5_if_app.

    TYPES:
      "! The filter as the filter bar shows it.
      BEGIN OF ty_s_filter,
        interface TYPE string,
        "! empty for every status
        status    TYPE string,
        "! a date, yyyyMMdd, in the time zone of the user
        date_from TYPE string,
        "! a date, yyyyMMdd, in the time zone of the user
        date_to   TYPE string,
        key_name  TYPE string,
        "! a value with * is a pattern
        key_value TYPE string,
      END OF ty_s_filter.

    TYPES:
      "! A row of the table.
      BEGIN OF ty_s_row,
        id           TYPE string,
        status       TYPE string,
        "! the value state of the status: Success, Error, Information
        status_state TYPE string,
        interface    TYPE string,
        partner      TYPE string,
        "! the time, in the time zone of the user
        time         TYPE string,
        error        TYPE string,
        "! ticked for Process again
        selected     TYPE abap_bool,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH DEFAULT KEY.

    TYPES:
      "! An item of the status selection: the status and its number.
      BEGIN OF ty_s_status,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_status.
    TYPES ty_t_status TYPE STANDARD TABLE OF ty_s_status WITH DEFAULT KEY.

    TYPES:
      "! An interface to choose in the filter.
      BEGIN OF ty_s_interface,
        name        TYPE string,
        description TYPE string,
      END OF ty_s_interface.
    TYPES ty_t_interface TYPE STANDARD TABLE OF ty_s_interface WITH DEFAULT KEY.

    "! The number of rows a page has.
    CONSTANTS c_page_size TYPE i VALUE 50.

    DATA s_filter     TYPE ty_s_filter.
    DATA t_row        TYPE ty_t_row.
    DATA t_status     TYPE ty_t_status.
    DATA t_interface  TYPE ty_t_interface.
    "! abap_true while there may be more rows than the table shows
    DATA more_visible TYPE abap_bool.

    TYPES:
      "! What Process again for the ticked rows came to.
      BEGIN OF ty_s_restart,
        processed TYPE i,
        failed    TYPE i,
        "! ticked, but not failed - not processed again
        skipped   TYPE i,
      END OF ty_s_restart.

    TYPES:
      "! A message that failed again, with its error.
      BEGIN OF ty_s_failed,
        id        TYPE string,
        interface TYPE string,
        error     TYPE string,
      END OF ty_s_failed.
    TYPES ty_t_failed TYPE STANDARD TABLE OF ty_s_failed WITH DEFAULT KEY.

    DATA s_restart TYPE ty_s_restart.
    DATA t_failed  TYPE ty_t_failed.

  PROTECTED SECTION.
    DATA client TYPE REF TO z2ui5_if_client.

    METHODS view_display.
    METHODS on_event.
    METHODS model_init.

    "! Reads the numbers per status and the first page of the filter.
    METHODS search.

    "! Reads the next page and adds it to the table.
    METHODS more.

    "! Opens the message of the row pressed.
    METHODS select.

    "! Processes the ticked failed messages again and shows the result.
    METHODS restart_many.

    "! The dialog with the result of restart_many( ).
    METHODS popup_restart.

    "! The filter of the core for what the filter bar shows; raises
    "! z2ui5_cx_ifm_error for a date that is no date.
    METHODS filter
      RETURNING
        VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_filter.

    METHODS timestamp_of_date
      IMPORTING
        !date         TYPE string
        !time         TYPE t
      RETURNING
        VALUE(result) TYPE timestamp.

    METHODS rows_of_messages
      IMPORTING
        !messages     TYPE z2ui5_if_ifm_types=>ty_t_message
      RETURNING
        VALUE(result) TYPE ty_t_row.

  PRIVATE SECTION.
ENDCLASS.


CLASS z2ui5_cl_ifm_app IMPLEMENTATION.

  METHOD z2ui5_if_app~main.

    me->client = client.
    IF client->check_on_init( ) IS NOT INITIAL.
      model_init( ).
      view_display( ).
    ELSEIF client->check_on_nav_back( ) IS NOT INITIAL.
      " back from a message: the filter stays, the rows are read again
      TRY.
          CLEAR t_interface.
          model_init( ).
          DATA lx_error TYPE REF TO cx_root.
        CATCH cx_root INTO lx_error.
          client->message_box_display( text = lx_error->get_text( ) type = `error` ).
      ENDTRY.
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
            )->a( n = `xmlns:core`   v = `sap.ui.core`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    DATA page TYPE REF TO z2ui5_cl_ui5_view_builder.
    page = view->ele( `Shell`
        )->ele( `Page`
            )->a( n = `title` v = `Interface Monitor` ).

    IF z2ui5_cl_ifm_context=>auth_check( object = `Z2UI5_IFM` field = `ZIFMSRC`
                                         value = `CONFIG` activity = `02` ) = abap_true.
      page->tag( `Button` )->a( n = `text` v = `Configure interfaces` )->a( n = `press` v = client->_event( `CONFIG` ) ).
    ENDIF.
    page->ele( `OverflowToolbar`
        )->ele( `content`

            )->ele( `ComboBox`
                )->a( n = `width`       v = `14rem`
                )->a( n = `placeholder` v = `Interface`
                )->a( n = `selectedKey` v = client->_bind( s_filter-interface )
                )->a( n = `items`       v = client->_bind( t_interface )

                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{NAME}`
                    )->a( n = `text` v = `{NAME}`
            )->end(

            )->tag( `DatePicker`
                )->a( n = `width`       v = `10rem`
                )->a( n = `placeholder` v = `From`
                )->a( n = `valueFormat` v = `yyyyMMdd`
                )->a( n = `value`       v = client->_bind( s_filter-date_from )
            )->tag( `DatePicker`
                )->a( n = `width`       v = `10rem`
                )->a( n = `placeholder` v = `To`
                )->a( n = `valueFormat` v = `yyyyMMdd`
                )->a( n = `value`       v = client->_bind( s_filter-date_to )
            )->tag( `Input`
                )->a( n = `width`       v = `10rem`
                )->a( n = `placeholder` v = `Key name`
                )->a( n = `value`       v = client->_bind( s_filter-key_name )
            )->tag( `Input`
                )->a( n = `width`       v = `12rem`
                )->a( n = `placeholder` v = `Key value, * for a pattern`
                )->a( n = `value`       v = client->_bind( s_filter-key_value )
                )->a( n = `submit`      v = client->_event( `FILTER` )
            )->tag( `Button`
                )->a( n = `text`  v = `Go`
                )->a( n = `type`  v = `Emphasized`
                )->a( n = `press` v = client->_event( `FILTER` ) ).

    page->ele( `SegmentedButton`
        )->a( n = `selectedKey`      v = client->_bind( s_filter-status )
        )->a( n = `items`            v = client->_bind( t_status )
        )->a( n = `selectionChange`  v = client->_event( `FILTER` )

        )->ele( `items`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = `{KEY}`
                )->a( n = `text` v = `{TEXT}` ).

    page->ele( `Table`
        )->a( n = `items`              v = client->_bind( t_row )
        )->a( n = `noDataText`         v = `No messages`
        )->a( n = `growing`            v = `false`
        )->a( n = `mode`               v = `MultiSelect`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `text`    v = `Process again`
                    )->a( n = `icon`    v = `sap-icon://refresh`
                    )->a( n = `tooltip` v = `Process the ticked failed messages again`
                    )->a( n = `press`   v = client->_event( `RESTART_MANY` )
            )->end(
        )->end(

        )->ele( `columns`
            )->ele( `Column`
                )->a( n = `width` v = `8rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Status`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Interface`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Partner`
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `11rem`

                )->tag( `Text`
                    )->a( n = `text` v = `Time`
            )->end(
            )->ele( `Column`
                )->tag( `Text`
                    )->a( n = `text` v = `Error`
            )->end(
        )->end(

        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`     v = `Navigation`
                )->a( n = `selected` v = `{SELECTED}`
                )->a( n = `press` v = client->_event( val = `SELECT` arg = `${ID}` )

                )->ele( `cells`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATUS}`
                        )->a( n = `state` v = `{STATUS_STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{INTERFACE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PARTNER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TIME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERROR}` ).

    page->tag( `Button`
        )->a( n = `text`    v = `More`
        )->a( n = `width`   v = `100%`
        )->a( n = `visible` v = client->_bind( more_visible )
        )->a( n = `press`   v = client->_event( `MORE` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_event.

    TRY.
        CASE client->get_event( ).
          WHEN `CONFIG`.
            DATA temp36 TYPE REF TO z2ui5_cl_ifm_app_cfg.
            CREATE OBJECT temp36 TYPE z2ui5_cl_ifm_app_cfg.
            client->nav_app_call( temp36 ).
          WHEN `FILTER`.
            search( ).
          WHEN `MORE`.
            more( ).
          WHEN `SELECT`.
            select( ).
          WHEN `RESTART_MANY`.
            restart_many( ).
        ENDCASE.
        DATA lx_error TYPE REF TO cx_root.
      CATCH cx_root INTO lx_error.
        client->message_box_display( text = lx_error->get_text( )
                                     type = `error` ).
    ENDTRY.

  ENDMETHOD.

  METHOD model_init.

    DATA temp37 TYPE z2ui5_if_ifm_types=>ty_t_interface.
    temp37 = z2ui5_cl_ifm=>get_interfaces( ).
    DATA temp25 LIKE LINE OF temp37.
    DATA lr_interface LIKE REF TO temp25.
    LOOP AT temp37 REFERENCE INTO lr_interface.
      DATA temp38 TYPE z2ui5_cl_ifm_app=>ty_s_interface.
      CLEAR temp38.
      temp38-name = lr_interface->name.
      temp38-description = lr_interface->description.
      INSERT temp38 INTO TABLE t_interface.
    ENDLOOP.
    search( ).

  ENDMETHOD.

  METHOD search.

    DATA ls_filter TYPE z2ui5_if_ifm_types=>ty_s_filter.
    ls_filter = filter( ).

    DATA lv_all TYPE i.
    lv_all = 0.
    CLEAR t_status.
    DATA temp39 TYPE z2ui5_if_ifm_types=>ty_t_count.
    temp39 = z2ui5_cl_ifm=>count( ls_filter ).
    DATA temp26 LIKE LINE OF temp39.
    DATA lr_count LIKE REF TO temp26.
    LOOP AT temp39 REFERENCE INTO lr_count.
      lv_all = lv_all + lr_count->count.
      DATA temp40 TYPE z2ui5_cl_ifm_app=>ty_s_status.
      CLEAR temp40.
      temp40-key = lr_count->status.
      temp40-text = |{ to_mixed( lr_count->status ) } ({ lr_count->count })|.
      INSERT temp40 INTO TABLE t_status.
    ENDLOOP.
    DATA temp41 TYPE z2ui5_cl_ifm_app=>ty_s_status.
    CLEAR temp41.
    temp41-key = ``.
    temp41-text = |All ({ lv_all })|.
    INSERT temp41 INTO t_status INDEX 1.

    ls_filter-max_rows = c_page_size.
    DATA lt_message TYPE z2ui5_if_ifm_types=>ty_t_message.
    lt_message = z2ui5_cl_ifm=>search( ls_filter ).
    t_row = rows_of_messages( lt_message ).
    DATA temp10 TYPE xsdboolean.
    temp10 = boolc( lines( lt_message ) = c_page_size ).
    more_visible = temp10.

  ENDMETHOD.

  METHOD more.

    DATA ls_filter TYPE z2ui5_if_ifm_types=>ty_s_filter.
    ls_filter = filter( ).
    ls_filter-max_rows = c_page_size.
    ls_filter-offset   = lines( t_row ).
    DATA lt_message TYPE z2ui5_if_ifm_types=>ty_t_message.
    lt_message = z2ui5_cl_ifm=>search( ls_filter ).
    INSERT LINES OF rows_of_messages( lt_message ) INTO TABLE t_row.
    DATA temp11 TYPE xsdboolean.
    temp11 = boolc( lines( lt_message ) = c_page_size ).
    more_visible = temp11.

  ENDMETHOD.

  METHOD select.

    client->nav_app_call( z2ui5_cl_ifm_app_msg=>factory( client->get_event_arg( ) ) ).

  ENDMETHOD.

  METHOD restart_many.

    DATA lt_id TYPE string_table.

    CLEAR s_restart.
    CLEAR t_failed.
    DATA temp42 LIKE LINE OF t_row.
    DATA lr_row LIKE REF TO temp42.
    LOOP AT t_row REFERENCE INTO lr_row WHERE selected = abap_true.
      IF lr_row->status = z2ui5_if_ifm_types=>cs_status-failed.
        INSERT lr_row->id INTO TABLE lt_id.
      ELSE.
        s_restart-skipped = s_restart-skipped + 1.
      ENDIF.
    ENDLOOP.
    IF lt_id IS INITIAL.
      client->message_toast_display( `Tick the failed messages to process again` ).
      RETURN.
    ENDIF.

    DATA temp43 TYPE z2ui5_if_ifm_types=>ty_t_restart.
    temp43 = z2ui5_cl_ifm=>restart_many( lt_id ).
    DATA temp27 LIKE LINE OF temp43.
    DATA lr_result LIKE REF TO temp27.
    LOOP AT temp43 REFERENCE INTO lr_result.
      IF lr_result->processed = abap_true.
        s_restart-processed = s_restart-processed + 1.
      ELSE.
        s_restart-failed = s_restart-failed + 1.
        READ TABLE t_row REFERENCE INTO lr_row WITH KEY id = lr_result->id.
        DATA temp44 TYPE z2ui5_cl_ifm_app=>ty_s_failed.
        CLEAR temp44.
        temp44-id = lr_result->id.
        DATA temp28 TYPE z2ui5_cl_ifm_app=>ty_s_failed-interface.
        IF sy-subrc = 0.
          temp28 = lr_row->interface.
        ELSE.
          CLEAR temp28.
        ENDIF.
        temp44-interface = temp28.
        temp44-error = lr_result->error.
        INSERT temp44 INTO TABLE t_failed.
      ENDIF.
    ENDLOOP.

    " the rows show the new status; the filter stays, the ticks go
    search( ).
    popup_restart( ).

  ENDMETHOD.

  METHOD popup_restart.

    DATA popup TYPE REF TO z2ui5_cl_ui5_view_builder.
    popup = z2ui5_cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    DATA dialog TYPE REF TO z2ui5_cl_ui5_view_builder.
    dialog = popup->ele( `Dialog`
        )->a( n = `title`        v = `Process again`
        )->a( n = `contentWidth` v = `32rem` ).

    dialog->ele( `VBox`
        )->a( n = `class` v = `sapUiSmallMargin`

        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Processed`
            )->a( n = `text`  v = client->_bind( s_restart-processed )
            )->a( n = `state` v = `Success`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Failed again`
            )->a( n = `text`  v = client->_bind( s_restart-failed )
            )->a( n = `state` v = `Error`
        )->tag( `ObjectStatus`
            )->a( n = `title` v = `Not failed, skipped`
            )->a( n = `text`  v = client->_bind( s_restart-skipped ) ).

    dialog->ele( `List`
        )->a( n = `items`      v = client->_bind( t_failed )
        )->a( n = `noDataText` v = `None failed again`

        )->ele( `items`
            )->tag( `StandardListItem`
                )->a( n = `title`       v = `{ERROR}`
                )->a( n = `description` v = `{INTERFACE} {ID}` ).

    dialog->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->follow_up_action( z2ui5_if_client=>cs_event-popup_close ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.


  METHOD filter.

    CLEAR result.
    result-interface = s_filter-interface.
    result-status = s_filter-status.
    result-key_name = s_filter-key_name.
    result-key_value = s_filter-key_value.
    result-from = timestamp_of_date( date = s_filter-date_from
time = '000000' ).
    result-to = timestamp_of_date( date = s_filter-date_to
time = '235959' ).

  ENDMETHOD.

  METHOD timestamp_of_date.

    IF date IS INITIAL.
      RETURN.
    ENDIF.
    IF z2ui5_cl_ifm_context=>check_is_date_valid( val    = date
                                                  format = `YYYYMMDD` ) = abap_false.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |{ date } is no date|.
    ENDIF.
    DATA lv_date TYPE d.
    lv_date = z2ui5_cl_ifm_context=>conv_string_to_date( val    = date
                                                               format = `YYYYMMDD` ).
    result = z2ui5_cl_ifm_context=>time_get_stampl_by_date_time( date = lv_date
                                                                 time = time ).

  ENDMETHOD.

  METHOD rows_of_messages.

    DATA lv_zone TYPE string.
    lv_zone = z2ui5_cl_ifm_context=>time_get_user_timezone( ).
    DATA temp45 LIKE LINE OF messages.
    DATA lr_message LIKE REF TO temp45.
    LOOP AT messages REFERENCE INTO lr_message.
      DATA temp46 TYPE z2ui5_cl_ifm_app=>ty_s_row.
      CLEAR temp46.
      temp46-id = lr_message->id.
      temp46-status = lr_message->status.
      DATA temp29 TYPE z2ui5_cl_ifm_app=>ty_s_row-status_state.
      CASE lr_message->status.
        WHEN z2ui5_if_ifm_types=>cs_status-processed.
          temp29 = `Success`.
        WHEN z2ui5_if_ifm_types=>cs_status-failed.
          temp29 = `Error`.
        WHEN OTHERS.
          temp29 = `Information`.
      ENDCASE.
      temp46-status_state = temp29.
      DATA temp30 TYPE z2ui5_cl_ifm_app=>ty_s_row-interface.
      IF lr_message->source = `IDOC`.
        temp30 = |IDoc: { lr_message->interface }|.
      ELSE.
        temp30 = lr_message->interface.
      ENDIF.
      temp46-interface = temp30.
      temp46-partner = lr_message->partner.
      DATA temp31 TYPE timestampl.
      temp31 = lr_message->timestamp.
      temp46-time = z2ui5_cl_ifm_context=>time_get_text_by_stampl( val = temp31 time_zone = lv_zone ).
      temp46-error = lr_message->error.
      INSERT temp46 INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
