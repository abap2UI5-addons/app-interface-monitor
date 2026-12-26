CLASS z2ui5_cl_ifm_context DEFINITION
  PUBLIC
  CREATE PUBLIC.

  PUBLIC SECTION.

    " abap-util - a wrapper around the SAP environment for ABAP Cloud & Standard ABAP
    " origin: https://github.com/abap-util/technical-api
    " license: MIT.

    CONSTANTS:
      BEGIN OF cs_ui5_msg_type,
        e TYPE string VALUE `Error` ##NO_TEXT,
        s TYPE string VALUE `Success` ##NO_TEXT,
        w TYPE string VALUE `Warning` ##NO_TEXT,
        i TYPE string VALUE `Information` ##NO_TEXT,
      END OF cs_ui5_msg_type.

    " Environment-abstracted character/format constants. Callers must read
    " these from this class instead of referencing cl_abap_char_utilities /
    " cl_abap_format directly, so the dependency on those SAP standard classes
    " lives in exactly one place (this class' class_constructor) and can be
    " ported once for non-ABAP runtimes (e.g. transpiled JS).
    CLASS-DATA cv_char_util_newline        TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_char_util_cr_lf          TYPE c LENGTH 2 READ-ONLY.
    CLASS-DATA cv_char_util_horizontal_tab TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_char_util_charsize       TYPE i          READ-ONLY.
    CLASS-DATA cv_format_e_xml_attr             TYPE i          READ-ONLY.

    " RTTI type-kind / kind / visibility constants, so callers can branch on
    " stored type_kind/kind fields without referencing cl_abap_typedescr /
    " cl_abap_objectdescr directly.
    CLASS-DATA cv_typedescr_typekind_table   TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_dref    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_oref    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_struct1 TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_struct2 TYPE c LENGTH 1 READ-ONLY.

    " the three elementary kinds whose JSON form is not their ABAP form
    " (ISO date/time strings, ISO timestamps) - what a caller converting a
    " scalar between the two representations has to branch on
    CLASS-DATA cv_typedescr_typekind_date    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_time    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_packed  TYPE c LENGTH 1 READ-ONLY.

    " a float, which a JSON writer never quotes (it IS a double, see
    " rtti_check_wide_number)
    CLASS-DATA cv_typedescr_typekind_float   TYPE c LENGTH 1 READ-ONLY.

    " the elementary kinds a caller has to tell apart to write a value into
    " a file and to read it back (the XLSX reader and writer): text, a
    " NUMC with its leading zeros, bytes
    CLASS-DATA cv_typedescr_typekind_char    TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_num     TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_string  TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_hex     TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_typekind_xstring TYPE c LENGTH 1 READ-ONLY.

    CLASS-DATA cv_typedescr_kind_struct      TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_kind_elem        TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_typedescr_kind_ref         TYPE c LENGTH 1 READ-ONLY.
    CLASS-DATA cv_objectdescr_public         TYPE c LENGTH 1 READ-ONLY.

    "! Fills the class data with the constants of cl_abap_char_utilities,
    "! cl_abap_typedescr and the other SAP classes the methods read
    CLASS-METHODS class_constructor.

    " Wraps the ABAP `ROLLBACK WORK` statement so the dependency on the
    " database transaction control lives in one place and can be ported once
    " for non-ABAP runtimes (e.g. transpiled JS).
    "! Rolls back the database changes of the current LUW (ROLLBACK WORK)
    CLASS-METHODS db_rollback.

    TYPES:
      BEGIN OF ty_s_name_value,
        n TYPE string,
        v TYPE string,
      END OF ty_s_name_value.
    TYPES ty_t_name_value TYPE STANDARD TABLE OF ty_s_name_value WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_token,
        key      TYPE string,
        text     TYPE string,
        visible  TYPE abap_bool,
        selkz    TYPE abap_bool,
        editable TYPE abap_bool,
      END OF ty_s_token.
    TYPES ty_t_token TYPE STANDARD TABLE OF ty_s_token WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_range,
        sign   TYPE c LENGTH 1,
        option TYPE c LENGTH 2,
        low    TYPE string,
        high   TYPE string,
      END OF ty_s_range.
    TYPES ty_t_range TYPE STANDARD TABLE OF ty_s_range WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_filter_multi,
        name            TYPE string,
        t_range         TYPE ty_t_range,
        t_token         TYPE ty_t_token,
        t_token_added   TYPE ty_t_token,
        t_token_removed TYPE ty_t_token,
      END OF ty_s_filter_multi.
    TYPES ty_t_filter_multi TYPE STANDARD TABLE OF ty_s_filter_multi WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_msg,
        text       TYPE string,
        id         TYPE string,
        no         TYPE string,
        type       TYPE string,
        v1         TYPE string,
        v2         TYPE string,
        v3         TYPE string,
        v4         TYPE string,
        timestampl TYPE timestampl,
        t_meta     TYPE ty_t_name_value,
      END OF ty_s_msg,
      ty_t_msg TYPE STANDARD TABLE OF ty_s_msg WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_msg_box,
        text    TYPE string,
        type    TYPE string,
        title   TYPE string,
        details TYPE string,
        skip    TYPE abap_bool,
      END OF ty_s_msg_box.

    "! Maps a SAP message type (E, A, X, W, S, I) to the UI5 message type
    "! @parameter val    | the SAP message type, upper or lower case, blanks around it ignored
    "! @parameter result | the UI5 type: Error for E, A and X, Warning for W, Success for S, Information for I and for anything else
    CLASS-METHODS ui5_get_msg_type
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Renders messages of any kind as type, title and text of a message box; skip if none is a message.
    "! Type and title come from the most severe message. One message is
    "! the text; several give the headline `N Messages found:` as text
    "! and an HTML list of all texts as details. A plain text counts as
    "! one message of type information. Messages without a text are
    "! dropped.
    "! @parameter val    | any data msg_get_t reads: an exception, a message structure or table, a log object, a plain text
    "! @parameter result | type error, warning, success or information, title the same capitalized; with skip = abap_true all other fields are empty
    CLASS-METHODS ui5_msg_box_format
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_s_msg_box.

    "! Everything a message box can be built from that is NOT a message.
    "! ui5_msg_box_format( ) is asked first and answers `skip` when nothing
    "! it was handed is a message - this is what runs then, so that a box
    "! the caller asked for always has something to show: a character value
    "! (its own text, markup moved into the details), a number, a table, a
    "! nested structure or tree, an object, a data reference. `text` gets a
    "! one-line headline, `details` the data itself rendered as HTML.
    "! Complex data that is initial answers `skip` - a call over an empty
    "! table stays as silent as it is over an empty message table.
    "! A character value never answers skip, not even an empty one - text
    "! is then empty. type and title are left to the caller.
    "! @parameter val    | any data: a text, a number, a structure, a table, an object or a data reference
    "! @parameter result | text and details filled, type and title always empty; skip = abap_true when there is nothing to show
    CLASS-METHODS ui5_data_box_format
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_s_msg_box.

    "! Reads the messages out of any data (exception, BAPIRET, SYMSG, BAL, T100, tables of them) as one table.
    "! A plain text becomes one message with that text and no type. A
    "! filled structure always gives one row, also when it has no message
    "! component - its text is then empty. A table of structures without
    "! any message component gives no row at all: its rows are data, not
    "! messages, and none of them is read. A message with class and
    "! number but no text gets its text from the message class.
    "! @parameter val    | an exception, a message structure (BAPIRET2, SYMSG, ...), a table of them, a log object or a plain text
    "! @parameter val2   | fallback, read only when val gives no message - e.g. a default text
    "! @parameter result | one row per message; empty for initial data, numbers, data references, object references that are not bound and a table whose rows have no message component
    CLASS-METHODS msg_get_t
      IMPORTING
        !val          TYPE any
        !val2         TYPE any OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    "! Is the data object behind the reference a STANDARD table - false for
    "! a sorted or hashed table, for anything that is no table, and for a
    "! reference RTTI cannot describe.
    "! Never raises.
    "! @parameter val    | the data reference; an unbound one answers abap_false
    "! @parameter result | abap_true only for a standard table; abap_false in every other case
    CLASS-METHODS rtti_check_table_standard
      IMPORTING
        val           TYPE REF TO data
      RETURNING
        VALUE(result) TYPE abap_bool.

    " one component of a flat structure, with the one fact a JSON writer
    " decides by: json_kind is B for a boolean (abap_bool and its DDIC
    " twins, by type name - as ajson tells them apart), N for a number
    " (every numeric kind but a wide one), P for a WIDE number - one that
    " can carry more digits than a double keeps (rtti_check_wide_number) -
    " which ajson writes as a number like N, and a writer whose reader
    " parses into doubles quotes when its text needs the digits, S for a
    " string (character, numeric text, string
    " and binary - all of which |{ }| renders as ajson does), D for a date
    " and T for a time (which ajson writes as ISO text, YYYY-MM-DD and
    " HH:MM:SS, and empty when initial), U for a packed field TYPED
    " timestamp and L for one typed timestampl (by type name as well -
    " ajson writes both as an ISO instant in UTC, time_get_iso_by_stamp
    " and time_get_iso_by_stampl), and empty for a kind no such writer
    " should take on - utclong and an enumeration
    TYPES:
      BEGIN OF ty_s_flat_comp,
        name      TYPE string,
        json_kind TYPE c LENGTH 1,
      END OF ty_s_flat_comp.
    TYPES ty_t_flat_comp TYPE STANDARD TABLE OF ty_s_flat_comp WITH DEFAULT KEY.

    "! The components of the FLAT structure behind a data reference - the
    "! structure itself, or the line of the table it points to -
    "! each with its json_kind (see the type). The components of an include
    "! are listed in its place, under the names the structure addresses
    "! them by (a RENAMING WITH SUFFIX applied, an include of an include
    "! resolved): the included view of the structure, which is what ajson
    "! walks. A table of any kind is asked for its row type - standard,
    "! sorted or hashed; the answer does not say which (see
    "! rtti_check_table_standard). Empty when the reference points to
    "! anything else (a scalar, a table of scalars), when any component - an
    "! included one too - is no elementary one (a nested structure, a
    "! table, a reference), or when a component has no json_kind - so a
    "! caller that gets rows can write every cell of every row as a scalar,
    "! and one that gets none takes the general road.
    "! Never raises.
    "! @parameter val    | a data reference to a structure or to a table of structures of any table kind; an unbound one gives an empty result
    "! @parameter result | one row per component in the order of the structure: its name and its json_kind - B, N, P, S, D, T, U or L
    CLASS-METHODS rtti_get_flat_components
      IMPORTING
        val           TYPE REF TO data
      RETURNING
        VALUE(result) TYPE ty_t_flat_comp.

    "! Components of a structure with its includes resolved - the included
    "! view of the structure (cl_abap_structdescr->get_included_view), which
    "! is what rtti_get_flat_components and ajson read: every component
    "! under the name the structure addresses it by, the RENAMING suffix of
    "! an include added, an include of an include resolved.
    "! Raises when the type is no structure.
    "! @parameter type   | the description of a structure - of the include (the type of a component whose as_include is abap_true) or of the structure that has includes
    "! @parameter result | one row per component, name and type; no row is an include (as_include and suffix are initial)
    CLASS-METHODS rtti_get_t_attri_by_include
      IMPORTING
        !type         TYPE REF TO cl_abap_datadescr
      RETURNING
        VALUE(result) TYPE abap_component_tab.

    "! Dereferences a reference to a data reference; initial if it is not bound
    "! @parameter val    | a data reference that points to another data reference
    "! @parameter result | the data reference val points to - a reference, not a copy of a value; initial when val is not bound
    CLASS-METHODS unassign_data
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! Renders a filter as the WHERE clause of a dynamic SELECT.
    "! Never raises: an entry without a range, without a name or with a
    "! name of other characters than letters, digits, _ and / is left
    "! out, and so is a range line with an unknown option. An empty
    "! option counts as EQ, option and sign are read in any case. Quotes
    "! in the values are doubled; an excluding line is written as its
    "! negation and joined with AND.
    "! @parameter val       | the filter; only name and t_range of an entry are read, the tokens are not
    "! @parameter with_null | abap_true: an including row EQ with an empty value also selects NULL - ( A = '' OR A IS NULL ), for a column a join or a later added field left without value
    "! @parameter result    | the conditions without the word WHERE, e.g. ( A = '1' OR A = '2' ) AND ( B LIKE 'X%' ESCAPE '#' ); empty when no entry has a range
    CLASS-METHODS filter_get_sql_where
      IMPORTING
        val           TYPE ty_t_filter_multi
        with_null     TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    "! Class name of an object reference.
    "! Never raises.
    "! @parameter val    | the object reference; an unbound one gives an empty name
    "! @parameter result | the class name without the CLASS= prefix of the absolute name
    CLASS-METHODS rtti_get_classname_by_ref
      IMPORTING
        val           TYPE REF TO object
      RETURNING
        VALUE(result) TYPE string.

    "! Raises z2ui5_cx_ifm_error with the given text
    "! @parameter v | the text of the exception; default CX_SY_SUBRC
    CLASS-METHODS x_raise
      IMPORTING
        v TYPE clike DEFAULT `CX_SY_SUBRC`.

    "! Removes leading and trailing blanks and tabs and converts to upper case
    "! @parameter val    | the text; blanks and tabs at both ends are removed, a line break stays
    "! @parameter result | the trimmed text in upper case; empty for a text of blanks and tabs only
    CLASS-METHODS c_trim_upper
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Current UTC timestamp, long form
    "! @parameter result | the current moment in UTC, as YYYYMMDDhhmmss with seven decimals
    CLASS-METHODS time_get_timestampl
      RETURNING
        VALUE(result) TYPE timestampl.

    "! The current time stamp in whole seconds, as GET TIME STAMP fills a
    "! TIMESTAMP: truncated. time_get_timestampl assigned to a TIMESTAMP
    "! field rounds instead, and can land a second in the future.
    "! @parameter result | the current moment in UTC, as YYYYMMDDhhmmss
    CLASS-METHODS time_get_timestamp
      RETURNING
        VALUE(result) TYPE timestamp.

    "! Removes leading and trailing blanks and tabs - line breaks stay
    "! @parameter val    | the text, or any value that converts to a string; a string keeps its trailing blanks until here
    "! @parameter result | val without the blanks and tabs at both ends; the ones inside stay, a line break stays too
    CLASS-METHODS c_trim
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! All attributes of an object, public or not, with their type descriptions.
    "! Raises for a reference that is not bound.
    "! @parameter val    | a bound object reference
    "! @parameter result | the attributes table of the class description as RTTI holds it, not filtered by visibility here
    CLASS-METHODS rtti_get_t_attri_by_oref
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_attrdescr_tab.

    "! Components of a structure, a table line or a reference to one, includes resolved.
    "! Raises for a reference that is not bound, for includes nested
    "! more than 16 levels deep and for a value that is no structure and
    "! no table of structures - an elementary value, a table of them.
    "! The result is cached per type.
    "! @parameter val    | a structure, an internal table with a structured line, or a bound data reference to one of the two
    "! @parameter result | the components, each include replaced by its components with the RENAMING suffix added to the names
    CLASS-METHODS rtti_get_t_attri_by_any
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE cl_abap_structdescr=>component_table.

    "! The type of the name - raises z2ui5_cx_ifm_error where there is
    "! none, where describe_by_name ends the program
    "! @parameter val    | the name of the type, upper or lower case
    "! @parameter result | the type description, always bound
    CLASS-METHODS rtti_describe_by_name
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO cl_abap_typedescr.

    "! True if a class of that name exists and can be loaded.
    "! Never raises. The answer is cached per name, so a class created
    "! after a negative answer stays abap_false in the same session.
    "! @parameter val    | the name of the class, upper or lower case
    "! @parameter result | abap_false for an unknown name and for the name of another type - an interface, a table, a structure, a data element
    CLASS-METHODS rtti_check_class_exists
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Creates an internal table with the line type of a data type given by name.
    "! Does not raise for an unknown name: the reference is unbound then,
    "! as for a name that is no data type.
    "! @parameter val    | the name of a data type - a table, a structure, a data element - upper or lower case
    "! @parameter result | a reference to the new, empty table; unbound for an unknown name and for the name of a class or an interface
    CLASS-METHODS rtti_create_tab_by_name
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO data.

    "! Whether a type of that name exists - a DDIC object, a class, an
    "! interface. Never raises.
    "! @parameter val    | the name of the type, upper or lower case; initial answers abap_false
    "! @parameter result | abap_false for an initial and for an unknown name
    CLASS-METHODS rtti_check_type_exists
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Type kind of a data object (cl_abap_typedescr=>typekind_*)
    "! @parameter val    | any data object; only its type is looked at, a reference is not followed
    "! @parameter result | the type kind as cl_abap_datadescr - get_data_type_kind gives it for val
    CLASS-METHODS rtti_get_type_kind
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! A time stamp as readable ISO text: `2026-11-23 14:05:09`, the fraction
    "! only when it is not zero (`2026-11-23 14:05:09,1234567`).
    "! Raises for a time_zone of more than six characters, which is no
    "! SAP time zone key (TTZZ) - an IANA name like Europe/Berlin - and
    "! for a key the system does not know.
    "! @parameter val       | the time stamp - a short TIMESTAMP is passed as CONV timestampl( )
    "! @parameter time_zone | the zone to show it in; empty: UTC, as stored
    "! @parameter result    | the text
    CLASS-METHODS time_get_text_by_stampl
      IMPORTING
        val           TYPE timestampl
        time_zone     TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! True if the data object is character-like
    "! @parameter val    | any data object; only its type is looked at
    "! @parameter result | abap_true for the type kinds c, string, n, d and t; abap_false for every other kind
    CLASS-METHODS rtti_check_clike
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! True if the text starts with the prefix
    "! @parameter val    | the text; a c field counts without its trailing blanks
    "! @parameter prefix | the beginning to compare, upper and lower case as written; an empty prefix gives abap_true
    "! @parameter result | abap_false also when val is shorter than prefix
    CLASS-METHODS c_starts_with
      IMPORTING
        val           TYPE clike
        prefix        TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! whether a type kind is a number: i, int1, int2, int8, p, f,
    "! decfloat16, decfloat34 - the one list the number checks share. int8
    "! by its value `8`, a constant lower releases do not have. Public for
    "! a caller that holds the type kind of a component, not its value
    "! @parameter val    | the type kind, as rtti_get_type_kind or the type_kind of a type description gives it
    "! @parameter result | abap_false for every other kind - numeric text (n) and the generic decfloat kind are no numbers here
    CLASS-METHODS rtti_check_typekind_number
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Builds a timestamp from a date and a time in the time zone of the user.
    "! Raises for a date or time that is no valid one and for a zone of
    "! the user the system does not know. time_stampl_from_tz takes the
    "! zone as a parameter.
    "! @parameter date   | the date as the user sees it: in SY-ZONLO, on ABAP Cloud in the time zone of the user
    "! @parameter time   | the time of day in the same zone
    "! @parameter result | the UTC time stamp of that moment; initial when date and time are both initial
    CLASS-METHODS time_get_stampl_by_date_time
      IMPORTING
        !date         TYPE d
        !time         TYPE t
      RETURNING
        VALUE(result) TYPE timestampl.

    "! Parses a date given as text in the format named (default YYYY-MM-DD).
    "! Never raises. The result is not checked for a date that exists:
    "! day 31 of month 02 comes back as it was written.
    "! @parameter val    | the date as text; with separators it is read part by part (5.3.2024), a time behind it is ignored
    "! @parameter format | the letters Y, M and D in upper case give the order and the lengths (YYYY, MM or M, DD or D - one letter reads one or two digits of a part); every other character is ignored
    "! @parameter result | initial when the text has fewer digits than the format or a part longer than the format allows, and for a format without a year of four digits, a month and a day
    CLASS-METHODS conv_string_to_date
      IMPORTING
        val           TYPE clike
        format        TYPE clike DEFAULT `YYYY-MM-DD`
      RETURNING
        VALUE(result) TYPE d.

    "! True if the text is a date of the calendar in the format named.
    "! Never raises: whatever cannot be read as a date in this format is
    "! abap_false.
    "! @parameter val    | the date as text; with separators a day or a month may have one digit (`5.3.2024`), digits in one run are as many as the format has letters
    "! @parameter format | the pattern of Y, M and D in upper case, e.g. `DD.MM.YYYY` or `YYYYMMDD`; any other character is a separator
    "! @parameter result | abap_false for a day or a month the calendar does not have (30 February), for the year 0 and for a text that is no date
    CLASS-METHODS check_is_date_valid
      IMPORTING
        val           TYPE clike
        format        TYPE clike DEFAULT `YYYY-MM-DD`
      RETURNING
        VALUE(result) TYPE abap_bool.

    TYPES:
      BEGIN OF ty_s_idoc,
        "! the IDoc number, 16 digits
        docnum           TYPE string,
        "! 03 passed to port, 12 dispatched, 51 application error,
        "! 53 posted, 64 ready for the application, ...
        status           TYPE string,
        "! 1 outbound, 2 inbound
        direction        TYPE string,
        message_type     TYPE string,
        basic_type       TYPE string,
        extension        TYPE string,
        sender_port      TYPE string,
        "! partner type of the sender: LS, KU, LI, ...
        sender_type      TYPE string,
        sender_partner   TYPE string,
        receiver_port    TYPE string,
        receiver_type    TYPE string,
        receiver_partner TYPE string,
        created_date     TYPE d,
        created_time     TYPE t,
        changed_date     TYPE d,
        changed_time     TYPE t,
      END OF ty_s_idoc.
    TYPES ty_t_idoc TYPE STANDARD TABLE OF ty_s_idoc WITH DEFAULT KEY.

    "! IDoc control records (table EDIDC, the list of WE02 / WE05), newest
    "! first. The ranges select as select-options do: t_docnum takes a
    "! number without its leading zeros, t_partner finds an IDoc by its
    "! sender or its receiver partner number; date_from / date_to limit the
    "! date the IDoc was created. max_rows 0 reads all. Read-only. Standard
    "! ABAP only.
    "! Raises on ABAP Cloud and when EDIDC cannot be read. A range row
    "! without an option counts as EQ.
    "! @parameter t_docnum       | select-option rows (sign, option, low, high) on the IDoc number; digits are padded to 16; empty selects all
    "! @parameter t_status       | select-option rows on the status, two digits - 51, 53, 64, ...; empty selects all
    "! @parameter t_direction    | select-option rows on the direction - 1 outbound, 2 inbound; empty selects all
    "! @parameter t_message_type | select-option rows on the message type (EDIDC-MESTYP); empty selects all
    "! @parameter t_basic_type   | select-option rows on the basic type (EDIDC-IDOCTP); empty selects all
    "! @parameter t_partner      | select-option rows on the partner number - sender (SNDPRN) or receiver (RCVPRN); empty selects all
    "! @parameter date_from      | the earliest creation date; initial: no lower limit
    "! @parameter date_to        | the latest creation date; initial: no upper limit
    "! @parameter max_rows       | at most this many rows, newest first; 0 reads all
    "! @parameter result         | one row per IDoc; empty when nothing matches
    CLASS-METHODS idoc_search
      IMPORTING
        t_docnum       TYPE ty_t_range OPTIONAL
        t_status       TYPE ty_t_range OPTIONAL
        t_direction    TYPE ty_t_range OPTIONAL
        t_message_type TYPE ty_t_range OPTIONAL
        t_basic_type   TYPE ty_t_range OPTIONAL
        t_partner      TYPE ty_t_range OPTIONAL
        date_from      TYPE d OPTIONAL
        date_to        TYPE d OPTIONAL
        max_rows       TYPE i DEFAULT 500
      RETURNING
        VALUE(result)  TYPE ty_t_idoc.

    TYPES:
      BEGIN OF ty_s_idoc_status,
        "! the number of the status record within its second
        counter     TYPE string,
        date        TYPE d,
        time        TYPE t,
        status      TYPE string,
        "! the description of the status in the logon language (TEDS2)
        status_text TYPE string,
        "! the message of the status record with its variables filled in
        text        TYPE string,
        "! message type: S, I, W, E, A
        msgtype     TYPE string,
        msgid       TYPE string,
        msgno       TYPE string,
        user        TYPE string,
        program     TYPE string,
        "! the number of the segment the status is about
        segment     TYPE string,
        "! the field of that segment
        field       TYPE string,
      END OF ty_s_idoc_status.
    TYPES ty_t_idoc_status TYPE STANDARD TABLE OF ty_s_idoc_status WITH DEFAULT KEY.

    "! The status records of an IDoc (table EDIDS), oldest first, each with
    "! the description of its status (TEDS2) and its message as a text: the
    "! T100 message of STAMID / STAMNO with STAPA1 to STAPA4, or for a
    "! record without a message id the text STATXT with its `&amp;`
    "! placeholders filled. docnum: with or without leading zeros. An IDoc
    "! that does not exist gives an empty table. Read-only. Standard ABAP
    "! only.
    "! Raises on ABAP Cloud and when EDIDS cannot be read. A status
    "! without a description in the logon language has an empty
    "! status_text.
    "! @parameter docnum | the IDoc number - digits are padded to 16 with leading zeros; initial gives an empty table
    "! @parameter result | one row per status record, oldest first; empty for an IDoc without status records
    CLASS-METHODS idoc_get_status
      IMPORTING
        docnum        TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_idoc_status.

    " ========== Lock Extensions ==========

    " ========== Number Range ==========

    " ========== Change Documents ==========

    " ========== Background Job ==========

    " ========== Email ==========

    TYPES:
      BEGIN OF ty_syst,
        index TYPE i,
        pagno TYPE i,
        tabix TYPE i,
        tfill TYPE i,
        tlopc TYPE i,
        tmaxl TYPE i,
        toccu TYPE i,
        ttabc TYPE i,
        tstis TYPE i,
        ttabi TYPE i,
        dbcnt TYPE i,
        fdpos TYPE i,
        colno TYPE i,
        linct TYPE i,
        linno TYPE i,
        linsz TYPE i,
        pagct TYPE i,
        macol TYPE i,
        marow TYPE i,
        tleng TYPE i,
        sfoff TYPE i,
        willi TYPE i,
        lilli TYPE i,
        subrc TYPE i,
        fleng TYPE i,
        cucol TYPE i,
        curow TYPE i,
        lsind TYPE i,
        listi TYPE i,
        stepl TYPE i,
        tpagi TYPE i,
        winx1 TYPE i,
        winy1 TYPE i,
        winx2 TYPE i,
        winy2 TYPE i,
        winco TYPE i,
        winro TYPE i,
        windi TYPE i,
        srows TYPE i,
        scols TYPE i,
        loopc TYPE i,
        folen TYPE i,
        fodec TYPE i,
        tzone TYPE i,
        dayst TYPE c LENGTH 1,
        ftype TYPE c LENGTH 1,
        appli TYPE x LENGTH 2,
        fdayw TYPE int1,
        ccurs TYPE p LENGTH 9 DECIMALS 0,
        ccurt TYPE p LENGTH 9 DECIMALS 0,
        debug TYPE c LENGTH 1,
        ctype TYPE c LENGTH 1,
        input TYPE c LENGTH 1,
        langu TYPE c LENGTH 1,
        modno TYPE i,
        batch TYPE c LENGTH 1,
        binpt TYPE c LENGTH 1,
        calld TYPE c LENGTH 1,
        dynnr TYPE c LENGTH 4,
        dyngr TYPE c LENGTH 4,
        newpa TYPE c LENGTH 1,
        pri40 TYPE c LENGTH 1,
        rstrt TYPE c LENGTH 1,
        wtitl TYPE c LENGTH 1,
        cpage TYPE i,
        dbnam TYPE c LENGTH 20,
        mandt TYPE c LENGTH 3,
        prefx TYPE c LENGTH 3,
        fmkey TYPE c LENGTH 3,
        pexpi TYPE n LENGTH 1,
        prini TYPE n LENGTH 1,
        primm TYPE c LENGTH 1,
        prrel TYPE c LENGTH 1,
        playo TYPE c LENGTH 5,
        prbig TYPE c LENGTH 1,
        playp TYPE c LENGTH 1,
        prnew TYPE c LENGTH 1,
        prlog TYPE c LENGTH 1,
        pdest TYPE c LENGTH 4,
        plist TYPE c LENGTH 12,
        pauth TYPE n LENGTH 2,
        prdsn TYPE c LENGTH 6,
        pnwpa TYPE c LENGTH 1,
        callr TYPE c LENGTH 8,
        repi2 TYPE c LENGTH 40,
        rtitl TYPE c LENGTH 70,
        prrec TYPE c LENGTH 12,
        prtxt TYPE c LENGTH 68,
        prabt TYPE c LENGTH 12,
        lpass TYPE c LENGTH 4,
        nrpag TYPE c LENGTH 1,
        paart TYPE c LENGTH 16,
        prcop TYPE n LENGTH 3,
        batzs TYPE c LENGTH 1,
        bspld TYPE c LENGTH 1,
        brep4 TYPE c LENGTH 4,
        batzo TYPE c LENGTH 1,
        batzd TYPE c LENGTH 1,
        batzw TYPE c LENGTH 1,
        batzm TYPE c LENGTH 1,
        ctabl TYPE c LENGTH 4,
        dbsys TYPE c LENGTH 10,
        dcsys TYPE c LENGTH 4,
        macdb TYPE c LENGTH 4,
        sysid TYPE c LENGTH 8,
        opsys TYPE c LENGTH 10,
        pfkey TYPE c LENGTH 20,
        saprl TYPE c LENGTH 4,
        tcode TYPE c LENGTH 20,
        ucomm TYPE c LENGTH 70,
        cfwae TYPE c LENGTH 5,
        chwae TYPE c LENGTH 5,
        spono TYPE n LENGTH 10,
        sponr TYPE n LENGTH 10,
        waers TYPE c LENGTH 5,
        cdate TYPE d,
        datum TYPE d,
        slset TYPE c LENGTH 14,
        subty TYPE x LENGTH 1,
        subcs TYPE c LENGTH 1,
        group TYPE c LENGTH 1,
        ffile TYPE c LENGTH 8,
        uzeit TYPE t,
        dsnam TYPE c LENGTH 8,
        tabid TYPE c LENGTH 8,
        tfdsn TYPE c LENGTH 8,
        uname TYPE c LENGTH 12,
        lstat TYPE c LENGTH 16,
        abcde TYPE c LENGTH 26,
        marky TYPE c LENGTH 1,
        sfnam TYPE c LENGTH 30,
        tname TYPE c LENGTH 30,
        msgli TYPE c LENGTH 60,
        title TYPE c LENGTH 70,
        entry TYPE c LENGTH 72,
        lisel TYPE c LENGTH 255,
        uline TYPE c LENGTH 255,
        xcode TYPE c LENGTH 70,
        cprog TYPE c LENGTH 40,
        xprog TYPE c LENGTH 40,
        xform TYPE c LENGTH 30,
        ldbpg TYPE c LENGTH 40,
        tvar0 TYPE c LENGTH 20,
        tvar1 TYPE c LENGTH 20,
        tvar2 TYPE c LENGTH 20,
        tvar3 TYPE c LENGTH 20,
        tvar4 TYPE c LENGTH 20,
        tvar5 TYPE c LENGTH 20,
        tvar6 TYPE c LENGTH 20,
        tvar7 TYPE c LENGTH 20,
        tvar8 TYPE c LENGTH 20,
        tvar9 TYPE c LENGTH 20,
        msgid TYPE c LENGTH 20,
        msgty TYPE c LENGTH 1,
        msgno TYPE n LENGTH 3,
        msgv1 TYPE c LENGTH 50,
        msgv2 TYPE c LENGTH 50,
        msgv3 TYPE c LENGTH 50,
        msgv4 TYPE c LENGTH 50,
        oncom TYPE c LENGTH 1,
        vline TYPE c LENGTH 1,
        winsl TYPE c LENGTH 79,
        staco TYPE i,
        staro TYPE i,
        datar TYPE c LENGTH 1,
        host  TYPE c LENGTH 32,
        locdb TYPE c LENGTH 1,
        locop TYPE c LENGTH 1,
        datlo TYPE d,
        timlo TYPE t,
        zonlo TYPE c LENGTH 6,
      END OF ty_syst.

    "! The system fields (sy) as a structure.
    "! Never raises.
    "! @parameter result | every field of sy that ty_syst has, copied by name - datum, uzeit, uname, mandt, langu, sysid, tcode, cprog, ...
    CLASS-METHODS context_get_sy
      RETURNING
        VALUE(result) TYPE ty_syst.

    "! True if the system is ABAP Cloud - decided once by whether the classic DDIC can be described.
    "! Never raises.
    "! @parameter result | abap_true on ABAP Cloud, abap_false on a system with the classic DDIC
    CLASS-METHODS check_abap_cloud
      RETURNING
        VALUE(result) TYPE abap_bool.

    " the system fields sy_get hands out, in the types SYST gives them
    TYPES:
      BEGIN OF ty_s_sy,
        datum TYPE d,
        uzeit TYPE t,
        uname TYPE c LENGTH 12,
        sysid TYPE c LENGTH 8,
        saprl TYPE c LENGTH 4,
      END OF ty_s_sy.

    " THE one place that reads a system field for its VALUE - date, time,
    " user, system id, release. Every other class asks here
    " (sy_get( )-uname), for two reasons: ABAP for Cloud Development reports
    " the old system fields on every statement that names one ("The old
    " variant of SY-DATUM should not be used ..."), so one reader is one
    " finding per field instead of one per use; and the day one of them
    " has to come from another API, it changes here and nowhere else.
    " Not meant: sy-subrc, sy-tabix and sy-index - those are the result of
    " the statement before them and have to be read where it stands
    "! Date, time, user, system id and release of the current session.
    "! Never raises.
    "! @parameter result | datum, uzeit, uname, sysid and saprl as sy has them at the call
    CLASS-METHODS sy_get
      RETURNING
        VALUE(result) TYPE ty_s_sy.

    "! Technical name of the current user.
    "! Raises when the name cannot be read on ABAP Cloud.
    "! @parameter result | the user name as in sy-uname; on ABAP Cloud the technical name CL_ABAP_CONTEXT_INFO answers
    CLASS-METHODS context_get_user_tech
      RETURNING
        VALUE(result) TYPE string.

    "! Creates a UUID, 32 characters (cl_system_uuid, then GUID_CREATE).
    "! Raises when neither CL_SYSTEM_UUID nor GUID_CREATE gives a UUID.
    "! @parameter result | the UUID as 32 characters without hyphens
    CLASS-METHODS uuid_get_c32
      RETURNING
        VALUE(result) TYPE string.

    " abap_true for values that can be rendered into a text without a
    " conversion dump - the elementary types. Anything structured (struct,
    " table, reference) must be excluded before a generic `|{ val }|`.
    "! True if the value can go into a string template - character-like, hex or numeric.
    "! Never raises.
    "! @parameter val    | any data object; only its type is looked at, not its content
    "! @parameter result | abap_true for c, n, d, t, string, x and the numeric types; abap_false for xstring, structures, tables and references
    CLASS-METHODS rtti_check_printable
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    " The source-code position an exception was raised at, as
    " `<program> / <include> / line <n>`; empty when the runtime supplies
    " none. Wraps cx_root->get_source_position so the dependency on the SAP
    " standard exception API stays inside this class. This is what identifies
    " the failing method for exceptions that carry no text of their own -
    " a CX_SY_MOVE_CAST_ERROR only says which types did not match, the
    " position says where.
    "! Program, include and line where an exception was raised.
    "! Never raises: the result is empty for a reference that is not
    "! bound, when the runtime supplies no position and in the transpiled
    "! runtime (sy-saprl OPEN).
    "! @parameter val    | the exception; a reference that is not bound gives an empty result
    "! @parameter result | program / include / line n - the include only when it differs from the program; empty when no position is known
    CLASS-METHODS error_get_source_position
      IMPORTING
        val           TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE string.

    " Every public, non-static, non-constant attribute of an exception that
    " has a printable value - the class-specific payload the text alone does
    " not carry (source/target type of a cast error, the offending value of a
    " conversion error, DB object of an SQL error, ...). The general cx_root
    " attributes (PREVIOUS, TEXTID, IS_RESUMABLE, KERNEL_ERRID) are skipped -
    " the caller renders them itself or they carry no information.
    "! Public attributes of an exception object as name / value rows.
    "! Lists only instance attributes with a non-initial character-like,
    "! numeric or hex value; PREVIOUS, TEXTID, IS_RESUMABLE and
    "! KERNEL_ERRID are left out. Never raises: the result is empty for a
    "! reference that is not bound and for a class that cannot be
    "! described.
    "! @parameter val    | the exception; a reference that is not bound gives an empty result
    "! @parameter result | n the attribute name, v its value as trimmed text; empty when no attribute has a value
    CLASS-METHODS error_get_attributes
      IMPORTING
        val           TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    "! The rank of a message type, the worse the higher: E, A and X 4, W 3,
    "! S 2, I 1, anything else 0
    "! @parameter val    | the message type, upper or lower case, blanks around it ignored
    "! @parameter result | the rank, 0 to 4; 0 also for an empty value
    CLASS-METHODS msg_get_type_rank
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    "! Sets one message component (id, no, type, text, v1..4, ...) by its name in a ty_s_msg message.
    "! Also maps ARBGB, TXTNR, NO, M_SEVERITY and TIME_STMP. Never
    "! raises: a TIME_STMP value that is no number leaves the timestamp
    "! empty.
    "! @parameter name   | the component name in upper case: ID, MSGID, NUMBER, MSGNO, TYPE, MSGTY, MESSAGE, TEXT, MESSAGE_V1, MSGV1, V1 and the like
    "! @parameter val    | the value of that component; a table, a structure or a reference is ignored
    "! @parameter msg    | the message built so far; it comes back with the one component set
    "! @parameter result | msg with the component set; msg unchanged for a name that is no message component
    CLASS-METHODS msg_map
      IMPORTING
        name          TYPE clike
        val           TYPE data
        msg           TYPE ty_s_msg
      RETURNING
        VALUE(result) TYPE ty_s_msg.

    " ========== Enqueue/Dequeue Locks ==========

    TYPES:
      BEGIN OF ty_s_lock_param,
        name  TYPE c LENGTH 30,
        value TYPE string,
      END OF ty_s_lock_param.
    TYPES ty_t_lock_param TYPE STANDARD TABLE OF ty_s_lock_param WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_lock,
        lock_object TYPE string,
        argument    TYPE string,
        user        TYPE string,
        mode        TYPE string,
        client      TYPE string,
        date        TYPE d,
        time        TYPE t,
        owner       TYPE string,
        owner_vb    TYPE string,
      END OF ty_s_lock.
    TYPES ty_t_lock TYPE STANDARD TABLE OF ty_s_lock WITH DEFAULT KEY.

    " calls a lock module by name: result = it succeeded. subrc: 0, 1 for
    " FOREIGN_LOCK of an ENQUEUE_ module, 4 for any other exception it
    " raised, 99 when the call itself failed (no such module, a parameter
    " it does not have). Each value is typed like the module's parameter
    " (a STRING for a VBAK-VBELN parameter is a CALL_FUNCTION_CONFLICT_TYPE).
    " ABAP Cloud: the lock object behind the name through
    " CL_ABAP_LOCK_OBJECT_FACTORY, ENQUEUE or DEQUEUE with the values as
    " parameters - CX_ABAP_FOREIGN_LOCK is subrc 1
    " owner: the user holding the lock where subrc is 1 - the first message
    " variable of the kernel, on ABAP Cloud the USER_NAME of the exception;
    " empty for every other outcome
    "! Calls an ENQUEUE_ / DEQUEUE_ module by name with its parameters; subrc, message and the lock owner come back.
    "! Never raises: every failure comes back in subrc and message. The
    "! name is not checked - on-premise any function module of that name
    "! is called, so a name from outside goes through lock_check_function
    "! first. A value is converted to the type of the parameter of the
    "! module.
    "! @parameter val     | the name of the ENQUEUE_ or DEQUEUE_ module, upper or lower case, with its namespace where it has one
    "! @parameter t_param | the parameters of the module by name and value: the key fields, also MODE_table, _SCOPE, _WAIT; names in any case
    "! @parameter subrc   | 0 done, 1 another user holds the lock, 4 another exception of the module, 99 the call itself failed
    "! @parameter result  | abap_true when subrc is 0
    "! @parameter message | empty on success; else the module name and the reason - locked by the user, the message of the module or the exception
    "! @parameter owner   | the user holding the lock when subrc is 1; empty for every other outcome
    CLASS-METHODS lock_call_function
      IMPORTING
        val     TYPE clike
        t_param TYPE ty_t_lock_param OPTIONAL
      EXPORTING
        subrc   TYPE i
        result  TYPE abap_bool
        message TYPE string
        owner   TYPE string.

    "! abap_true when val names the ENQUEUE_ or DEQUEUE_ module of an active
    "! lock object (DD25L, aggregate type E) - namespaced names included
    "! (`/ABC/ENQUEUE_EZOBJ`). A caller that takes the name from a request
    "! checks it here before it calls the module. ABAP Cloud: the lock
    "! object API knows the object.
    "! Never raises.
    "! @parameter val    | the name of the module, upper or lower case; the lock object behind the prefix has at most 16 characters
    "! @parameter result | abap_false also for an empty name, another prefix, a character other than A-Z, 0-9, _ and /, or a failed read
    CLASS-METHODS lock_check_function
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The user holding the lock of the ENQUEUE_ module val for the values
    "! in t_param. The lock argument is matched from its start, each value
    "! at its key field's width (a key that is not given matches any
    "! value); where the module's interface cannot be read, the values are
    "! looked for anywhere in the argument, as before.
    "! Never raises. On-premise the lock entries of the current client
    "! are read and the first match answers; MANDT is the current client
    "! unless given. On ABAP Cloud the lock is set to find out and
    "! released again - the owner is the user the failed enqueue names.
    "! @parameter val     | the name of the ENQUEUE_ module, upper or lower case
    "! @parameter t_param | the key fields by name and value; names in any case
    "! @parameter result  | the user name; empty when no lock entry matches or the lock entries cannot be read
    CLASS-METHODS lock_get_owner
      IMPORTING
        val           TYPE clike
        t_param       TYPE ty_t_lock_param OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! Name of the DEQUEUE_ module that belongs to an ENQUEUE_ module.
    "! Never raises. A replacement in the text only - whether the module
    "! exists is not checked.
    "! @parameter val    | the name of the ENQUEUE_ module, upper or lower case
    "! @parameter result | the name in upper case with its first ENQUEUE_ replaced by DEQUEUE_; a name without it comes back as it is
    CLASS-METHODS lock_get_dequeue_by_enqueue
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Lock entries by locked table, user and client (SM12).
    "! Standard ABAP only. Raises on ABAP Cloud and when ENQUEUE_READ
    "! fails or cannot be called.
    "! @parameter lock_object | the locked table (SEQG3-GNAME) rather than the name of the lock object, upper or lower case; initial: no restriction
    "! @parameter user        | the user holding the lock, upper or lower case; initial: no restriction
    "! @parameter client      | the client, three digits; initial: the current client
    "! @parameter result      | one row per lock entry - lock_object is the locked table, argument the lock argument; empty when there is none
    CLASS-METHODS lock_read
      IMPORTING
        lock_object   TYPE clike OPTIONAL
        !user         TYPE clike OPTIONAL
        client        TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_lock.

    "! Releases a lock with the DEQUEUE_ module.
    "! Never raises.
    "! @parameter val     | the name of the ENQUEUE_ module - it is turned into DEQUEUE_ - or the DEQUEUE_ module itself, upper or lower case
    "! @parameter t_param | the parameters of the DEQUEUE_ module by name and value - the key fields the lock was set with
    "! @parameter result  | abap_true when the module ran without an exception; abap_false when the call failed
    CLASS-METHODS lock_delete
      IMPORTING
        val           TYPE clike
        t_param       TYPE ty_t_lock_param OPTIONAL
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! AUTHORITY-CHECK of one field and the activity. activity initial
    "! checks the field alone - for an object without ACTVT (S_ADMI_FCD,
    "! S_TCODE), where naming ACTVT would always fail.
    "! Never raises: an object or a field that does not exist answers
    "! abap_false like a missing authorization.
    "! @parameter object   | the authorization object, passed as given - not converted to upper case; cut at 10 characters
    "! @parameter field    | the field of the object to check, passed as given; cut at 10 characters
    "! @parameter value    | the value the user needs for the field; cut at 40 characters
    "! @parameter activity | the value for ACTVT, two characters (default 03); initial leaves ACTVT out of the check
    "! @parameter result   | abap_true when the check of the current user ends with sy-subrc 0; abap_false for every other outcome
    CLASS-METHODS auth_check
      IMPORTING
        object        TYPE clike
        field         TYPE clike
        !value        TYPE clike
        activity      TYPE clike DEFAULT '03'
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The text of a message with its variables. langu: the language of
    "! the text on-premise (read from T100); on ABAP Cloud the text is the
    "! one of the logon language whatever langu says. A message that has
    "! no text comes back as `ID NO: v1 v2 v3 v4`.
    "! Never raises: a text that does not exist in langu comes in the
    "! logon language.
    "! @parameter msgid  | the message class, e.g. `SY`; at most 20 characters
    "! @parameter msgno  | the message number, at most three digits
    "! @parameter v1     | the first variable of the message; cut to 50 characters
    "! @parameter v2     | the second variable; cut to 50 characters
    "! @parameter v3     | the third variable; cut to 50 characters
    "! @parameter v4     | the fourth variable; cut to 50 characters
    "! @parameter langu  | the one-character key sy-langu holds (`E`, `D`) or the two-letter ISO code (`EN`, `de`); initial or a code that is not known reads the logon language
    "! @parameter result | the text with the variables in their places; never empty
    CLASS-METHODS text_get
      IMPORTING
        msgid         TYPE clike
        msgno         TYPE clike
        v1            TYPE clike OPTIONAL
        v2            TYPE clike OPTIONAL
        v3            TYPE clike OPTIONAL
        v4            TYPE clike OPTIONAL
        langu         TYPE clike DEFAULT sy-langu
      RETURNING
        VALUE(result) TYPE string.

    "! Escapes a text for HTML.
    "! Escapes the ampersand, both angle brackets, the double quote and
    "! the single quote - as the entities amp, lt, gt and quot and the
    "! character reference #39. Never raises.
    "! @parameter val    | the text
    "! @parameter result | the text with the five characters escaped; a line break and every other character stay as they are
    CLASS-METHODS c_escape_html
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Converts a SAP language key (E) to the ISO code in lower case (en).
    "! Never raises: the result is empty for a key that is neither in the
    "! built-in list nor in T002 (I_Language on ABAP Cloud), and when the
    "! table cannot be read.
    "! @parameter val    | the internal one-character language key (E, not EN), case-sensitive; blanks around it are ignored
    "! @parameter result | the two-letter ISO code in lower case (en); empty when the key is not known
    CLASS-METHODS lang_sap_to_iso
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Converts an ISO language code (EN) to the SAP language key (E).
    "! Never raises: the result is empty for a code that is neither in
    "! the built-in list nor in T002 (I_Language on ABAP Cloud), and when
    "! the table cannot be read.
    "! @parameter val    | the two-letter ISO code, upper or lower case; blanks around it are ignored
    "! @parameter result | the internal one-character language key; empty when the code is not known
    CLASS-METHODS lang_iso_to_sap
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Time zone of the current user.
    "! Never raises: asked from CL_ABAP_CONTEXT_INFO
    "! (GET_USER_TIME_ZONE), from SY-ZONLO where that fails, empty when
    "! neither answers.
    "! @parameter result | the time zone key, e.g. CET; empty when the system gives none
    CLASS-METHODS time_get_user_timezone
      RETURNING
        VALUE(result) TYPE string.

    "! Converts a UTC time stamp to the date and time of a time zone.
    "! tz: an SAP time zone key (TTZZ, at most six characters: `UTC`,
    "! `CET`, `EST`) - not an IANA name like Europe/Berlin. A zone that is
    "! no key, or a conversion that fails, raises z2ui5_cx_ifm_error
    "! instead of returning an empty or wrong date and time. A time stamp
    "! that is no valid point in time raises as well.
    "! @parameter val  | the UTC time stamp to convert, e.g. of time_get_timestampl
    "! @parameter tz   | the zone to show the time stamp in; whitespace around the key is trimmed
    "! @parameter date | the date in tz; cleared at the start of the call
    "! @parameter time | the time of day in tz; cleared at the start of the call
    CLASS-METHODS time_stampl_to_tz
      IMPORTING
        val  TYPE timestampl
        tz   TYPE clike DEFAULT `UTC`
      EXPORTING
        date TYPE d
        time TYPE t.

    "! Builds the UTC time stamp of a date and a time in a time zone.
    "! tz as in time_stampl_to_tz.
    "! Raises for a tz of more than six characters, for a zone that is no
    "! key and for a date or time that is no valid one.
    "! @parameter date   | the date in the zone tz
    "! @parameter time   | the time of day in the zone tz
    "! @parameter tz     | the zone date and time are given in; whitespace around the key is trimmed
    "! @parameter result | the UTC time stamp of that moment
    CLASS-METHODS time_stampl_from_tz
      IMPORTING
        date          TYPE d
        time          TYPE t
        tz            TYPE clike DEFAULT `UTC`
      RETURNING
        VALUE(result) TYPE timestampl.

    " abap_true when the class exists AND implements the interface. The
    " question to ask before a CREATE OBJECT ... TYPE (name) whose name came
    " from outside (a URL parameter, a hash route, a typed-in class name):
    " answered from the class descriptor, which loads and instantiates
    " nothing, so a class that is no app is refused before its class pool
    " is ever touched. The descriptor's list carries the interfaces a
    " superclass implements as well, so an app that inherits its
    " z2ui5_if_app passes. abap_false for a name that is not a class at all
    " (an interface, a data type, nothing)
    "! True if the class implements the interface.
    "! Never raises: abap_false for a name that is not a class - an
    "! interface, a data type, nothing - and for a class that cannot be
    "! loaded; rtti_get_class_load_error says why. Loads and instantiates
    "! nothing; the answer is cached per class and interface.
    "! @parameter class  | the name of the class, upper or lower case
    "! @parameter intf   | the name of the interface, upper or lower case
    "! @parameter result | abap_true also for an interface a superclass implements; abap_false for a name that is no class or a class that cannot be loaded
    CLASS-METHODS rtti_check_class_impl_intf
      IMPORTING
        class         TYPE clike
        intf          TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    " why a class cannot be described - the exception describe_by_name
    " raised for a class that exists but cannot be loaded (a syntax error in
    " it, a missing dependency); unbound when the class describes fine or
    " does not exist at all. The follow-up question to a "no" of
    " rtti_check_class_impl_intf, so a caller can say "broken" instead of
    " "does not exist". Not cached: it is asked once, after a failure
    "! The exception that loading a class raises; initial if it loads or does not exist.
    "! Never raises: the exception is returned, not raised.
    "! @parameter class  | the name of the class, upper or lower case
    "! @parameter result | the exception caught while the class was described; unbound when it describes fine or no type of that name exists
    CLASS-METHODS rtti_get_class_load_error
      IMPORTING
        class         TYPE clike
      RETURNING
        VALUE(result) TYPE REF TO cx_root.

    "! A UTC time stamp as an ISO 8601 instant, `YYYY-MM-DDTHH:MM:SSZ` -
    "! `0000-00-00T00:00:00Z` for an initial one and for one that is no
    "! valid point in time. Statement for statement what
    "! ajson's lcl_abap_to_json=>format_timestamp (zabaputil_cl_util_ajs)
    "! does, because a caller writes it into a document next to what ajson
    "! wrote (abap2UI5's z2ui5_cl_ui5_srv_model=>json_row): the two must not differ in a
    "! single character, whatever the platform makes of an odd value.
    "! Never raises: the return code of the conversion is not checked.
    "! @parameter val    | the UTC time stamp in whole seconds, YYYYMMDDhhmmss
    "! @parameter result | always 20 characters, e.g. 2026-11-23T14:05:09Z
    CLASS-METHODS time_get_iso_by_stamp
      IMPORTING
        val           TYPE timestamp
      RETURNING
        VALUE(result) TYPE string.

    "! The same for a long time stamp, with its fraction -
    "! `YYYY-MM-DDTHH:MM:SS.fZ`, the trailing zeros of the fraction dropped
    "! and a single 0 left of an empty one (format_timestampl of ajson).
    "! Never raises: the return code of the conversion is not checked.
    "! @parameter val    | the UTC time stamp with its seven decimals, e.g. of time_get_timestampl
    "! @parameter result | e.g. 2026-11-23T14:05:09.1234567Z, 2026-11-23T14:05:09.0Z without a fraction, 0000-00-00T00:00:00.0Z for an initial one
    CLASS-METHODS time_get_iso_by_stampl
      IMPORTING
        val           TYPE timestampl
      RETURNING
        VALUE(result) TYPE string.

    " val IN range - the semantics of a select-option (an empty range
    " matches everything, E lines exclude), written out so it also runs where
    " IN is not complete: the transpiled JavaScript runtime only knows I/EQ,
    " E/EQ and I/CP. On an SAP system IN and SELECT ... WHERE IN do the same
    "! True if a value matches a range table (like IN).
    "! An empty option counts as EQ, a row with an unknown option matches
    "! nothing; option and sign are read in any case. With excluding rows
    "! only, every value they do not match is abap_true.
    "! @parameter val    | the value to test
    "! @parameter range  | a range table - rows with SIGN, OPTION, LOW and HIGH; a row without these components is skipped
    "! @parameter result | abap_true for an empty range, and when an including row matches and no excluding one does
    CLASS-METHODS range_check
      IMPORTING
        val           TYPE any
        range         TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Hands an inbound IDoc to its application again
    "! (APPLICATION_IDOC_POST_IMMEDIAT, as the reprocessing report for the
    "! status 64 does) and returns the status the IDoc has afterwards. The
    "! application commits its work itself. Standard ABAP only.
    "! Not yet verified on a system.
    "! Raises on ABAP Cloud, for an empty number, an IDoc that does not
    "! exist, one that is not inbound (direction 2) and when the module
    "! raises. An application that fails does not raise - it shows in the
    "! status returned.
    "! @parameter docnum | with or without leading zeros
    "! @parameter result | the status of the IDoc after the call (EDIDC-STATUS), two digits - 53 posted, 51 application error, ...
    CLASS-METHODS idoc_reprocess
      IMPORTING
        docnum        TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

    " Whether an elementary type can carry more significant digits than the
    " 15 a double keeps - a packed number longer than 8 bytes (more than 15
    " digits: TZNTSTMPL, DEC 21), an int8 and both decfloats. A JSON reader
    " that parses numbers into doubles (every browser) rounds such a value;
    " a JSON writer quotes it when its text needs the digits. A float is no
    " wide number - it IS a double - and a timestamp is not asked: it
    " travels as ISO text (json_kind U / L)
    CLASS-METHODS rtti_check_wide_number
      IMPORTING
        val           TYPE REF TO cl_abap_datadescr
      RETURNING
        VALUE(result) TYPE abap_bool.

    " the one call of cl_abap_typedescr=>describe_by_data_ref: the
    " description of the data object behind a data reference, unbound for a
    " reference that is not bound. REFERENCE_IS_INITIAL is a classic
    " exception - a functional call ends in a runtime error no CATCH
    " reaches - so the call is written with EXCEPTIONS, and written once:
    " every method that describes a reference asks here and decides itself
    " what an unbound answer means (an empty result, or its own exception)
    CLASS-METHODS rtti_describe_by_data_ref
      IMPORTING
        val           TYPE REF TO data
      RETURNING
        VALUE(result) TYPE REF TO cl_abap_typedescr.

    CLASS-METHODS msg_get_internal
      IMPORTING
        val           TYPE any
        " the RAP-shape check of a structure is a property of its TYPE - a
        " table decides it once for its rows (msg_get_internal_tab) and hands
        " the answer down, instead of asking for every row
        iv_check_rap  TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS msg_get_by_oref
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS check_is_rap_struct
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS msg_get_rap
      IMPORTING
        val           TYPE any
        entity_name   TYPE string OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    CLASS-METHODS msg_get_rap_row
      IMPORTING
        val         TYPE any
        entity_name TYPE string OPTIONAL
      EXPORTING
        messages    TYPE ty_t_msg
        is_row      TYPE abap_bool.

    CLASS-METHODS msg_get_rap_element
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_state_area
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_action
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_pid
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_cid
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_tky
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS msg_get_rap_flatten
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS get_comp_str
      IMPORTING
        val           TYPE any
        comp          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS scan_flag_prefix
      IMPORTING
        val           TYPE any
        prefix        TYPE clike
      RETURNING
        VALUE(result) TYPE string_table.

    CLASS-METHODS msg_get_rap_meta
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE ty_t_name_value.

    CLASS-METHODS msg_get_rap_fail_text
      IMPORTING
        cause         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    " The base value of an IF_ABAP_BEHV=>T_FAIL_CAUSE value, from its name;
    " -1 for a name this release does not know.
    CLASS-METHODS msg_get_rap_cause_value
      IMPORTING
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    " What a rendered box stays inside. A data dump is a diagnostic, not a
    " report: a message box that carries 10.000 rows or follows a reference
    " graph until it runs out of stack helps nobody, and the roundtrip pays
    " for every character of it. Both limits are announced in the output
    " rather than applied silently.
    CONSTANTS cv_data_max_rows  TYPE i VALUE 100.
    CONSTANTS cv_data_max_depth TYPE i VALUE 5.
    " the headline is one line of a message box - what does not fit there is
    " in the details anyway
    CONSTANTS cv_data_max_text  TYPE i VALUE 200.

    "! Render any value into the HTML fragment the box details show. Depth
    "! is the recursion level, checked against cv_data_max_depth.
    CLASS-METHODS data_render
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS data_render_tab
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS data_render_struc
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS data_render_oref
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS data_render_dref
      IMPORTING
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! One named value as a list item - the shape a component of a
    "! structure and an attribute of an object both take.
    CLASS-METHODS data_render_item
      IMPORTING
        name          TYPE clike
        val           TYPE any
        depth         TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! The one line the box shows without the details being opened.
    CLASS-METHODS data_get_headline
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! Any elementary value as its text, and never an exception.
    CLASS-METHODS data_get_string
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE string.

    "! The text of an exception object, empty for every other object.
    CLASS-METHODS data_get_exc_text
      IMPORTING
        val           TYPE REF TO object
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS html_get_list
      IMPORTING
        items         TYPE string_table
        ordered       TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE string.

    "! Does this text carry HTML markup?
    CLASS-METHODS html_check
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! HTML as the plain text behind it, capped at cv_data_max_text.
    CLASS-METHODS html_get_plain
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PRIVATE SECTION.

    CLASS-METHODS range_line_check
      IMPORTING
        val           TYPE any
        option        TYPE any
        low           TYPE any
        high          TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    " SAP language key : ISO 639-1 code of the common languages, read by
    " lang_sap_to_iso and lang_iso_to_sap before T002 is asked. The SAP key
    " is case-sensitive - lower-case keys are other languages (c Catalan,
    " i Indonesian, ...) and must never be upper-cased onto this list
    CONSTANTS cv_lang_map TYPE string VALUE `0:sr;1:zh;2:th;3:ko;4:ro;5:sl;6:hr;7:ms;8:uk;9:et;A:ar;B:he;C:cs;D:de;E:en;F:fr;G:el;H:hu;I:it;J:ja;K:da;L:pl;M:zf;N:nl;O:no;P:pt;Q:sk;R:ru;S:es;T:tr;U:fi;V:sv;W:bg;X:lt;Y:lv`.

    " a function module parameter as RFC_GET_FUNCTION_INTERFACE describes it
    TYPES:
      BEGIN OF ty_s_fm_param,
        " I importing, E exporting, C changing, T tables, X exception
        paramclass TYPE string,
        parameter  TYPE string,
        typename   TYPE string,
        optional   TYPE abap_bool,
        " a built-in type without a DDIC name: its ABAP type id, internal
        " length in bytes and decimals (RFC_FUNINT-EXID, -INTLENGTH,
        " -DECIMALS)
        exid       TYPE string,
        intlength  TYPE i,
        decimals   TYPE i,
      END OF ty_s_fm_param.
    TYPES ty_t_fm_param TYPE STANDARD TABLE OF ty_s_fm_param WITH DEFAULT KEY.

    " the component `name` of a row as a trimmed text - initial for a
    " component the row does not have
    CLASS-METHODS row_get_text
      IMPORTING
        row           TYPE any
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " SELECT * of a table named at runtime with WHERE and ORDER BY - the
    " rows in the table's own line type
    CLASS-METHODS db_select_ordered
      IMPORTING
        tabname       TYPE clike
        where         TYPE clike
        order_by      TYPE clike
        max_rows      TYPE i
      RETURNING
        VALUE(result) TYPE REF TO data.

    " where AND column between the two dates (an initial date is no limit)
    CLASS-METHODS filter_sql_add_dates
      IMPORTING
        where         TYPE clike
        column        TYPE clike
        date_from     TYPE d
        date_to       TYPE d
      RETURNING
        VALUE(result) TYPE string.

    " a row of EDIDC
    CLASS-METHODS idoc_map_row
      IMPORTING
        row           TYPE any
      RETURNING
        VALUE(result) TYPE ty_s_idoc.

    " a row of EDIDS, with the message text of idoc_status_text
    CLASS-METHODS idoc_map_status
      IMPORTING
        row           TYPE any
      RETURNING
        VALUE(result) TYPE ty_s_idoc_status.

    " an IDoc number of digits only with its leading zeros (16 digits) -
    " anything else (a pattern) as it is
    CLASS-METHODS idoc_docnum_in
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " a status text with its placeholders filled: &1 to &4 by number, a
    " plain & by its position
    CLASS-METHODS idoc_status_text
      IMPORTING
        text          TYPE clike
        v1            TYPE clike OPTIONAL
        v2            TYPE clike OPTIONAL
        v3            TYPE clike OPTIONAL
        v4            TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    " raises "<method>: not available on ABAP Cloud" there
    CLASS-METHODS x_raise_on_cloud
      IMPORTING
        method TYPE clike.

    CLASS-METHODS sys_fm_get_interface
      IMPORTING
        function      TYPE clike
        destination   TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_fm_param.

    " a data object of the type of one function module parameter
    CLASS-METHODS sys_fm_create_param
      IMPORTING
        param         TYPE ty_s_fm_param
      RETURNING
        VALUE(result) TYPE REF TO data.

    " CALL FUNCTION with parameter and exception table in this session -
    " returns sy-subrc. Never through a destination: releases below 7.57
    " refuse PARAMETER-TABLE and EXCEPTION-TABLE in RFC, and the class would
    " not activate (abap2UI5-addons/ui-toolkit#73)
    CLASS-METHODS sys_fm_call
      IMPORTING
        function      TYPE clike
        t_param       TYPE abap_func_parmbind_tab
        t_exception   TYPE abap_func_excpbind_tab
      RETURNING
        VALUE(result) TYPE i.

    " raises "<function> raised <exception>: <message>" for a sy-subrc
    " of sys_fm_call that is not 0
    CLASS-METHODS sys_fm_raise_subrc
      IMPORTING
        function    TYPE clike
        subrc       TYPE i
        t_exception TYPE abap_func_excpbind_tab.

    CLASS-METHODS sys_langu
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " rtti_check_class_impl_intf, cached per class and interface the way
    " the existence check is: it is asked on every app start, and each
    " answer was TWO describes of the same class (the existence check and
    " its own) - one describe now, and none on the next start of the same
    " app in this roll area
    TYPES:
      BEGIN OF ty_s_class_impl_intf,
        name   TYPE string,
        intf   TYPE string,
        result TYPE abap_bool,
      END OF ty_s_class_impl_intf.
    CLASS-DATA gt_class_impl_intf TYPE HASHED TABLE OF ty_s_class_impl_intf WITH UNIQUE KEY name intf.

    " the json_kind of one elementary type (see ty_s_flat_comp)
    CLASS-METHODS rtti_get_json_kind
      IMPORTING
        val           TYPE REF TO cl_abap_datadescr
      RETURNING
        VALUE(result) TYPE ty_s_flat_comp-json_kind.

    TYPES:
      BEGIN OF ty_s_attri_cache,
        absolute_name TYPE string,
        o_struct      TYPE REF TO cl_abap_structdescr,
        t_attri       TYPE cl_abap_structdescr=>component_table,
      END OF ty_s_attri_cache.

    CLASS-DATA mt_attri_cache TYPE HASHED TABLE OF ty_s_attri_cache WITH UNIQUE KEY absolute_name.

    " answers of rtti_check_class_exists, per roll area - the repository
    " lookup behind it is not free and the same names are asked again and
    " again by callers that probe for an optional class on every call.
    " A class created at runtime after a negative answer is the one caller
    " this cache can mislead, within one roll area only - same trade as
    " gv_check_cloud below
    TYPES:
      BEGIN OF ty_s_class_exists,
        name   TYPE string,
        exists TYPE abap_bool,
      END OF ty_s_class_exists.

    CLASS-DATA gt_class_exists TYPE HASHED TABLE OF ty_s_class_exists WITH UNIQUE KEY name.

    CLASS-METHODS filter_get_sql_cond_by_range
      IMPORTING
        fieldname     TYPE clike
        range         TYPE ty_s_range
      RETURNING
        VALUE(result) TYPE string.

    CLASS-DATA gv_check_cloud TYPE abap_bool.
    " the user CX_ABAP_FOREIGN_LOCK named at the last failed enqueue (ABAP
    " Cloud) - lock_get_owner answers with it there
    CLASS-DATA gv_lock_owner TYPE string.
    CLASS-DATA gv_check_cloud_cached TYPE abap_bool.

    " Guards uuid_get_c32 against re-entering itself through the exception it
    " raises (z2ui5_cx_ifm_error reads a uuid for its full report).
    CLASS-DATA gv_uuid_failed TYPE abap_bool.

    " A member of an object - or, without obj, a static member of the class
    " class_name - reached dynamically, as XCO and the cloud mail API need
    " it: the method or attribute name, found on the class itself or on one
    " of the interfaces it implements (IF_...~NAME) - a dynamic call by the
    " bare name of an interface method only works where the class declares
    " an alias. result: a reference to the RETURNING value of the method,
    " or to the attribute. arg: the value of the importing parameter
    " arg_name - without arg_name of the first mandatory one not in
    " t_param, so its name need not be known - converted to its type (a
    " table line by line: object references cast, structures by their
    " component names). t_param: further parameters, passed as they are. A
    " member the object does not have raises z2ui5_cx_ifm_error.
    CLASS-METHODS dyn_call
      IMPORTING
        obj           TYPE REF TO object OPTIONAL
        class_name    TYPE clike OPTIONAL
        name          TYPE clike
        arg           TYPE any OPTIONAL
        arg_name      TYPE clike OPTIONAL
        t_param       TYPE abap_parmbind_tab OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO data.

    " a new value of the type of a parameter, converted from val: a
    " reference cast, a structure by its component names, a table line by
    " line - a reference to val itself where the type is generic
    CLASS-METHODS dyn_value
      IMPORTING
        !type         TYPE REF TO cl_abap_datadescr
        val           TYPE any
      RETURNING
        VALUE(result) TYPE REF TO data.

    " a method of CL_ABAP_CONTEXT_INFO without parameters, or for the user
    " uname in its one importing parameter - raises where it has none
    CLASS-METHODS context_info_call
      IMPORTING
        method        TYPE clike
        uname         TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    " the time zone of the local date and time: SY-ZONLO, on ABAP Cloud the
    " user's time zone
    CLASS-METHODS time_get_zone_local
      RETURNING
        VALUE(result) TYPE string.

    " dyn_call for a member that is an object: the object
    CLASS-METHODS dyn_call_obj
      IMPORTING
        obj           TYPE REF TO object OPTIONAL
        class_name    TYPE clike OPTIONAL
        name          TYPE clike
        arg           TYPE any OPTIONAL
        arg_name      TYPE clike OPTIONAL
        t_param       TYPE abap_parmbind_tab OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO object.

    " the zone trimmed - raises when it is longer than the six characters
    " of an SAP time zone key: `Europe/Berlin` was cut to `Europe`
    CLASS-METHODS time_check_zone
      IMPORTING
        tz            TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " the importing parameters of a lock module that make the lock
    " argument (SEQG3-GARG), in their order: the client and the key
    " fields, without MODE_, X_ and the _SCOPE / _WAIT / _COLLECT ones.
    " Empty when the interface cannot be read
    CLASS-METHODS lock_get_arg_params
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_fm_param.

    CLASS-METHODS check_msg_container
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! the public attributes of an object that carry a message part (TEXT,
    "! TYPE, MSGV1 ...), mapped over is_msg - see msg_map
    CLASS-METHODS msg_get_by_oref_attri
      IMPORTING
        io_obj        TYPE REF TO object
        is_msg        TYPE ty_s_msg
      RETURNING
        VALUE(result) TYPE ty_s_msg.

    "! the rows of a table. Two things are properties of the row type and
    "! decided on the first structured row: the RAP shape, and whether a row
    "! can carry a message at all (msg_check_struct) - a table whose rows
    "! cannot has no messages, and no row of it is mapped
    CLASS-METHODS msg_get_internal_tab
      IMPORTING
        it_tab        TYPE ANY TABLE
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    "! the component of ty_s_msg a component name is mapped to (ID for ID,
    "! MSGID and ARBGB, V1 for MESSAGE_V1, MSGV1 and V1 ...) - empty for a
    "! name that is no message component. The one list of these names:
    "! msg_map sets by it, msg_check_struct asks it
    CLASS-METHODS msg_map_target
      IMPORTING
        name          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! whether a structure of this type can carry a message: it has a
    "! component msg_map maps (by name, and of a kind that is mapped - not a
    "! table, a structure or a reference) or an ITEM that holds messages
    "! (msg_get_internal). The RAP shape is asked by check_is_rap_struct
    CLASS-METHODS msg_check_struct
      IMPORTING
        val           TYPE any
      RETURNING
        VALUE(result) TYPE abap_bool.

    " The option that selects the complement: EQ <-> NE, LT <-> GE, LE <-> GT,
    " CP <-> NP, BT <-> NB. Any other option comes back as it is.
    CLASS-METHODS filter_option_negate
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " A value as an Open SQL character literal for a dynamic WHERE: in
    " single quotes, a quote inside doubled.
    CLASS-METHODS filter_sql_quote
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    " binds one parameter of a function module for a dynamic call, typed as
    " the interface says: the kind from the parameter class, value moved
    " into the type, ref the bound data object. A parameter the function
    " does not have raises - with optional it is left out and ref unbound
    CLASS-METHODS sys_fm_bind
      IMPORTING
        function    TYPE clike
        t_interface TYPE ty_t_fm_param
        name        TYPE clike
        value       TYPE any OPTIONAL
        optional    TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ref         TYPE REF TO data
      CHANGING
        t_param     TYPE abap_func_parmbind_tab.

    " binds every mandatory parameter of the interface that is not bound
    " yet, typed and initial - a call without one of them is refused
    CLASS-METHODS sys_fm_bind_missing
      IMPORTING
        function    TYPE clike
        t_interface TYPE ty_t_fm_param
      CHANGING
        t_param     TYPE abap_func_parmbind_tab.

ENDCLASS.

CLASS z2ui5_cl_ifm_context IMPLEMENTATION.

  METHOD class_constructor.

    cv_char_util_newline        = cl_abap_char_utilities=>newline.
    cv_char_util_cr_lf          = cl_abap_char_utilities=>cr_lf.
    cv_char_util_horizontal_tab = cl_abap_char_utilities=>horizontal_tab.
    cv_char_util_charsize       = cl_abap_char_utilities=>charsize.
    cv_format_e_xml_attr        = cl_abap_format=>e_xml_attr.

    cv_typedescr_typekind_table      = cl_abap_typedescr=>typekind_table.
    cv_typedescr_typekind_dref       = cl_abap_typedescr=>typekind_dref.
    cv_typedescr_typekind_oref       = cl_abap_typedescr=>typekind_oref.
    cv_typedescr_typekind_struct1    = cl_abap_typedescr=>typekind_struct1.
    cv_typedescr_typekind_struct2    = cl_abap_typedescr=>typekind_struct2.
    cv_typedescr_typekind_date       = cl_abap_typedescr=>typekind_date.
    cv_typedescr_typekind_time       = cl_abap_typedescr=>typekind_time.
    cv_typedescr_typekind_packed     = cl_abap_typedescr=>typekind_packed.
    cv_typedescr_typekind_float      = cl_abap_typedescr=>typekind_float.
    cv_typedescr_typekind_char       = cl_abap_typedescr=>typekind_char.
    cv_typedescr_typekind_num        = cl_abap_typedescr=>typekind_num.
    cv_typedescr_typekind_string     = cl_abap_typedescr=>typekind_string.
    cv_typedescr_typekind_hex        = cl_abap_typedescr=>typekind_hex.
    cv_typedescr_typekind_xstring    = cl_abap_typedescr=>typekind_xstring.
    cv_typedescr_kind_struct         = cl_abap_typedescr=>kind_struct.
    cv_typedescr_kind_elem           = cl_abap_typedescr=>kind_elem.
    cv_typedescr_kind_ref            = cl_abap_typedescr=>kind_ref.
    cv_objectdescr_public            = cl_abap_objectdescr=>public.

  ENDMETHOD.

  METHOD db_rollback.

    ROLLBACK WORK.

  ENDMETHOD.

  METHOD c_trim.

    result = val.
    " spaces and tabs alternate at either end (`\t \tx`) - one pass of each
    " leaves the inner layer standing, so strip until nothing changes. No
    " fixed number of passes: ten left the eleventh layer of a padded value
    " standing. Every pass that changes something shortens the string, so
    " the loop ends
    DO.
      DATA lv_before LIKE result.
      lv_before = result.
      result = shift_left( shift_right( result ) ).
      result = shift_right( val = result
                            sub = cv_char_util_horizontal_tab ).
      result = shift_left( val = result
                           sub = cv_char_util_horizontal_tab ).
      IF result = lv_before.
        EXIT.
      ENDIF.
    ENDDO.

  ENDMETHOD.

  METHOD c_trim_upper.

    result = to_upper( c_trim( val ) ).

  ENDMETHOD.

  METHOD rtti_describe_by_name.

    " TYPE_NOT_FOUND is a classic exception: called functionally, an unknown
    " name ends the program - no CATCH sees it
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = to_upper( val )
                                         RECEIVING  p_descr_ref    = result
                                         EXCEPTIONS type_not_found = 1
                                                    OTHERS         = 2 ).
    IF sy-subrc <> 0 OR result IS NOT BOUND.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |Type { val } not found|.
    ENDIF.

  ENDMETHOD.

  METHOD rtti_check_class_exists.

    " cached per name - see gt_class_exists at the declaration
    DATA lv_name TYPE string.
    lv_name = to_upper( val ).

    FIELD-SYMBOLS <ls_hit> TYPE z2ui5_cl_ifm_context=>ty_s_class_exists.
    READ TABLE gt_class_exists WITH KEY name = lv_name ASSIGNING <ls_hit>.
    IF <ls_hit> IS ASSIGNED.
      result = <ls_hit>-exists.
      RETURN.
    ENDIF.

    TRY.
        " the cached spelling, not the caller's: the answer is stored under
        " the upper-case name, so the question has to be asked in it too -
        " otherwise the first caller's spelling decides every later answer
        " describe_by_name knows every type - a DDIC table, a structure, a
        " data element of that name is no class
        DATA lo_type TYPE REF TO cl_abap_typedescr.
        cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = lv_name
                                             RECEIVING  p_descr_ref    = lo_type
                                             EXCEPTIONS type_not_found = 1 ).
        IF sy-subrc = 0 AND lo_type IS BOUND.
          DATA temp2 TYPE xsdboolean.
          temp2 = boolc( lo_type->kind = cl_abap_typedescr=>kind_class ).
          result = temp2.
        ENDIF.

      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    DATA temp1 TYPE z2ui5_cl_ifm_context=>ty_s_class_exists.
    CLEAR temp1.
    temp1-name = lv_name.
    temp1-exists = result.
    INSERT temp1 INTO TABLE gt_class_exists.

  ENDMETHOD.

  METHOD rtti_get_classname_by_ref.

    " an unbound reference has no class - answer with an empty name instead
    " of letting the RTTI call fail. Callers ask this while rendering (error
    " context, response header), where a half-built object graph is normal
    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    result = substring_after( val = cl_abap_classdescr=>get_class_name( val )
                              sub = `\CLASS=` ).

  ENDMETHOD.

  METHOD rtti_get_type_kind.

    result = cl_abap_datadescr=>get_data_type_kind( val ).

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_include.

    " the included view, not a walk of get_components( ) of its own: the
    " view is the one place that resolves an include - its suffix, the
    " include inside it - and the one rtti_get_flat_components, the
    " namespace and wide number checks and ajson read. Two resolutions of
    " the same structure are two chances to name a component differently
    DATA sdescr TYPE REF TO cl_abap_structdescr.
    TRY.
        sdescr ?= type.
        DATA lx_cast TYPE REF TO cx_sy_move_cast_error.
      CATCH cx_sy_move_cast_error INTO lx_cast.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val      = |Include type '{ type->absolute_name }' is not a structure|
            previous = lx_cast.
    ENDTRY.
    DATA temp2 TYPE abap_component_view_tab.
    temp2 = sdescr->get_included_view( ).
    DATA temp1 LIKE LINE OF temp2.
    DATA lr_view LIKE REF TO temp1.
    LOOP AT temp2 REFERENCE INTO lr_view.
      DATA temp3 TYPE abap_componentdescr.
      CLEAR temp3.
      temp3-name = lr_view->name.
      temp3-type = lr_view->type.
      INSERT temp3 INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_oref.

    DATA lo_descr TYPE REF TO cl_abap_typedescr.

    " describe_by_object_ref raises the classic exception REFERENCE_IS_INITIAL
    " for an initial reference - called functionally that is a runtime error no
    " CATCH reaches
    cl_abap_objectdescr=>describe_by_object_ref( EXPORTING  p_object_ref         = val
                                                 RECEIVING p_descr_ref           = lo_descr
                                                 EXCEPTIONS reference_is_initial = 1
                                                            OTHERS               = 2 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = `RTTI_REFERENCE_IS_INITIAL`.
    ENDIF.
    DATA temp4 TYPE REF TO cl_abap_classdescr.
    temp4 ?= lo_descr.
    result = temp4->attributes.

  ENDMETHOD.

  METHOD rtti_get_t_attri_by_any.

    DATA lo_struct        TYPE REF TO cl_abap_structdescr.
    DATA lo_type          TYPE REF TO cl_abap_typedescr.
    " declared, not CONV string( ) - see error_get_attributes
    DATA lv_absolute_name TYPE string.

    " describe_by_data never fails for a data object, and the reference case
    " is the one branch. The fallback chain that used to sit here - a second
    " describe_by_data_ref, then describe_by_name( val ) - could rescue no
    " input: the first only re-raised what the branch above had raised, and
    " a data object is no type name
    lo_type = cl_abap_typedescr=>describe_by_data( val ).
    IF lo_type->kind = cl_abap_typedescr=>kind_ref.
      lo_type = rtti_describe_by_data_ref( val ).
      IF lo_type IS NOT BOUND.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = `RTTI_REFERENCE_IS_INITIAL`.
      ENDIF.
    ENDIF.

    " a scalar, a table of scalars and a reference to one have no
    " components: the failing cast leaves as the exception of this catalog,
    " not as CX_SY_MOVE_CAST_ERROR
    TRY.
        CASE lo_type->kind.
          WHEN cl_abap_typedescr=>kind_struct.
            DATA temp5 TYPE REF TO cl_abap_structdescr.
            temp5 ?= lo_type.
            lo_struct = temp5.
          WHEN cl_abap_typedescr=>kind_table.
            DATA temp6 TYPE REF TO cl_abap_structdescr.
            DATA temp2 TYPE REF TO cl_abap_tabledescr.
            temp2 ?= lo_type.
            temp6 ?= temp2->get_table_line_type( ).
            lo_struct = temp6.
          WHEN OTHERS.
            lo_struct ?= lo_type.
        ENDCASE.
        DATA lx_cast TYPE REF TO cx_sy_move_cast_error.
      CATCH cx_sy_move_cast_error INTO lx_cast.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val      = `RTTI_GET_T_ATTRI_BY_ANY: val is no structure and no table of structures`
            previous = lx_cast.
    ENDTRY.

    " descriptor instances are singletons per type, so the identity check
    " guards against absolute names reused by other (local/anonymous) types
    lv_absolute_name = lo_struct->absolute_name.
    FIELD-SYMBOLS <ls_attri_cache> TYPE z2ui5_cl_ifm_context=>ty_s_attri_cache.
    READ TABLE mt_attri_cache WITH KEY absolute_name = lv_absolute_name ASSIGNING <ls_attri_cache>.
    IF <ls_attri_cache> IS ASSIGNED AND <ls_attri_cache>-o_struct = lo_struct.
      result = <ls_attri_cache>-t_attri.
      RETURN.
    ENDIF.

    result = rtti_get_t_attri_by_include( lo_struct ).

    IF <ls_attri_cache> IS ASSIGNED.
      <ls_attri_cache>-o_struct = lo_struct.
      <ls_attri_cache>-t_attri  = result.
    ELSE.
      DATA temp7 TYPE z2ui5_cl_ifm_context=>ty_s_attri_cache.
      CLEAR temp7.
      temp7-absolute_name = lv_absolute_name.
      temp7-o_struct = lo_struct.
      temp7-t_attri = result.
      INSERT temp7 INTO TABLE mt_attri_cache.
    ENDIF.

  ENDMETHOD.

  METHOD time_get_text_by_stampl.

    CONSTANTS lc_probe TYPE timestamp VALUE '20000101120000'.
    DATA lv_zone TYPE c LENGTH 6.

    IF time_zone IS INITIAL.
      result = |{ val TIMESTAMP = ISO }|.
    ELSE.
      lv_zone = time_check_zone( time_zone ).
      " a key of six characters or less that the system does not know: asked
      " with a fixed time stamp, so that 8 can only mean the zone (TTZZ) and
      " an initial val is rendered as before
      DATA lv_date TYPE d.
      DATA lv_time TYPE t.
      CONVERT TIME STAMP lc_probe TIME ZONE lv_zone INTO DATE lv_date TIME lv_time .
      IF sy-subrc >= 8.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = |TIME_GET_TEXT_BY_STAMPL: { lv_zone } is no time zone the system knows (TTZZ, sy-subrc { sy-subrc })|.
      ENDIF.
      result = |{ val TIMESTAMP = ISO TIMEZONE = lv_zone }|.
    ENDIF.

    " 2026-11-23T14:05:09,0000000 -> 2026-11-23 14:05:09
    result = replace( val = result sub = `T` with = ` ` ).
    result = replace( val = result sub = `,0000000` with = `` ).

  ENDMETHOD.

  METHOD time_get_timestamp.
    GET TIME STAMP FIELD result.
  ENDMETHOD.

  METHOD time_get_timestampl.
    GET TIME STAMP FIELD result.
  ENDMETHOD.

  METHOD unassign_data.

    FIELD-SYMBOLS <unassign> TYPE any.

    " IS ASSIGNED, not sy-subrc: on some runtimes ASSIGN ref->* of an
    " unbound reference leaves sy-subrc untouched, so a stale value from an
    " earlier statement decided the answer - a stale 4 read as "not
    " assigned" and a stale 0 let the initial field symbol through. The
    " symbol is declared fresh in this method and assigned exactly once, so
    " no UNASSIGN is needed before the test
    ASSIGN val->* TO <unassign>.
    IF <unassign> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    result = <unassign>.

  ENDMETHOD.

  METHOD x_raise.

    RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
      EXPORTING
        val = v.

  ENDMETHOD.

  METHOD filter_get_sql_where.

    DATA ls_filter LIKE LINE OF val.
    LOOP AT val INTO ls_filter.

      IF ls_filter-t_range IS INITIAL.
        CONTINUE.
      ENDIF.

      " the select-options are bound to the view, so the name comes back from
      " the browser - only a plain field name goes into the WHERE clause, never
      " a condition or a subquery on another table
      " a character set instead of a regex: PCRE is not on 7.02, POSIX not
      " on ABAP Cloud
      IF ls_filter-name IS INITIAL
          OR ls_filter-name CN `ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_/`.
        CONTINUE.
      ENDIF.

      " select-option semantics: a row matches one of the including ranges
      " and none of the excluding ones. An excluding range arrives here
      " already negated (filter_get_sql_cond_by_range), so the includes are
      " joined with OR and the excludes with AND - OR-ing them too let
      " every row through that missed a single exclude
      DATA lv_include TYPE string.
      lv_include = ``.
      DATA lv_exclude TYPE string.
      lv_exclude = ``.
      DATA ls_range LIKE LINE OF ls_filter-t_range.
      LOOP AT ls_filter-t_range INTO ls_range.
        DATA lv_cond TYPE string.
        lv_cond = filter_get_sql_cond_by_range( fieldname = ls_filter-name
                                                      range     = ls_range ).
        IF lv_cond IS INITIAL.
          CONTINUE.
        ENDIF.
        " a NULL is no empty value in SQL: A = '' misses the rows a join or a
        " field added later left without one. An excluding row needs nothing -
        " A <> '' is not true for a NULL either
        IF with_null = abap_true
            AND to_upper( ls_range-sign ) <> `E`
            AND ( to_upper( ls_range-option ) = `EQ` OR ls_range-option IS INITIAL )
            AND ls_range-low IS INITIAL.
          lv_cond = |( { lv_cond } OR { ls_filter-name } IS NULL )|.
        ENDIF.
        IF to_upper( ls_range-sign ) = `E`.
          DATA temp8 TYPE string.
          IF lv_exclude IS INITIAL.
            temp8 = lv_cond.
          ELSE.
            temp8 = |{ lv_exclude } AND { lv_cond }|.
          ENDIF.
          lv_exclude = temp8.
        ELSE.
          DATA temp9 TYPE string.
          IF lv_include IS INITIAL.
            temp9 = lv_cond.
          ELSE.
            temp9 = |{ lv_include } OR { lv_cond }|.
          ENDIF.
          lv_include = temp9.
        ENDIF.
      ENDLOOP.

      DATA temp10 TYPE string.
      IF lv_include IS NOT INITIAL AND lv_exclude IS NOT INITIAL.
        temp10 = |( { lv_include } ) AND { lv_exclude }|.
      ELSEIF lv_include IS NOT INITIAL.
        temp10 = lv_include.
      ELSE.
        temp10 = lv_exclude.
      ENDIF.
      DATA lv_field_where LIKE temp10.
      lv_field_where = temp10.

      IF lv_field_where IS INITIAL.
        CONTINUE.
      ENDIF.

      IF result IS INITIAL.
        result = |( { lv_field_where } )|.
      ELSE.
        result = |{ result } AND ( { lv_field_where } )|.
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD filter_get_sql_cond_by_range.

    DATA lv_low TYPE string.
    lv_low = replace( val  = range-low
                            sub  = `'`
                            with = `''`
                            occ  = 0 ).
    DATA lv_high TYPE string.
    lv_high = replace( val  = range-high
                             sub  = `'`
                             with = `''`
                             occ  = 0 ).
    " a row appended with sign and low only, or one with `eq`: the token
    " list and range_check read both as EQ, here the row fell out of the
    " WHERE and the SELECT answered with rows the filter does not allow
    DATA lv_option TYPE string.
    lv_option = to_upper( range-option ).
    IF lv_option IS INITIAL.
      lv_option = `EQ`.
    ENDIF.

    IF to_upper( range-sign ) = `E`.
      lv_option = filter_option_negate( lv_option ).
    ENDIF.

    " CP: * and + are the wildcards and # makes the next character a plain
    " one (`#*` is a star), as in an IN range. A _ or % the user typed is a
    " plain character, so it is escaped for LIKE
    DATA lv_like TYPE string.
    lv_like = ``.
    DATA lv_pos TYPE i.
    lv_pos = 0.
    DATA lv_len TYPE i.
    lv_len = strlen( lv_low ).
    WHILE lv_pos < lv_len.
      DATA lv_char TYPE string.
      lv_char = substring( val = lv_low
                                 off = lv_pos
                                 len = 1 ).
      IF lv_char = `#` AND lv_pos + 1 < lv_len.
        lv_pos = lv_pos + 1.
        lv_char = substring( val = lv_low
                             off = lv_pos
                             len = 1 ).
        IF lv_char CA `#%_`.
          lv_like = lv_like && `#` && lv_char.
        ELSE.
          lv_like = lv_like && lv_char.
        ENDIF.
      ELSEIF lv_char = `*`.
        lv_like = lv_like && `%`.
      ELSEIF lv_char = `+`.
        lv_like = lv_like && `_`.
      ELSEIF lv_char CA `#%_`.
        lv_like = lv_like && `#` && lv_char.
      ELSE.
        lv_like = lv_like && lv_char.
      ENDIF.
      lv_pos = lv_pos + 1.
    ENDWHILE.

    CASE lv_option.
      WHEN `EQ`.
        result = |{ fieldname } = '{ lv_low }'|.
      WHEN `NE`.
        result = |{ fieldname } <> '{ lv_low }'|.
      WHEN `LT`.
        result = |{ fieldname } < '{ lv_low }'|.
      WHEN `LE`.
        result = |{ fieldname } <= '{ lv_low }'|.
      WHEN `GT`.
        result = |{ fieldname } > '{ lv_low }'|.
      WHEN `GE`.
        result = |{ fieldname } >= '{ lv_low }'|.
      WHEN `CP`.
        result = |{ fieldname } LIKE '{ lv_like }' ESCAPE '#'|.
      WHEN `NP`.
        result = |{ fieldname } NOT LIKE '{ lv_like }' ESCAPE '#'|.
      WHEN `BT`.
        result = |{ fieldname } BETWEEN '{ lv_low }' AND '{ lv_high }'|.
      WHEN `NB`.
        result = |{ fieldname } NOT BETWEEN '{ lv_low }' AND '{ lv_high }'|.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_get_t.

    result = msg_get_internal( val ).
    IF result IS INITIAL AND val2 IS NOT INITIAL.
      result = msg_get_internal( val2 ).
    ENDIF.

  ENDMETHOD.

  METHOD rtti_check_clike.

    CASE rtti_get_type_kind( val ).
      " typekind_clike/_csequence are generic kinds of formal parameters and
      " can never be returned for a concrete data object - list the concrete
      " character-like kinds (c, string, n, d, t) instead
      WHEN cl_abap_datadescr=>typekind_char OR
          cl_abap_datadescr=>typekind_string OR
          cl_abap_datadescr=>typekind_num OR
          cl_abap_datadescr=>typekind_date OR
          cl_abap_datadescr=>typekind_time.
        result = abap_true.
    ENDCASE.

  ENDMETHOD.

  METHOD rtti_check_printable.

    IF rtti_check_clike( val ) = abap_true.
      result = abap_true.
      RETURN.
    ENDIF.

    DATA lv_type_kind TYPE string.
    lv_type_kind = rtti_get_type_kind( val ).
    DATA temp3 TYPE xsdboolean.
    temp3 = boolc( lv_type_kind = cl_abap_datadescr=>typekind_hex
OR rtti_check_typekind_number( lv_type_kind ) = abap_true ).
    result = temp3.

  ENDMETHOD.

  METHOD error_get_source_position.

    " typed like the EXPORTING parameters of get_source_position (syrepid is
    " CHAR40) - they are passed by reference, so a string would not be
    " type-compatible here
    DATA lv_program TYPE c LENGTH 40.
    DATA lv_include TYPE c LENGTH 40.
    DATA lv_line    TYPE i.

    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    " open-abap - the transpiled JS runtime behind the node tests - implements
    " get_source_position by reading a field that only the RAISE statement
    " writes, and fails with a JS TypeError for every other exception (a
    " runtime-thrown one, or one built with NEW). That error is not an ABAP
    " exception, so the TRY below cannot intercept it and the caller would go
    " down instead of reporting the error it was diagnosing. sy-saprl is
    " `OPEN` on that runtime and a real release everywhere else.
    IF sy_get( )-saprl = `OPEN`.
      RETURN.
    ENDIF.

    TRY.
        val->get_source_position( IMPORTING program_name = lv_program
                                            include_name = lv_include
                                            source_line  = lv_line ).
      CATCH cx_root ##NO_HANDLER.
        " never let the diagnostic be the reason a caller fails
    ENDTRY.

    IF lv_program IS INITIAL AND lv_line IS INITIAL.
      RETURN.
    ENDIF.

    result = c_trim( lv_program ).
    " the include is the interesting part for a class (...CM001 = the method
    " that raised); repeating it when it equals the program adds nothing
    IF lv_include IS NOT INITIAL AND lv_include <> lv_program.
      result = |{ result } / { c_trim( lv_include ) }|.
    ENDIF.
    IF lv_line IS NOT INITIAL.
      result = |{ result } / line { lv_line }|.
    ENDIF.

  ENDMETHOD.

  METHOD error_get_attributes.

    " declared, NOT `DATA(lv_name) = CONV string( lr_attri->name )`: a CONV
    " that is the whole right-hand side of an assignment is "Redundant
    " conversion for type STRING" in SLIN - the assignment converts by
    " itself. The variable stays a string on purpose: the RTTI name is a
    " CHAR field whose trailing blanks have no business in the rendered name
    DATA lv_name TYPE string.

    FIELD-SYMBOLS <comp> TYPE any.

    IF val IS NOT BOUND.
      RETURN.
    ENDIF.

    TRY.
        DATA lt_attri TYPE abap_attrdescr_tab.
        lt_attri = rtti_get_t_attri_by_oref( val ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    DATA temp11 LIKE LINE OF lt_attri.
    DATA lr_attri LIKE REF TO temp11.
    LOOP AT lt_attri REFERENCE INTO lr_attri      "#EC CI_SORTSEQ
         WHERE visibility  = cv_objectdescr_public
           AND is_constant = abap_false
           AND is_class    = abap_false.

      CASE lr_attri->name.
          " rendered by the caller (PREVIOUS as the next chain entry,
          " KERNEL_ERRID as its own line) or without information value
        WHEN `PREVIOUS` OR `TEXTID` OR `IS_RESUMABLE` OR `KERNEL_ERRID`.
          CONTINUE.
      ENDCASE.

      lv_name = lr_attri->name.
      " UNASSIGN + IS ASSIGNED, not sy-subrc - see unassign_data for the
      " release behaviour (#1937). INSIDE A LOOP the stale-subrc reading is
      " not just "skipped one attribute": a failed ASSIGN leaves the symbol
      " on the PREVIOUS iteration's attribute, so a stale 0 renders that
      " value under this attribute's name - a wrong value in the error dump,
      " which is the one place a reader has nothing else to go by
      UNASSIGN <comp>.
      ASSIGN val->(lv_name) TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      IF rtti_check_printable( <comp> ) = abap_false OR <comp> IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA temp12 TYPE z2ui5_cl_ifm_context=>ty_s_name_value.
      CLEAR temp12.
      temp12-n = lv_name.
      temp12-v = c_trim( |{ <comp> }| ).
      INSERT temp12 INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD ui5_get_msg_type.

    " A (abort) and X (exit) are the two SAP message types above E - a
    " BAPIRET2 or SYMSG row of either is an error, never an information.
    " Upper-cased and trimmed as msg_get_type_rank does: a lower case `e`
    " was an information
    DATA temp13 TYPE string.
    temp13 = val.
    DATA temp1 TYPE string.
    temp1 = to_upper( c_trim( temp13 ) ).
    CASE temp1.
      WHEN `E` OR `A` OR `X`.
        result = cs_ui5_msg_type-e.
      WHEN `S`.
        result = cs_ui5_msg_type-s.
      WHEN `W`.
        result = cs_ui5_msg_type-w.
      WHEN OTHERS.
        result = cs_ui5_msg_type-i.
    ENDCASE.

  ENDMETHOD.

  METHOD rtti_check_type_exists.

    DATA lv_name TYPE string.

    IF val IS INITIAL.
      RETURN.
    ENDIF.

    " upper case, as rtti_describe_by_name and rtti_check_class_exists ask
    lv_name = to_upper( val ).
    " the non-functional form: an unknown name comes back as sy-subrc,
    " where the functional one ends in a classic exception
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = lv_name
                                         EXCEPTIONS type_not_found = 1
                                                    OTHERS         = 2 ).
    DATA temp4 TYPE xsdboolean.
    temp4 = boolc( sy-subrc = 0 ).
    result = temp4.

  ENDMETHOD.

  METHOD rtti_create_tab_by_name.

    " type_not_found is a classic exception: called functionally, an unknown
    " name ends in a short dump no CATCH stops - so it is handled here and
    " the caller gets an unbound reference instead
    DATA lo_type TYPE REF TO cl_abap_typedescr.
    " upper case, as rtti_describe_by_name and rtti_check_class_exists ask
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = to_upper( val )
                                         RECEIVING  p_descr_ref    = lo_type
                                         EXCEPTIONS type_not_found = 1
                                                    OTHERS         = 2 ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    " a class or an interface of that name is no data type
    DATA temp14 TYPE REF TO cl_abap_datadescr.
    DATA temp15 TYPE abap_bool.
    TRY.
        temp14 ?= lo_type.
        temp15 = boolc( temp14 IS BOUND ).
      CATCH cx_sy_move_cast_error.
        temp15 = abap_false.
    ENDTRY.
    IF temp15 = abap_false.
      RETURN.
    ENDIF.
    DATA temp16 TYPE REF TO cl_abap_datadescr.
    temp16 ?= lo_type.
    DATA data_desc LIKE temp16.
    data_desc = temp16.
    DATA gr_dyntable_typ TYPE REF TO cl_abap_tabledescr.
    gr_dyntable_typ = cl_abap_tabledescr=>create( data_desc ).
    CREATE DATA result TYPE HANDLE gr_dyntable_typ.

  ENDMETHOD.

  METHOD rtti_describe_by_data_ref.

    " see the declaration: the one place this call is written
    cl_abap_typedescr=>describe_by_data_ref( EXPORTING  p_data_ref           = val
                                             RECEIVING  p_descr_ref          = result
                                             EXCEPTIONS reference_is_initial = 1
                                                        OTHERS               = 2 ).
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD c_starts_with.

    DATA temp17 TYPE string.
    temp17 = val.
    DATA lv_val LIKE temp17.
    lv_val = temp17.
    DATA temp18 TYPE string.
    temp18 = prefix.
    DATA lv_prefix LIKE temp18.
    lv_prefix = temp18.
    DATA lv_len TYPE i.
    lv_len = strlen( lv_prefix ).

    IF strlen( lv_val ) < lv_len.
      result = abap_false.
      RETURN.
    ENDIF.

    DATA temp5 TYPE xsdboolean.
    temp5 = boolc( lv_val(lv_len) = lv_prefix ).
    result = temp5.

  ENDMETHOD.

  METHOD rtti_check_typekind_number.

    CASE val.
      WHEN cl_abap_typedescr=>typekind_int
          OR cl_abap_typedescr=>typekind_int1
          OR cl_abap_typedescr=>typekind_int2
          OR cl_abap_typedescr=>typekind_packed
          OR cl_abap_typedescr=>typekind_float
          OR cl_abap_typedescr=>typekind_decfloat16
          OR cl_abap_typedescr=>typekind_decfloat34
          OR `8`.
        result = abap_true.
    ENDCASE.

  ENDMETHOD.

  METHOD time_get_stampl_by_date_time.

    DATA lv_tz TYPE c LENGTH 6.
    " no date and no time is no time stamp - and no error
    IF date IS INITIAL AND time IS INITIAL.
      RETURN.
    ENDIF.
    lv_tz = time_get_zone_local( ).
    " 4: no zone, read as UTC; 8: the zone is not in TTZZ, 12: date or time
    " is no valid one - as time_stampl_from_tz
    CONVERT DATE date TIME time INTO TIME STAMP result TIME ZONE lv_tz.
    IF sy-subrc >= 8.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |TIME_GET_STAMPL_BY_DATE_TIME: { date } { time } cannot be converted from time zone { lv_tz } (sy-subrc { sy-subrc })|.
    ENDIF.

  ENDMETHOD.

  METHOD conv_string_to_date.

    DATA lt_val_groups TYPE string_table.
    DATA lt_fmt_groups TYPE string_table.
    DATA lv_group      TYPE string.
    DATA lv_index      TYPE i.

    DATA temp19 TYPE string.
    temp19 = val.
    DATA lv_val LIKE temp19.
    lv_val = temp19.
    DATA temp20 TYPE string.
    temp20 = format.
    DATA lv_fmt LIKE temp20.
    lv_fmt = temp20.

    " the digits of the value, all of them and in their runs
    DATA lv_clean TYPE string.
    lv_clean = ``.
    DATA lv_i TYPE i.
    lv_i = 0.
    WHILE lv_i < strlen( lv_val ).
      DATA lv_c TYPE string.
      lv_c = lv_val+lv_i(1).
      IF lv_c >= `0` AND lv_c <= `9`.
        lv_clean = lv_clean && lv_c.
        lv_group = lv_group && lv_c.
      ELSEIF lv_group IS NOT INITIAL.
        INSERT lv_group INTO TABLE lt_val_groups.
        CLEAR lv_group.
      ENDIF.
      lv_i = lv_i + 1.
    ENDWHILE.
    IF lv_group IS NOT INITIAL.
      INSERT lv_group INTO TABLE lt_val_groups.
      CLEAR lv_group.
    ENDIF.

    " the letters of the format, all of them and in runs of one letter
    DATA lv_fmt_clean TYPE string.
    lv_fmt_clean = ``.
    lv_i = 0.
    WHILE lv_i < strlen( lv_fmt ).
      lv_c = lv_fmt+lv_i(1).
      IF lv_c = `Y` OR lv_c = `M` OR lv_c = `D`.
        lv_fmt_clean = lv_fmt_clean && lv_c.
        IF lv_group IS NOT INITIAL AND lv_group(1) <> lv_c.
          INSERT lv_group INTO TABLE lt_fmt_groups.
          CLEAR lv_group.
        ENDIF.
        lv_group = lv_group && lv_c.
      ELSEIF lv_group IS NOT INITIAL.
        INSERT lv_group INTO TABLE lt_fmt_groups.
        CLEAR lv_group.
      ENDIF.
      lv_i = lv_i + 1.
    ENDWHILE.
    IF lv_group IS NOT INITIAL.
      INSERT lv_group INTO TABLE lt_fmt_groups.
    ENDIF.

    DATA lv_year TYPE string.
    lv_year  = ``.
    DATA lv_month TYPE string.
    lv_month = ``.
    DATA lv_day TYPE string.
    lv_day   = ``.

    " a value written with separators is read by its parts, in the order
    " the format names them: `5.3.2024` is the 5th of March, and a time
    " behind the date (`5.3.2024 10:30`) is left out. Read digit by digit,
    " the first value came out as an initial date and the second as the
    " year 2410. A day or a month may have one digit, a year its full
    " length; a part longer than the format allows is no date
    IF lines( lt_val_groups ) > 1 AND lines( lt_val_groups ) >= lines( lt_fmt_groups ).
      DATA temp21 LIKE LINE OF lt_fmt_groups.
      DATA lr_fmt LIKE REF TO temp21.
      LOOP AT lt_fmt_groups REFERENCE INTO lr_fmt.
        lv_index = lv_index + 1.
        FIELD-SYMBOLS <temp22> LIKE LINE OF lt_val_groups.
        DATA temp23 LIKE sy-tabix.
        temp23 = sy-tabix.
        READ TABLE lt_val_groups INDEX lv_index ASSIGNING <temp22>.
        sy-tabix = temp23.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        lv_group = <temp22>.
        DATA lv_len TYPE i.
        lv_len = strlen( lr_fmt->* ).
        " one letter for the day or the month (`D.M.YYYY`, `M/D/YYYY`) is
        " the format without leading zeros: its part has one or two digits,
        " else the 15th and the months from October on were no date
        DATA lv_len_max LIKE lv_len.
        lv_len_max = lv_len.
        IF lr_fmt->*(1) <> `Y` AND lv_len_max < 2.
          lv_len_max = 2.
        ENDIF.
        IF strlen( lv_group ) > lv_len_max OR ( lr_fmt->*(1) = `Y` AND strlen( lv_group ) < lv_len ).
          RETURN.
        ENDIF.
        WHILE strlen( lv_group ) < lv_len.
          lv_group = `0` && lv_group.
        ENDWHILE.
        " a letter the format names twice (`DD.MM.YYYY HH:MM`) counts once
        CASE lr_fmt->*(1).
          WHEN `Y`.
            IF lv_year IS INITIAL.
              lv_year = lv_group.
            ENDIF.
          WHEN `M`.
            IF lv_month IS INITIAL.
              lv_month = lv_group.
            ENDIF.
          WHEN `D`.
            IF lv_day IS INITIAL.
              lv_day = lv_group.
            ENDIF.
        ENDCASE.
      ENDLOOP.
    ELSE.

      " fewer digits than the format asks for: no date, instead of reading
      " behind the end of the value
      IF strlen( lv_clean ) < strlen( lv_fmt_clean ).
        RETURN.
      ENDIF.

      DATA lv_pos TYPE i.
      lv_pos = 0.
      lv_i = 0.
      WHILE lv_i < strlen( lv_fmt_clean ).
        lv_c = lv_fmt_clean+lv_i(1).
        CASE lv_c.
          WHEN `Y`.
            lv_year = lv_year && lv_clean+lv_pos(1).
          WHEN `M`.
            lv_month = lv_month && lv_clean+lv_pos(1).
          WHEN `D`.
            lv_day = lv_day && lv_clean+lv_pos(1).
        ENDCASE.
        lv_pos = lv_pos + 1.
        lv_i = lv_i + 1.
      ENDWHILE.

    ENDIF.

    " the date field is year, month and day at fixed places: a month or a
    " day of one digit (format `D.M.YYYY`) gets its zero, and a format
    " without all three, or with a year of two digits, gives no date -
    " joined as read, `5.3.2024` came out as the field `202435  `
    IF strlen( lv_month ) = 1.
      lv_month = `0` && lv_month.
    ENDIF.
    IF strlen( lv_day ) = 1.
      lv_day = `0` && lv_day.
    ENDIF.
    IF strlen( lv_year ) <> 4 OR strlen( lv_month ) <> 2 OR strlen( lv_day ) <> 2.
      RETURN.
    ENDIF.

    result = lv_year && lv_month && lv_day.

  ENDMETHOD.

  METHOD ui5_msg_box_format.

    DATA lt_msg TYPE z2ui5_cl_ifm_context=>ty_t_msg.
    lt_msg = msg_get_t( val ).

    " a structure that carries none of the message components maps to an
    " entry with no text at all - that is not a message, it is data, and it
    " used to reach the box as a popup with a blank line in it. Dropping it
    " here is what lets `skip` mean "nothing in here is a message" and lets
    " the caller fall back to ui5_data_box_format( )
    DELETE lt_msg WHERE text IS INITIAL.

    DATA lv_lines TYPE i.
    lv_lines = lines( lt_msg ).

    IF lv_lines = 0.
      result-skip = abap_true.
      RETURN.
    ENDIF.

    " the box takes its type/title from the MOST SEVERE message, also when
    " several are collapsed into one box below: a warning followed by an
    " error is an error box (it took the first message's type until
    " 2026-10, which opened [W, E] as a warning). Error over warning over
    " success and information, which rank the same - the first of them wins
    DATA lv_type TYPE string.
    lv_type = ``.
    DATA lv_rank TYPE i.
    lv_rank = -1.
    DATA temp24 LIKE LINE OF lt_msg.
    DATA lr_type LIKE REF TO temp24.
    LOOP AT lt_msg REFERENCE INTO lr_type.
      DATA lv_type_row TYPE string.
      lv_type_row = ui5_get_msg_type( lr_type->type ).
      DATA temp25 TYPE i.
      IF lv_type_row = cs_ui5_msg_type-e.
        temp25 = 2.
      ELSEIF lv_type_row = cs_ui5_msg_type-w.
        temp25 = 1.
      ELSE.
        temp25 = 0.
      ENDIF.
      DATA lv_rank_row LIKE temp25.
      lv_rank_row = temp25.
      IF lv_rank_row > lv_rank.
        lv_rank = lv_rank_row.
        lv_type = lv_type_row.
      ENDIF.
    ENDLOOP.
    result-title = lv_type.
    result-type  = to_lower( lv_type ).

    IF lv_lines = 1.
      FIELD-SYMBOLS <temp26> LIKE LINE OF lt_msg.
      DATA temp27 LIKE sy-tabix.
      temp27 = sy-tabix.
      READ TABLE lt_msg INDEX 1 ASSIGNING <temp26>.
      sy-tabix = temp27.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      result-text = <temp26>-text.
      RETURN.
    ENDIF.

    " several messages: a counting headline plus every text as a bullet. No
    " blank around it - the box shows the text as written, and the template
    " used to carry one on either side
    result-text = |{ lv_lines } Messages found:|.
    DATA lt_detail_items TYPE string_table.
    " the texts are data inside markup, escaped like every sibling renderer
    " escapes its values: unescaped, `Enter a value for <MATNR>` lost its
    " token to the frontend sanitizer, which drops an unknown element
    DATA temp28 LIKE LINE OF lt_msg.
    DATA lr_msg LIKE REF TO temp28.
    LOOP AT lt_msg REFERENCE INTO lr_msg.
      DATA temp29 LIKE LINE OF lt_detail_items.
      temp29 = |<li>{ c_escape_html( lr_msg->text ) }</li>|.
      INSERT temp29 INTO TABLE lt_detail_items.
    ENDLOOP.
    result-details = html_get_list( lt_detail_items ).

  ENDMETHOD.

  METHOD ui5_data_box_format.

    " a character value is its own text, whatever is in it - an empty one
    " included, which is the shape message_box_display( lv_text ) has always
    " had and is not this method's to change
    IF rtti_check_clike( val ) = abap_true.
      IF html_check( val ) = abap_true.
        " markup in the box text would be shown as the tags it is written
        " with - a message box renders its text as plain text and its
        " DETAILS as formatted text, so that is where HTML belongs. The
        " plain text behind it stays as the headline
        result-text    = html_get_plain( val ).
        result-details = val.
      ELSE.
        result-text = val.
      ENDIF.
      RETURN.
    ENDIF.

    " a number, a date, a hex value: shown the way the runtime writes it
    IF rtti_check_printable( val ) = abap_true.
      result-text = data_get_string( val ).
      RETURN.
    ENDIF.

    " complex data that is initial stays silent. A caller that hands over
    " the result table of a call it just made expects no box when the call
    " returned nothing
    IF val IS INITIAL.
      result-skip = abap_true.
      RETURN.
    ENDIF.

    result-text    = data_get_headline( val ).
    result-details = data_render( val   = val
                                  depth = 0 ).

    IF result-text IS INITIAL AND result-details IS INITIAL.
      result-skip = abap_true.
    ENDIF.

  ENDMETHOD.

  METHOD data_render.

    " the recursion stops here rather than in every branch below, and says
    " in the output that it did
    IF depth > cv_data_max_depth.
      result = `<em>...</em>`.
      RETURN.
    ENDIF.

    CASE rtti_get_type_kind( val ).
      WHEN cl_abap_datadescr=>typekind_table.
        result = data_render_tab( val   = val
                                  depth = depth ).
      WHEN cl_abap_datadescr=>typekind_struct1 OR cl_abap_datadescr=>typekind_struct2.
        result = data_render_struc( val   = val
                                    depth = depth ).
      WHEN cl_abap_datadescr=>typekind_oref.
        result = data_render_oref( val   = val
                                   depth = depth ).
      WHEN cl_abap_datadescr=>typekind_dref.
        result = data_render_dref( val   = val
                                   depth = depth ).
      WHEN OTHERS.
        result = c_escape_html( data_get_string( val ) ).
    ENDCASE.

  ENDMETHOD.

  METHOD data_render_tab.

    DATA lt_item TYPE string_table.
    DATA lv_no   TYPE i.

    FIELD-SYMBOLS <tab> TYPE ANY TABLE.

    " IS ASSIGNED, not sy-subrc - the unassign_data rule: on some releases a
    " successful ASSIGN leaves sy-subrc as it was, and the caller chain
    " (box_resolve -> ui5_msg_box_format's DELETE ... WHERE with no hit ->
    " here) arrives with a stale 4, which rendered "Table with N entries"
    " over an empty body. The symbol is declared fresh and assigned once
    ASSIGN val TO <tab>.
    IF <tab> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    FIELD-SYMBOLS <row> TYPE ANY.
    LOOP AT <tab> ASSIGNING <row>.
      lv_no = lv_no + 1.
      IF lv_no > cv_data_max_rows.
        DATA temp30 LIKE LINE OF lt_item.
        temp30 = |<li><em>... { lines( <tab> ) - cv_data_max_rows } more entries</em></li>|.
        INSERT temp30
               INTO TABLE lt_item.
        EXIT.
      ENDIF.
      DATA temp31 LIKE LINE OF lt_item.
      temp31 = |<li>{ data_render( val = <row>
depth = depth + 1 ) }</li>|.
      INSERT temp31 INTO TABLE lt_item.
    ENDLOOP.

    result = html_get_list( items   = lt_item
                            ordered = abap_true ).

  ENDMETHOD.

  METHOD data_render_struc.

    DATA lt_item TYPE string_table.
    " declared, not CONV string( ) - see error_get_attributes
    DATA lv_name TYPE string.

    FIELD-SYMBOLS <comp> TYPE any.

    TRY.
        DATA lt_attri TYPE abap_component_tab.
        lt_attri = rtti_get_t_attri_by_any( val ).
      CATCH cx_root.
        " a structure RTTI cannot describe still has a value - the caller
        " keeps the headline, the details stay empty
        RETURN.
    ENDTRY.

    DATA temp32 LIKE LINE OF lt_attri.
    DATA lr_attri LIKE REF TO temp32.
    LOOP AT lt_attri REFERENCE INTO lr_attri.
      lv_name = lr_attri->name.
      ASSIGN COMPONENT lv_name OF STRUCTURE val TO <comp>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      INSERT data_render_item( name  = lv_name
                               val   = <comp>
                               depth = depth ) INTO TABLE lt_item.
    ENDLOOP.

    result = html_get_list( lt_item ).

  ENDMETHOD.

  METHOD data_render_oref.

    DATA lo_obj  TYPE REF TO object.
    DATA lt_item TYPE string_table.
    " declared, not CONV string( ) - see error_get_attributes
    DATA lv_name TYPE string.

    FIELD-SYMBOLS <comp> TYPE any.

    TRY.
        lo_obj = val.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF lo_obj IS NOT BOUND.
      RETURN.
    ENDIF.

    " an exception carries its own text, and that text is the whole story -
    " its attributes are the placeholders that are already substituted in it
    result = data_get_exc_text( lo_obj ).
    IF result IS NOT INITIAL.
      result = c_escape_html( result ).
      RETURN.
    ENDIF.

    TRY.
        DATA lt_attri TYPE abap_attrdescr_tab.
        lt_attri = rtti_get_t_attri_by_oref( lo_obj ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    " the public state is what an object can show of itself; a constant is
    " the type's, not this instance's, and a class attribute is nobody's
    DATA temp33 LIKE LINE OF lt_attri.
    DATA lr_attri LIKE REF TO temp33.
    LOOP AT lt_attri REFERENCE INTO lr_attri      "#EC CI_SORTSEQ
         WHERE visibility  = cv_objectdescr_public
           AND is_constant = abap_false
           AND is_class    = abap_false.
      lv_name = lr_attri->name.
      " UNASSIGN + IS ASSIGNED, not sy-subrc - the loop-carried case, see
      " error_get_attributes for why the difference matters here
      UNASSIGN <comp>.
      ASSIGN lo_obj->(lv_name) TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      INSERT data_render_item( name  = lv_name
                               val   = <comp>
                               depth = depth ) INTO TABLE lt_item.
    ENDLOOP.

    result = html_get_list( lt_item ).

  ENDMETHOD.

  METHOD data_render_dref.

    DATA lr_data TYPE REF TO data.

    FIELD-SYMBOLS <val> TYPE any.

    TRY.
        lr_data = val.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    IF lr_data IS NOT BOUND.
      RETURN.
    ENDIF.

    " IS ASSIGNED, not sy-subrc - see data_render_tab and unassign_data
    ASSIGN lr_data->* TO <val>.
    IF <val> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    " a reference is no level of its own for the reader, but it is one for
    " the recursion: a structure that points at itself would otherwise
    " never reach the depth limit
    result = data_render( val   = <val>
                          depth = depth + 1 ).

  ENDMETHOD.

  METHOD data_render_item.

    DATA lv_val TYPE string.
    lv_val = data_render( val   = val
                                depth = depth + 1 ).

    result = |<li><strong>{ c_escape_html( name ) }</strong>: { lv_val }</li>|.

  ENDMETHOD.

  METHOD data_get_headline.

    FIELD-SYMBOLS <tab> TYPE ANY TABLE.

    CASE rtti_get_type_kind( val ).

      WHEN cl_abap_datadescr=>typekind_table.
        " guarded like data_render_tab, and for the same caller chain: a
        " table the ASSIGN cannot take leaves the symbol unassigned, and
        " lines( ) on it is a GETWA_NOT_ASSIGNED dump - the headline of a
        " message box is no reason to end a request. No headline then; the
        " box falls back the way it does for an undescribable structure
        ASSIGN val TO <tab>.
        IF <tab> IS NOT ASSIGNED.
          RETURN.
        ENDIF.
        DATA lv_lines TYPE i.
        lv_lines = lines( <tab> ).
        IF lv_lines = 1.
          result = `Table with 1 entry`.
        ELSE.
          result = |Table with { lv_lines } entries|.
        ENDIF.

      WHEN cl_abap_datadescr=>typekind_struct1 OR cl_abap_datadescr=>typekind_struct2.
        TRY.
            DATA lt_attri TYPE abap_component_tab.
            lt_attri = rtti_get_t_attri_by_any( val ).
            result = |Structure with { lines( lt_attri ) } fields|.
          CATCH cx_root.
            result = `Structure`.
        ENDTRY.

      WHEN cl_abap_datadescr=>typekind_oref.
        DATA lo_obj TYPE REF TO object.
        TRY.
            lo_obj = val.
            result = |Object { rtti_get_classname_by_ref( lo_obj ) }|.
          CATCH cx_root.
            result = `Object`.
        ENDTRY.

      WHEN OTHERS.
        result = `Data`.

    ENDCASE.

  ENDMETHOD.

  METHOD data_get_string.

    " the plain assignment is what turns an elementary value into its text
    " - the same trick get_comp_str( ) uses. A value the runtime refuses to
    " convert must not be the reason a box does not appear
    TRY.
        " a number through a string template: the assignment puts the sign
        " BEHIND it - -5 came out as `5-`, a packed -12.50 as `12.50-`
        IF rtti_check_typekind_number( rtti_get_type_kind( val ) ) = abap_true.
          result = |{ val }|.
        ELSE.
          result = val.
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    " a number reaches a character target right-aligned in the length its
    " type needs (` 12` for an i on some runtimes), and a CHAR field brings
    " its padding along - neither is what the value says
    result = c_trim( result ).

  ENDMETHOD.

  METHOD data_get_exc_text.

    TRY.
        DATA temp34 TYPE REF TO cx_root.
        temp34 ?= val.
        result = temp34->get_text( ).
      CATCH cx_root ##NO_HANDLER.
        " not an exception, or one that cannot render itself
    ENDTRY.

  ENDMETHOD.

  METHOD html_get_list.

    IF items IS INITIAL.
      RETURN.
    ENDIF.

    IF ordered = abap_true.
      result = |<ol>{ concat_lines_of( items ) }</ol>|.
    ELSE.
      result = |<ul>{ concat_lines_of( items ) }</ul>|.
    ENDIF.

  ENDMETHOD.

  METHOD html_check.

    " a closing tag is the one shape a business text does not produce by
    " accident; the void elements are the ones that have none. Each name
    " ends at a tag boundary: a bare CS `<br` took `Betrag <Brutto> fehlt`
    " (and `<hrs>`, `<image_id>`) for markup, and the box then cut the
    " placeholder out of the text. Case ignored, so `</DIV>` and `<BR/>`
    " count as well
    DATA temp6 TYPE xsdboolean.
    temp6 = boolc( find( val = val
regex = `</[a-z]|<(br|hr|img)([\s/>]|$)`
case = abap_false ) >= 0 ).
    result = temp6 ##REGEX_POSIX.

  ENDMETHOD.

  METHOD html_get_plain.

    " one pass over the text: every tag becomes a blank (so that
    " `<td>a</td><td>b</td>` does not read as `ab`), and an unclosed tag
    " takes the rest of the text with it. The loop this used to be re-sliced
    " the remainder once per tag - quadratic over a long body, in the path
    " that renders an HTML message for the box. A tag starts with a letter,
    " `/` or `!` after its `<` and holds no other `<`: a `<` of the text
    " (`1 < 2<br>3`) ran to the `>` of the next tag and took the text
    " between with it, and the cut below took everything after it
    result = val.
    result = replace( val   = result
                      regex = `<[a-zA-Z/!][^<>]*>`
                      with  = ` `
                      occ   = 0 ) ##REGEX_POSIX.
    DATA lv_open TYPE i.
    lv_open = find( val   = result
                          regex = `<[a-zA-Z/!][^>]*$` ) ##REGEX_POSIX.
    IF lv_open >= 0.
      result = |{ substring( val = result
                             len = lv_open ) } |.
    ENDIF.

    " the entities the stripped text would otherwise show as written
    result = replace( val = result sub = `&nbsp;` with = ` ` occ = 0 ).
    result = replace( val = result sub = `&lt;` with = `<` occ = 0 ).
    result = replace( val = result sub = `&gt;` with = `>` occ = 0 ).
    result = replace( val = result sub = `&amp;` with = `&` occ = 0 ).
    result = condense( result ).

    IF strlen( result ) > cv_data_max_text.
      result = |{ substring( val = result
                             len = cv_data_max_text ) }...|.
    ENDIF.

  ENDMETHOD.

  METHOD rtti_check_table_standard.

    DATA lo_type TYPE REF TO cl_abap_typedescr.
    lo_type = rtti_describe_by_data_ref( val ).
    IF lo_type IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        IF lo_type->kind <> cl_abap_typedescr=>kind_table.
          RETURN.
        ENDIF.
        DATA temp35 TYPE REF TO cl_abap_tabledescr.
        temp35 ?= lo_type.
        DATA temp7 TYPE xsdboolean.
        temp7 = boolc( temp35->table_kind = cl_abap_tabledescr=>tablekind_std ).
        result = temp7.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD rtti_get_flat_components.

    DATA lo_type TYPE REF TO cl_abap_typedescr.
    lo_type = rtti_describe_by_data_ref( val ).
    IF lo_type IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        IF lo_type->kind = cl_abap_typedescr=>kind_table.
          " a table of any kind: the row type is all that is asked here, and
          " a sorted or a hashed table has the same one. The answer was
          " empty for them until 2026-12, so a keyed table of thousands of
          " rows took the general road of its caller, or the caller asked
          " through a line of the table. What the answer does NOT say is
          " the table kind - a caller that types a field symbol for a
          " standard table asks rtti_check_table_standard
          DATA temp36 TYPE REF TO cl_abap_tabledescr.
          temp36 ?= lo_type.
          lo_type = temp36->get_table_line_type( ).
        ENDIF.
        IF lo_type->kind <> cl_abap_typedescr=>kind_struct.
          RETURN.
        ENDIF.
        " the included view, not get_components( ): an include arrives
        " there as ONE component (as_include) that no cell can be read
        " by, and a row type with an include - an append, a reuse
        " structure, a DDIC table's .INCLUDE - is what many bound tables
        " are made of. The view lists every field under the name
        " ASSIGN COMPONENT takes, suffix applied and nested includes
        " resolved, and it is the very call ajson's convert_struc makes -
        " so the names are ajson's on every release, by construction. A
        " NESTED structure stays one component of a structure kind and
        " ends the fast path below, as before
        DATA temp37 TYPE REF TO cl_abap_structdescr.
        temp37 ?= lo_type.
        DATA lt_comp TYPE abap_component_view_tab.
        lt_comp = temp37->get_included_view( ).
        DATA temp38 LIKE LINE OF lt_comp.
        DATA lr_comp LIKE REF TO temp38.
        LOOP AT lt_comp REFERENCE INTO lr_comp.
          DATA temp39 TYPE ty_s_flat_comp.
          CLEAR temp39.
          temp39-name = lr_comp->name.
          DATA ls_flat LIKE temp39.
          ls_flat = temp39.
          IF lr_comp->type->kind <> cl_abap_typedescr=>kind_elem.
            CLEAR result.
            RETURN.
          ENDIF.
          ls_flat-json_kind = rtti_get_json_kind( lr_comp->type ).
          IF ls_flat-json_kind IS INITIAL.
            CLEAR result.
            RETURN.
          ENDIF.
          INSERT ls_flat INTO TABLE result.
        ENDLOOP.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD rtti_get_json_kind.

    " the same distinctions ajson's lcl_abap_to_json=>convert_value
    " makes, in the same order - a boolean by its type name first, so an
    " abap_bool (a CHAR 1) is not a string
    CASE val->absolute_name.
      WHEN `\TYPE-POOL=ABAP\TYPE=ABAP_BOOL` OR `\TYPE=ABAP_BOOLEAN` OR `\TYPE=XSDBOOLEAN`
          OR `\TYPE=FLAG` OR `\TYPE=XFELD`.
        result = `B`.
        RETURN.
      WHEN `\TYPE=TIMESTAMP`.
        result = `U`.
        RETURN.
      WHEN `\TYPE=TIMESTAMPL`.
        result = `L`.
        RETURN.
    ENDCASE.
    CASE val->type_kind.
      WHEN cl_abap_typedescr=>typekind_char OR cl_abap_typedescr=>typekind_num
          OR cl_abap_typedescr=>typekind_string OR cl_abap_typedescr=>typekind_hex
          OR cl_abap_typedescr=>typekind_xstring.
        result = `S`.
      WHEN cl_abap_typedescr=>typekind_date.
        result = `D`.
      WHEN cl_abap_typedescr=>typekind_time.
        result = `T`.
      WHEN cl_abap_typedescr=>typekind_int OR cl_abap_typedescr=>typekind_int1
          OR cl_abap_typedescr=>typekind_int2 OR cl_abap_typedescr=>typekind_float
          OR cl_abap_typedescr=>typekind_packed OR cl_abap_typedescr=>typekind_decfloat16
          OR cl_abap_typedescr=>typekind_decfloat34 OR `8`.
        " `8`: typekind_int8, a constant lower releases do not have
        DATA temp40 TYPE z2ui5_cl_ifm_context=>ty_s_flat_comp-json_kind.
        IF rtti_check_wide_number( val ) = abap_true.
          temp40 = `P`.
        ELSE.
          temp40 = `N`.
        ENDIF.
        result = temp40.
    ENDCASE.

  ENDMETHOD.

  METHOD rtti_check_wide_number.

    CASE val->type_kind.
      WHEN cl_abap_typedescr=>typekind_packed.
        " 2n - 1 digits in n bytes: 8 bytes hold 15, 9 bytes 17. A
        " timestamp is wide by length and travels as ISO text - by name, as
        " ajson tells it apart
        DATA temp8 TYPE xsdboolean.
        temp8 = boolc( val->length > 8
AND val->absolute_name <> `\TYPE=TIMESTAMPL` ).
        result = temp8.
      WHEN cl_abap_typedescr=>typekind_decfloat16 OR cl_abap_typedescr=>typekind_decfloat34 OR `8`.
        " `8`: typekind_int8, a constant lower releases do not have
        result = abap_true.
    ENDCASE.

  ENDMETHOD.

  " ========== String Extras ==========

  " ========== Number Formatting ==========

  " ========== i18n / Text Resolution ==========

  " ========== Itab Extras ==========

  " ========== Validation Helpers ==========

  METHOD check_is_date_valid.
    DATA lv_date  TYPE d.
    DATA lv_str   TYPE string.
    DATA lv_year  TYPE i.
    DATA lv_month TYPE i.
    DATA lv_day   TYPE i.
    DATA lv_max   TYPE i.
    DATA lv_fmt   TYPE string.

    " digits written in one run are the date and nothing else: one digit
    " more than the format has letters (`202403151` for YYYYMMDD) is no
    " date. conv_string_to_date reads the first eight and drops the rest,
    " as it does with a time behind a date
    DATA temp41 TYPE string.
    temp41 = val.
    lv_str = condense( temp41 ).
    IF lv_str IS NOT INITIAL AND lv_str CO `0123456789`.
      lv_fmt = format.
      lv_max = count( val = lv_fmt
                      sub = `Y` )
             + count( val = lv_fmt
                      sub = `M` )
             + count( val = lv_fmt
                      sub = `D` ).
      IF strlen( lv_str ) > lv_max.
        RETURN.
      ENDIF.
    ENDIF.

    TRY.
        lv_date = conv_string_to_date( val    = val
                                       format = format ).
      CATCH cx_root.
        RETURN.
    ENDTRY.

    " a date field takes any eight characters - `20240230` is as welcome as
    " `20240229`, nothing checks the calendar on assignment. So the month
    " and the day are checked here
    lv_str = lv_date.
    IF strlen( lv_str ) <> 8 OR lv_str CN `0123456789`.
      RETURN.
    ENDIF.
    lv_year  = lv_str(4).
    lv_month = lv_str+4(2).
    lv_day   = lv_str+6(2).
    IF lv_year < 1 OR lv_month < 1 OR lv_month > 12 OR lv_day < 1.
      RETURN.
    ENDIF.

    CASE lv_month.
      WHEN 4 OR 6 OR 9 OR 11.
        lv_max = 30.
      WHEN 2.
        IF ( lv_year MOD 4 = 0 AND lv_year MOD 100 <> 0 ) OR lv_year MOD 400 = 0.
          lv_max = 29.
        ELSE.
          lv_max = 28.
        ENDIF.
      WHEN OTHERS.
        lv_max = 31.
    ENDCASE.

    DATA temp9 TYPE xsdboolean.
    temp9 = boolc( lv_day <= lv_max ).
    result = temp9.
  ENDMETHOD.

  " ========== Deep Comparison ==========

  " ========== Stopwatch ==========

  " ========== Authorization Check ==========

  " ========== Enum/Domain Helpers ==========

  " ========== Deep Field Access ==========

  " ========== BAL Extensions ==========

  " ========== Transport Extensions ==========

  " ========== Lock Extensions ==========

  " ========== Number Range ==========

  " ========== Change Documents ==========

  " ========== Background Job ==========

  " ========== Email ==========

  METHOD context_get_user_tech.

    TRY.

        DATA temp42 TYPE string.
        CLEAR temp42.
        DATA lv_result LIKE temp42.
        lv_result = temp42.
        DATA lv_class TYPE string.
        lv_class = `CL_ABAP_CONTEXT_INFO`.

        IF check_abap_cloud( ) IS NOT INITIAL.
          CALL METHOD (lv_class)=>(`GET_USER_TECHNICAL_NAME`)
            RECEIVING
              rv_technical_name = lv_result.
        ELSE.
          " the technical name, as the cloud branch answers it - this branch
          " asked for the business partner id, which is another value and
          " needs a class that older releases do not have
          lv_result = sy-uname.
        ENDIF.

        result = lv_result.

        DATA x TYPE REF TO cx_root.
      CATCH cx_root INTO x.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            previous = x.
    ENDTRY.

  ENDMETHOD.

  METHOD check_abap_cloud.

    IF gv_check_cloud_cached = abap_true.
      result = gv_check_cloud.
      RETURN.
    ENDIF.

    TRY.
        cl_abap_typedescr=>describe_by_name( `T100` ).
        gv_check_cloud = abap_false.
      CATCH cx_root.
        gv_check_cloud = abap_true.
    ENDTRY.
    gv_check_cloud_cached = abap_true.
    result = gv_check_cloud.

  ENDMETHOD.

  METHOD sy_get.

    result-datum = sy-datum.
    result-uzeit = sy-uzeit.
    result-uname = sy-uname.
    result-sysid = sy-sysid.
    result-saprl = sy-saprl.

  ENDMETHOD.

  METHOD uuid_get_c32.
    DATA lv_uuid      TYPE c LENGTH 32.
    DATA lv_classname TYPE string.
    DATA lv_fm        TYPE string.

    TRY.

        TRY.

            lv_classname = `CL_SYSTEM_UUID`.
            CALL METHOD (lv_classname)=>if_system_uuid_static~create_uuid_c32
              RECEIVING
                uuid = lv_uuid.

          CATCH cx_root.

            lv_fm = `GUID_CREATE`.
            " error_message: a message the module sends would otherwise end
            " the request, which no CATCH reaches
            CALL FUNCTION lv_fm
              IMPORTING
                ev_guid_32    = lv_uuid
              EXCEPTIONS
                error_message = 1
                OTHERS        = 2.
            IF sy-subrc <> 0.
              RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
                EXPORTING
                  val = `GUID_CREATE_FAILED`.
            ENDIF.

        ENDTRY.

        result = lv_uuid.

        DATA lx_uuid TYPE REF TO cx_root.
      CATCH cx_root INTO lx_uuid.
        " both UUID mechanisms failed - raise the framework exception so the
        " consumer's single top-level catch can turn it into a handled error.
        " ASSERT would raise the uncatchable ASSERTION_FAILED and bypass that
        " catch (short dump instead of a handled error response).
        " z2ui5_cx_ifm_error reads a uuid when it renders its full report,
        " so a renderer running while the raise below is on its way would
        " re-enter this method. gv_uuid_failed makes that nested call return an
        " empty UUID instead of raising again.
        IF gv_uuid_failed = abap_true.
          RETURN.
        ENDIF.
        gv_uuid_failed = abap_true.
        TRY.
            RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
              EXPORTING
                val = lx_uuid.
          CLEANUP.
            CLEAR gv_uuid_failed.
        ENDTRY.
    ENDTRY.
  ENDMETHOD.

  METHOD context_get_sy.

    MOVE-CORRESPONDING sy TO result.

  ENDMETHOD.

  METHOD msg_get_type_rank.

    DATA temp43 TYPE string.
    temp43 = val.
    DATA temp1 TYPE string.
    temp1 = to_upper( c_trim( temp43 ) ).
    CASE temp1.
      WHEN `E` OR `A` OR `X`.
        result = 4.
      WHEN `W`.
        result = 3.
      WHEN `S`.
        result = 2.
      WHEN `I`.
        result = 1.
      WHEN OTHERS.
        result = 0.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_get_internal.

    CASE rtti_get_type_kind( val ).

      WHEN cl_abap_datadescr=>typekind_table.
        FIELD-SYMBOLS <tab> TYPE ANY TABLE.
        " guarded like data_render_tab and data_get_headline - handing an
        " UNASSIGNED symbol to the method below is a GETWA_NOT_ASSIGNED
        " dump. No messages then, which is what "nothing in here is a
        " message" means to the caller: it falls back to the data renderer
        ASSIGN val TO <tab>.
        IF <tab> IS NOT ASSIGNED.
          RETURN.
        ENDIF.
        result = msg_get_internal_tab( <tab> ).

      WHEN cl_abap_datadescr=>typekind_struct1 OR cl_abap_datadescr=>typekind_struct2.

        IF val IS INITIAL.
          RETURN.
        ENDIF.

        IF iv_check_rap = abap_true AND check_is_rap_struct( val ) = abap_true.
          result = msg_get_rap( val ).
          RETURN.
        ENDIF.

        DATA lt_attri TYPE abap_component_tab.
        lt_attri = rtti_get_t_attri_by_any( val ).

        DATA temp44 TYPE ty_s_msg.
        CLEAR temp44.
        DATA ls_result LIKE temp44.
        ls_result = temp44.
        DATA temp45 LIKE LINE OF lt_attri.
        DATA ls_attri LIKE REF TO temp45.
        LOOP AT lt_attri REFERENCE INTO ls_attri.
          FIELD-SYMBOLS <comp> TYPE any.
          ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO <comp>.
          IF sy-subrc <> 0.
            CONTINUE.
          ENDIF.

          " only an ITEM that can HOLD messages is the envelope's payload -
          " a table, a structure or an object (the BALI item). A plain
          " ITEM field (a position number) became the whole message and
          " dropped the structure's other fields
          IF ls_attri->name = `ITEM` AND check_msg_container( <comp> ) = abap_true.
            result = msg_get_internal( <comp> ).
            RETURN.
          ENDIF.
          ls_result = msg_map( name = ls_attri->name
                               val  = <comp>
                               msg  = ls_result ).

        ENDLOOP.
        " a T100 message is a class AND a number. A component called ID
        " alone is the key column of any business row - built into a
        " message, it gave `I:0001:` (a missing class still answers a text)
        " and the data never reached the data renderer it was meant for
        IF ls_result-text IS INITIAL AND ls_result-id IS NOT INITIAL AND ls_result-no IS NOT INITIAL.
          ls_result-id = to_upper( ls_result-id ).
          MESSAGE ID ls_result-id TYPE `I` NUMBER ls_result-no
                  WITH ls_result-v1 ls_result-v2 ls_result-v3 ls_result-v4
                  INTO ls_result-text.
        ENDIF.
        INSERT ls_result INTO TABLE result.

      WHEN cl_abap_datadescr=>typekind_oref.
        " an unbound reference carries no message - guarded like the struct
        " and table branches guard theirs. Unguarded it fell through the
        " three handlers of msg_get_by_oref into a describe on the null
        " reference, and message_box_display( unbound ) ended in a 500
        " instead of the documented silence
        IF val IS NOT INITIAL.
          result = msg_get_by_oref( val ).
        ENDIF.

      WHEN OTHERS.

        " skip an empty character value like the struct branch does -
        " otherwise msg_get_t's val2 fallback can never take over and the
        " caller renders a message box with blank text
        IF rtti_check_clike( val ) IS NOT INITIAL AND val IS NOT INITIAL.
          DATA temp46 TYPE z2ui5_cl_ifm_context=>ty_s_msg.
          CLEAR temp46.
          temp46-text = val.
          INSERT temp46 INTO TABLE result.
        ENDIF.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_get_by_oref.

    " four shapes, tried in turn and each on its own level - the nested
    " TRY/CATCH pyramid this used to be carried the attribute mapping twice,
    " three CATCH blocks deep, one fix away from drifting. Every attempt
    " that fails falls through to the next; the last one cannot fail
    " quietly, it maps whatever public attributes the object has

    " 1. an exception: its text, and its public attributes over it
    TRY.
        DATA temp47 TYPE REF TO cx_root.
        temp47 ?= val.
        DATA lx LIKE temp47.
        lx = temp47.
        DATA temp48 TYPE z2ui5_cl_ifm_context=>ty_s_msg.
        CLEAR temp48.
        temp48-type = `E`.
        temp48-text = lx->get_text( ).
        INSERT msg_get_by_oref_attri( io_obj = lx
                                      is_msg = temp48 ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    DATA obj TYPE REF TO object.
    obj = val.
    DATA lr_tab TYPE REF TO data.
    FIELD-SYMBOLS <tab> TYPE any.

    " 2. an application log (IF_BALI_LOG)
    TRY.
        CREATE DATA lr_tab TYPE (`if_bali_log=>ty_item_table`).
        ASSIGN lr_tab->* TO <tab>.
        CALL METHOD obj->(`IF_BALI_LOG~GET_ALL_ITEMS`)
          RECEIVING
            item_table = <tab>.
        INSERT LINES OF msg_get_internal( <tab> ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    " 3. a logger (ZIF_LOGGER)
    TRY.
        CREATE DATA lr_tab TYPE (`BAPIRETTAB`).
        ASSIGN lr_tab->* TO <tab>.
        CALL METHOD obj->(`ZIF_LOGGER~EXPORT_TO_TABLE`)
          RECEIVING
            rt_bapiret = <tab>.
        INSERT LINES OF msg_get_internal( <tab> ) INTO TABLE result.
        RETURN.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    " 4. any object: whatever public attributes carry a message part
    DATA temp49 TYPE z2ui5_cl_ifm_context=>ty_s_msg.
    CLEAR temp49.
    INSERT msg_get_by_oref_attri( io_obj = obj
                                  is_msg = temp49 ) INTO TABLE result.

  ENDMETHOD.

  METHOD msg_map.

    result = msg.

    " the name first: most components of a business structure are no
    " message component, and the type of their value need not be asked
    DATA lv_target TYPE string.
    lv_target = msg_map_target( name ).
    IF lv_target IS INITIAL.
      RETURN.
    ENDIF.

    " The value is a component of an ARBITRARY structure: msg_get_internal
    " walks whatever an app hands to message_box_display( ) and maps every
    " component BY NAME. A business structure with a component that happens
    " to be called TEXT, ID, TYPE or V1 and is a TABLE, a nested structure
    " or a reference is not a message part - and the assignments below are
    " no class-based exception for it, they are a MOVE type conflict
    " (OBJECTS_MOVE_NOT_SUPPORTED on a system, "table, no header line" in
    " the transpiled runtime). So the box that was supposed to REPORT a
    " problem was the crash: nothing between here and the app's own main( )
    " catches it, and the roundtrip ended as a 500.
    " Decided BEFORE anything is assigned, which is the same rule
    " z2ui5_cl_ui5_srv_model=>delta_apply_field follows for the same reason
    " - a runtime error cannot be caught after the fact. A skipped component
    " simply is not a message part: the entry ends up without a text,
    " ui5_msg_box_format drops it, and the caller falls back to the DATA
    " renderer, which shows the whole structure including that component
    IF rtti_check_printable( val ) = abap_false.
      RETURN.
    ENDIF.

    CASE lv_target.
      WHEN `ID`.
        result-id = val.
      WHEN `NO`.
        result-no = val.
      WHEN `TEXT`.
        result-text = val.
      WHEN `TYPE`.
        result-type = val.
      WHEN `V1`.
        result-v1 = val.
      WHEN `V2`.
        result-v2 = val.
      WHEN `V3`.
        result-v3 = val.
      WHEN `V4`.
        result-v4 = val.
      WHEN `TIMESTAMPL`.
        " the one target that is not a string: a printable but non-numeric
        " value (`2026-09-16 10:00` in a char field of that name) converts
        " into the packed timestamp with CX_SY_CONVERSION_NO_NUMBER, which
        " is catchable where the MOVE conflict above is not - caught, and
        " the entry keeps no timestamp rather than costing the whole box
        TRY.
            result-timestampl = val.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_map_target.

    CASE name.
      WHEN `ID` OR `MSGID` OR `ARBGB`.
        result = `ID`.
      WHEN `NO` OR `NUMBER` OR `MSGNO` OR `TXTNR`.
        result = `NO`.
      WHEN `MESSAGE` OR `TEXT`.
        result = `TEXT`.
      WHEN `TYPE` OR `MSGTY` OR `M_SEVERITY`.
        result = `TYPE`.
      WHEN `MESSAGE_V1` OR `MSGV1` OR `V1`.
        result = `V1`.
      WHEN `MESSAGE_V2` OR `MSGV2` OR `V2`.
        result = `V2`.
      WHEN `MESSAGE_V3` OR `MSGV3` OR `V3`.
        result = `V3`.
      WHEN `MESSAGE_V4` OR `MSGV4` OR `V4`.
        result = `V4`.
      WHEN `TIME_STMP`.
        result = `TIMESTAMPL`.
    ENDCASE.

  ENDMETHOD.

  METHOD msg_check_struct.

    " the questions msg_get_internal and msg_map ask of every component of
    " every row, asked once of the components of one row: the name and the
    " kind of a component are the same in every row of a table
    DATA temp50 TYPE abap_component_tab.
    temp50 = rtti_get_t_attri_by_any( val ).
    DATA temp3 LIKE LINE OF temp50.
    DATA lr_attri LIKE REF TO temp3.
    LOOP AT temp50 REFERENCE INTO lr_attri.
      FIELD-SYMBOLS <comp> TYPE any.
      ASSIGN COMPONENT lr_attri->name OF STRUCTURE val TO <comp>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF lr_attri->name = `ITEM` AND check_msg_container( <comp> ) = abap_true.
        result = abap_true.
        RETURN.
      ENDIF.
      IF msg_map_target( lr_attri->name ) IS NOT INITIAL AND rtti_check_printable( <comp> ) = abap_true.
        result = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD check_is_rap_struct.

    DATA lt_attri TYPE abap_component_tab.
    lt_attri = rtti_get_t_attri_by_any( val ).

    DATA temp51 LIKE LINE OF lt_attri.
    DATA ls_attri LIKE REF TO temp51.
    LOOP AT lt_attri REFERENCE INTO ls_attri.
      CASE ls_attri->name.
        WHEN `%MSG` OR `%FAIL` OR `%OTHER`.
          result = abap_true.
          RETURN.
      ENDCASE.
    ENDLOOP.

    LOOP AT lt_attri REFERENCE INTO ls_attri.
      " the component's descriptor is already in the attribute table - no
      " ASSIGN and no describe_by_data per component
      IF ls_attri->type->kind <> cl_abap_typedescr=>kind_table.
        CONTINUE.
      ENDIF.

      TRY.
          DATA temp52 TYPE REF TO cl_abap_tabledescr.
          temp52 ?= ls_attri->type.
          DATA lo_line TYPE REF TO cl_abap_datadescr.
          lo_line = temp52->get_table_line_type( ).
          IF lo_line->kind <> cl_abap_typedescr=>kind_struct.
            CONTINUE.
          ENDIF.
          DATA temp53 TYPE REF TO cl_abap_structdescr.
          temp53 ?= lo_line.
          DATA lt_comps TYPE abap_component_tab.
          lt_comps = temp53->get_components( ).
          DATA temp54 LIKE LINE OF lt_comps.
          DATA ls_comp LIKE REF TO temp54.
          LOOP AT lt_comps REFERENCE INTO ls_comp.
            IF ls_comp->name = `%MSG` OR ls_comp->name = `%FAIL`.
              result = abap_true.
              RETURN.
            ENDIF.
          ENDLOOP.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap.

    DATA lv_kind TYPE string.
    lv_kind = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    DATA lv_is_row TYPE abap_bool.
    msg_get_rap_row( EXPORTING val         = val
                               entity_name = entity_name
                     IMPORTING messages    = result
                               is_row      = lv_is_row ).
    IF lv_is_row = abap_true.
      RETURN.
    ENDIF.

    DATA lt_attri TYPE abap_component_tab.
    lt_attri = rtti_get_t_attri_by_any( val ).
    DATA temp55 LIKE LINE OF lt_attri.
    DATA ls_attri LIKE REF TO temp55.
    LOOP AT lt_attri REFERENCE INTO ls_attri.
      FIELD-SYMBOLS <tab> TYPE any.
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO <tab>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      IF rtti_get_type_kind( <tab> ) <> cl_abap_datadescr=>typekind_table.
        CONTINUE.
      ENDIF.

      " guarded like data_render_tab, msg_get_internal and
      " data_get_headline - and here the symbol is LOOP-CARRIED, so an
      " ASSIGN that fails leaves it on the PREVIOUS component's table and
      " the rows below would be read out of that one
      FIELD-SYMBOLS <ftab> TYPE ANY TABLE.
      UNASSIGN <ftab>.
      ASSIGN <tab> TO <ftab>.
      IF <ftab> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.

      " the row kind is a property of the table TYPE - decided once per
      " table, not asked of every row (same idea as msg_get_internal_tab)
      DATA temp56 TYPE REF TO cl_abap_tabledescr.
      temp56 ?= ls_attri->type.
      DATA lo_line TYPE REF TO cl_abap_datadescr.
      lo_line = temp56->get_table_line_type( ).
      FIELD-SYMBOLS <row> TYPE ANY.
      LOOP AT <ftab> ASSIGNING <row>.
        IF lo_line->type_kind = cl_abap_datadescr=>typekind_oref.
          IF <row> IS NOT INITIAL.
            TRY.
                INSERT LINES OF msg_get_t( <row> ) INTO TABLE result.
              CATCH cx_root ##NO_HANDLER.
            ENDTRY.
          ENDIF.
        ELSE.
          INSERT LINES OF msg_get_rap( val         = <row>
                                       entity_name = ls_attri->name ) INTO TABLE result.
        ENDIF.
      ENDLOOP.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap_row.
    CLEAR messages.
    is_row = abap_false.

    " the meta block is built LAZILY: msg_get_rap_meta walks the row's
    " components three times over (element/action/tky scans), and the
    " common row in a RAP response table carries neither a filled %MSG nor
    " a %FAIL - building the block up front threw that work away per row
    DATA lv_meta_built TYPE abap_bool.
    DATA lt_meta TYPE ty_t_name_value.

    FIELD-SYMBOLS <msg> TYPE any.
    ASSIGN COMPONENT `%MSG` OF STRUCTURE val TO <msg>.
    IF sy-subrc = 0.
      is_row = abap_true.
      IF <msg> IS NOT INITIAL.
        lt_meta = msg_get_rap_meta( val ).
        lv_meta_built = abap_true.
        TRY.
            DATA lt_one TYPE z2ui5_cl_ifm_context=>ty_t_msg.
            lt_one = msg_get_t( <msg> ).
            FIELD-SYMBOLS <m> LIKE LINE OF lt_one.
            LOOP AT lt_one ASSIGNING <m>.
              <m>-t_meta = lt_meta.
            ENDLOOP.
            INSERT LINES OF lt_one INTO TABLE messages.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
    ENDIF.

    FIELD-SYMBOLS <fail> TYPE any.
    ASSIGN COMPONENT `%FAIL` OF STRUCTURE val TO <fail>.
    IF sy-subrc = 0.
      is_row = abap_true.
      FIELD-SYMBOLS <cause> TYPE any.
      ASSIGN COMPONENT `CAUSE` OF STRUCTURE <fail> TO <cause>.
      IF sy-subrc = 0.
        IF lv_meta_built = abap_false.
          lt_meta = msg_get_rap_meta( val ).
        ENDIF.
        " %FAIL-CAUSE is the enumeration IF_ABAP_BEHV=>T_FAIL_CAUSE (base
        " type i). An enumerated value does not convert to i - a plain MOVE
        " is the runtime error UC_OBJECTS_NOT_CONVERTIBLE - so it is read by
        " its name (a string template writes the name) and mapped to the
        " base value. Type kind `k` is the enumeration (literal: the
        " constant typekind_enum does not exist on 7.02).
        DATA lv_cause TYPE i.
        IF cl_abap_typedescr=>describe_by_data( <cause> )->type_kind = `k`.
          lv_cause = msg_get_rap_cause_value( |{ <cause> }| ).
        ELSE.
          lv_cause = <cause>.
        ENDIF.
        DATA lv_text TYPE string.
        lv_text = msg_get_rap_fail_text( lv_cause ).
        IF entity_name IS NOT INITIAL.
          lv_text = |{ entity_name }: { lv_text }|.
        ENDIF.
        DATA temp57 TYPE z2ui5_cl_ifm_context=>ty_s_msg.
        CLEAR temp57.
        temp57-type = `E`.
        temp57-text = lv_text.
        temp57-t_meta = lt_meta.
        INSERT temp57 INTO TABLE messages.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD get_comp_str.

    " printable first, then the assignment: the component comes out of a
    " structure this class did not declare, and a table or a nested
    " structure into a string is a MOVE type conflict, not an exception -
    " see msg_map, which learnt it the expensive way.
    " One chained AND and not the nested IFs z2ui5_cl_ui5_handler=>
    " request_context_info argues for: abaplint's if_in_if refuses the
    " nesting here (nothing sits between the two tests), and the second
    " operand is safe on a failed ASSIGN either way - ABAP evaluates a
    " logical expression left to right and stops once the result is decided
    FIELD-SYMBOLS <comp> TYPE any.
    ASSIGN COMPONENT comp OF STRUCTURE val TO <comp>.
    IF sy-subrc = 0 AND rtti_check_printable( <comp> ) = abap_true.
      result = <comp>.
    ENDIF.

  ENDMETHOD.

  METHOD scan_flag_prefix.

    DATA lv_kind TYPE string.
    lv_kind = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    " a `-` in the prefix is a path, not part of a component name - no
    " component name can contain one: %ELEMENT-<field> and
    " %OP-%ACTION-<name> are components of the NESTED structures %ELEMENT
    " and %OP-%ACTION. Compared against the row's own component names, the
    " two RAP prefixes never matched, and no message ever carried its
    " element or action
    DATA temp58 TYPE string.
    temp58 = prefix.
    DATA lv_prefix LIKE temp58.
    lv_prefix = temp58.
    DATA lv_off TYPE i.
    lv_off = find( val = lv_prefix
                         sub = `-` ).
    IF lv_off >= 0.
      FIELD-SYMBOLS <sub> TYPE any.
      ASSIGN COMPONENT lv_prefix(lv_off) OF STRUCTURE val TO <sub>.
      IF sy-subrc <> 0.
        RETURN.
      ENDIF.
      result = scan_flag_prefix( val    = <sub>
                                 prefix = substring( val = lv_prefix
                                                     off = lv_off + 1 ) ).
      RETURN.
    ENDIF.

    DATA lv_len TYPE i.
    lv_len = strlen( lv_prefix ).
    DATA lt_attri TYPE abap_component_tab.
    lt_attri = rtti_get_t_attri_by_any( val ).
    DATA temp59 LIKE LINE OF lt_attri.
    DATA ls_attri LIKE REF TO temp59.
    LOOP AT lt_attri REFERENCE INTO ls_attri.
      IF strlen( ls_attri->name ) <= lv_len.
        CONTINUE.
      ENDIF.
      IF NOT ( lv_len = 0 OR ls_attri->name(lv_len) = lv_prefix ).
        CONTINUE.
      ENDIF.
      FIELD-SYMBOLS <flag> TYPE any.
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO <flag>.
      IF sy-subrc <> 0 OR <flag> IS INITIAL.
        CONTINUE.
      ENDIF.
      INSERT ls_attri->name+lv_len INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_rap_element.

    DATA lt_suffix TYPE string_table.
    lt_suffix = scan_flag_prefix( val       = val
                                        prefix = `%ELEMENT-` ).
    result = concat_lines_of( table = lt_suffix
                              sep   = `, ` ).

  ENDMETHOD.

  METHOD msg_get_rap_state_area.

    result = get_comp_str( val     = val
                           comp = `%STATE_AREA` ).

  ENDMETHOD.

  METHOD msg_get_rap_action.

    DATA lt_suffix TYPE string_table.
    lt_suffix = scan_flag_prefix( val       = val
                                        prefix = `%OP-%ACTION-` ).
    DATA temp60 TYPE string.
    CLEAR temp60.
    DATA temp61 TYPE string.
    READ TABLE lt_suffix INTO temp61 INDEX 1.
    IF sy-subrc = 0.
      temp60 = temp61.
    ENDIF.
    result = temp60.

  ENDMETHOD.

  METHOD msg_get_rap_pid.

    result = get_comp_str( val     = val
                           comp = `%PID` ).

  ENDMETHOD.

  METHOD msg_get_rap_cid.

    result = get_comp_str( val     = val
                           comp = `%CID` ).

  ENDMETHOD.

  METHOD msg_get_rap_tky.

    FIELD-SYMBOLS <tky> TYPE any.
    ASSIGN COMPONENT `%TKY` OF STRUCTURE val TO <tky>.
    IF sy-subrc <> 0 OR <tky> IS INITIAL.
      RETURN.
    ENDIF.
    result = msg_get_rap_flatten( <tky> ).

  ENDMETHOD.

  METHOD msg_get_rap_flatten.

    DATA lv_kind TYPE string.
    lv_kind = rtti_get_type_kind( val ).
    IF lv_kind <> cl_abap_datadescr=>typekind_struct1
        AND lv_kind <> cl_abap_datadescr=>typekind_struct2.
      RETURN.
    ENDIF.

    DATA lt_attri TYPE abap_component_tab.
    lt_attri = rtti_get_t_attri_by_any( val ).
    DATA lt_part TYPE string_table.

    DATA temp62 LIKE LINE OF lt_attri.
    DATA ls_attri LIKE REF TO temp62.
    LOOP AT lt_attri REFERENCE INTO ls_attri.
      FIELD-SYMBOLS <comp> TYPE any.
      ASSIGN COMPONENT ls_attri->name OF STRUCTURE val TO <comp>.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

      DATA lv_sub_kind TYPE string.
      lv_sub_kind = rtti_get_type_kind( <comp> ).
      IF lv_sub_kind = cl_abap_datadescr=>typekind_struct1
          OR lv_sub_kind = cl_abap_datadescr=>typekind_struct2.
        DATA lv_sub TYPE string.
        lv_sub = msg_get_rap_flatten( <comp> ).
        IF lv_sub IS NOT INITIAL.
          INSERT lv_sub INTO TABLE lt_part.
        ENDIF.
      ELSEIF <comp> IS NOT INITIAL AND rtti_check_printable( <comp> ) = abap_true.
        " the printable test does what the TRY around this could not: a
        " TABLE component into the string below is a MOVE type conflict and
        " therefore a runtime error, which no CATCH takes (see msg_map). The
        " TRY stays for the conversions that ARE class-based - a character
        " value the packed/numeric target refuses
        TRY.
            DATA lv_str TYPE string.
            lv_str = <comp>.
            DATA temp63 LIKE LINE OF lt_part.
            temp63 = |{ ls_attri->name }={ lv_str }|.
            INSERT temp63 INTO TABLE lt_part.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
    ENDLOOP.

    result = concat_lines_of( table = lt_part
                              sep   = `, ` ).

  ENDMETHOD.

  METHOD msg_get_rap_meta.

    DATA lv TYPE string.

    lv = msg_get_rap_element( val ).
    IF lv IS NOT INITIAL.
      DATA temp64 TYPE z2ui5_cl_ifm_context=>ty_s_name_value.
      CLEAR temp64.
      temp64-n = `element`.
      temp64-v = lv.
      INSERT temp64 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_state_area( val ).
    IF lv IS NOT INITIAL.
      DATA temp65 TYPE z2ui5_cl_ifm_context=>ty_s_name_value.
      CLEAR temp65.
      temp65-n = `state_area`.
      temp65-v = lv.
      INSERT temp65 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_action( val ).
    IF lv IS NOT INITIAL.
      DATA temp66 TYPE z2ui5_cl_ifm_context=>ty_s_name_value.
      CLEAR temp66.
      temp66-n = `action`.
      temp66-v = lv.
      INSERT temp66 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_pid( val ).
    IF lv IS NOT INITIAL.
      DATA temp67 TYPE z2ui5_cl_ifm_context=>ty_s_name_value.
      CLEAR temp67.
      temp67-n = `pid`.
      temp67-v = lv.
      INSERT temp67 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_cid( val ).
    IF lv IS NOT INITIAL.
      DATA temp68 TYPE z2ui5_cl_ifm_context=>ty_s_name_value.
      CLEAR temp68.
      temp68-n = `cid`.
      temp68-v = lv.
      INSERT temp68 INTO TABLE result.
    ENDIF.

    lv = msg_get_rap_tky( val ).
    IF lv IS NOT INITIAL.
      DATA temp69 TYPE z2ui5_cl_ifm_context=>ty_s_name_value.
      CLEAR temp69.
      temp69-n = `tky`.
      temp69-v = lv.
      INSERT temp69 INTO TABLE result.
    ENDIF.

  ENDMETHOD.

  METHOD msg_get_rap_fail_text.
    " the base values of IF_ABAP_BEHV=>T_FAIL_CAUSE, read on an S/4HANA
    " system (2026-11-13) - HTTP-like codes, not a running number
    DATA temp70 TYPE string.
    CASE cause.
      WHEN 0.
        temp70 = `Operation failed`.
      WHEN 401.
        temp70 = `Authorization failure`.
      WHEN 404.
        temp70 = `Entity not found`.
      WHEN 409.
        temp70 = `Concurrent modification`.
      WHEN 423.
        temp70 = `Entity is locked`.
      WHEN 424.
        temp70 = `Dependent operation failed`.
      WHEN 501.
        temp70 = `Operation not implemented`.
      WHEN 4221.
        temp70 = `Operation disabled`.
      WHEN 4222.
        temp70 = `Entity is read-only`.
      WHEN OTHERS.
        temp70 = |Operation failed (cause code { cause })|.
    ENDCASE.
    result = temp70.
  ENDMETHOD.

  METHOD dyn_call.

    DATA lo_descr  TYPE REF TO cl_abap_typedescr.
    DATA lo_class  TYPE REF TO cl_abap_objectdescr.
    DATA lo_owner  TYPE REF TO cl_abap_objectdescr.
    DATA lo_type   TYPE REF TO cl_abap_datadescr.
    DATA lv_member TYPE string.
    DATA lt_param  TYPE abap_parmbind_tab.
    DATA lr_arg    TYPE REF TO data.
    FIELD-SYMBOLS <ls_method> TYPE abap_methdescr.
    FIELD-SYMBOLS <ls_param>  TYPE abap_parmdescr.
    FIELD-SYMBOLS <attr>      TYPE any.
    FIELD-SYMBOLS <arg>       TYPE any.

    DATA lv_name TYPE string.
    lv_name = to_upper( name ).
    DATA temp71 TYPE string.
    temp71 = class_name.
    DATA lv_class_name TYPE string.
    lv_class_name = to_upper( temp71 ).
    IF obj IS BOUND.
      " REFERENCE_IS_INITIAL - see rtti_get_t_attri_by_oref
      cl_abap_typedescr=>describe_by_object_ref( EXPORTING  p_object_ref         = obj
                                                 RECEIVING  p_descr_ref          = lo_descr
                                                 EXCEPTIONS reference_is_initial = 1
                                                            OTHERS               = 2 ).
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = `RTTI_REFERENCE_IS_INITIAL`.
      ENDIF.
      lo_class ?= lo_descr.
    ELSE.
      lo_class ?= rtti_describe_by_name( lv_class_name ).
    ENDIF.
    lo_owner = lo_class.

    READ TABLE lo_class->methods WITH KEY name = lv_name ASSIGNING <ls_method>.
    IF <ls_method> IS ASSIGNED.
      lv_member = lv_name.
    ELSE.
      DATA ls_intf LIKE LINE OF lo_class->interfaces.
      LOOP AT lo_class->interfaces INTO ls_intf.
        lo_owner ?= rtti_describe_by_name( ls_intf-name ).
        UNASSIGN <ls_method>.
        READ TABLE lo_owner->methods WITH KEY name = lv_name ASSIGNING <ls_method>.
        IF <ls_method> IS ASSIGNED.
          lv_member = |{ ls_intf-name }~{ lv_name }|.
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF lv_member IS INITIAL.
      " no method - an attribute (XCO: `transport->objects->all`)
      IF obj IS BOUND.
        ASSIGN obj->(lv_name) TO <attr>.
      ELSE.
        DATA lv_static TYPE string.
        lv_static = |{ lv_class_name }=>{ lv_name }|.
        ASSIGN (lv_static) TO <attr>.
      ENDIF.
      IF <attr> IS NOT ASSIGNED AND obj IS BOUND.
        LOOP AT lo_class->interfaces INTO ls_intf.
          DATA lv_attr TYPE string.
          lv_attr = |{ ls_intf-name }~{ lv_name }|.
          UNASSIGN <attr>.
          ASSIGN obj->(lv_attr) TO <attr>.
          IF <attr> IS ASSIGNED.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.
      IF <attr> IS NOT ASSIGNED.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = |{ lo_class->get_relative_name( ) } has no member { lv_name }|.
      ENDIF.
      GET REFERENCE OF <attr> INTO result.
      RETURN.
    ENDIF.

    " the values the caller passes in: typed like the parameter - a dynamic
    " call does not convert, a string for a CHAR parameter is a dump
    DATA ls_in LIKE LINE OF t_param.
    LOOP AT t_param INTO ls_in.
      UNASSIGN <ls_param>.
      DATA temp72 TYPE string.
      temp72 = to_upper( ls_in-name ).
      READ TABLE <ls_method>-parameters WITH KEY name = temp72 ASSIGNING <ls_param>.
      IF <ls_param> IS ASSIGNED AND ls_in-kind = cl_abap_objectdescr=>exporting AND ls_in-value IS BOUND.
        " PARAMETER_NOT_FOUND and METHOD_NOT_FOUND are classic exceptions:
        " called functionally, they end the program where no CATCH sees them
        lo_owner->get_method_parameter_type( EXPORTING  p_method_name       = <ls_method>-name
                                                        p_parameter_name    = <ls_param>-name
                                             RECEIVING  p_descr_ref         = lo_type
                                             EXCEPTIONS parameter_not_found = 1
                                                        method_not_found    = 2
                                                        OTHERS              = 3 ).
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
            EXPORTING
              val = |DYN_CALL: no type for parameter { <ls_param>-name } of { <ls_method>-name }|.
        ENDIF.
        ASSIGN ls_in-value->* TO <arg>.
        ls_in-value = dyn_value( type = lo_type
                                 val  = <arg> ).
        UNASSIGN <arg>.
      ENDIF.
      ls_in-name = to_upper( ls_in-name ).
      INSERT ls_in INTO TABLE lt_param.
    ENDLOOP.
    LOOP AT <ls_method>-parameters ASSIGNING <ls_param>.

      DATA temp73 LIKE sy-subrc.
      DATA temp74 LIKE sy-subrc.
      temp74 = sy-subrc.
      READ TABLE lt_param WITH KEY name = <ls_param>-name TRANSPORTING NO FIELDS.
      temp73 = sy-subrc.
      sy-subrc = temp74.
      IF temp73 = 0.
        CONTINUE.
      ENDIF.

      " every parameter of the method has a type - see the loop above
      lo_owner->get_method_parameter_type( EXPORTING  p_method_name       = <ls_method>-name
                                                      p_parameter_name    = <ls_param>-name
                                           RECEIVING  p_descr_ref         = lo_type
                                           EXCEPTIONS parameter_not_found = 1
                                                      method_not_found    = 2
                                                      OTHERS              = 3 ).
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = |DYN_CALL: no type for parameter { <ls_param>-name } of { <ls_method>-name }|.
      ENDIF.

      IF <ls_param>-parm_kind = cl_abap_objectdescr=>returning.
        CREATE DATA result TYPE HANDLE lo_type.
        DATA temp75 TYPE abap_parmbind.
        CLEAR temp75.
        temp75-name = <ls_param>-name.
        temp75-kind = cl_abap_objectdescr=>receiving.
        temp75-value = result.
        INSERT temp75 INTO TABLE lt_param.

      ELSEIF <ls_param>-parm_kind = cl_abap_objectdescr=>importing
          AND arg IS SUPPLIED
          AND lr_arg IS NOT BOUND
          AND ( ( arg_name IS INITIAL AND <ls_param>-is_optional = abap_false )
             OR <ls_param>-name = to_upper( arg_name ) ).
        lr_arg = dyn_value( type = lo_type
                            val  = arg ).
        DATA temp76 TYPE abap_parmbind.
        CLEAR temp76.
        temp76-name = <ls_param>-name.
        temp76-kind = cl_abap_objectdescr=>exporting.
        temp76-value = lr_arg.
        INSERT temp76 INTO TABLE lt_param.
      ENDIF.

    ENDLOOP.

    IF obj IS BOUND.
      CALL METHOD obj->(lv_member)
        PARAMETER-TABLE lt_param.
    ELSE.
      CALL METHOD (lv_class_name)=>(lv_member)
        PARAMETER-TABLE lt_param.
    ENDIF.

  ENDMETHOD.

  METHOD dyn_value.

    DATA lr_line TYPE REF TO data.
    FIELD-SYMBOLS <value> TYPE any.
    FIELD-SYMBOLS <lt_out> TYPE ANY TABLE.
    FIELD-SYMBOLS <lt_in>  TYPE ANY TABLE.
    FIELD-SYMBOLS <line>   TYPE any.
    FIELD-SYMBOLS <ls_in>  TYPE any.

    TRY.
        CREATE DATA result TYPE HANDLE type.
      CATCH cx_sy_create_data_error.
        " a generic parameter (CLIKE, ANY, DATA): the value as it is
        GET REFERENCE OF val INTO result.
        RETURN.
    ENDTRY.
    ASSIGN result->* TO <value>.

    CASE type->kind.
      WHEN cl_abap_typedescr=>kind_ref.
        <value> ?= val.
      WHEN cl_abap_typedescr=>kind_table.
        " a table of filters and the like: one cast per line
        DATA temp77 TYPE REF TO cl_abap_tabledescr.
        temp77 ?= type.
        DATA lo_line_type TYPE REF TO cl_abap_datadescr.
        lo_line_type = temp77->get_table_line_type( ).
        ASSIGN <value> TO <lt_out>.
        ASSIGN val TO <lt_in>.
        LOOP AT <lt_in> ASSIGNING <ls_in>.
          CREATE DATA lr_line TYPE HANDLE lo_line_type.
          ASSIGN lr_line->* TO <line>.
          CASE lo_line_type->kind.
            WHEN cl_abap_typedescr=>kind_ref.
              <line> ?= <ls_in>.
            WHEN cl_abap_typedescr=>kind_struct.
              MOVE-CORRESPONDING <ls_in> TO <line>.
            WHEN OTHERS.
              <line> = <ls_in>.
          ENDCASE.
          INSERT <line> INTO TABLE <lt_out>.
        ENDLOOP.
      WHEN cl_abap_typedescr=>kind_struct.
        IF cl_abap_typedescr=>describe_by_data( val )->kind = cl_abap_typedescr=>kind_struct.
          MOVE-CORRESPONDING val TO <value>.
        ELSE.
          <value> = val.
        ENDIF.
      WHEN OTHERS.
        <value> = val.
    ENDCASE.

  ENDMETHOD.

  METHOD dyn_call_obj.

    FIELD-SYMBOLS <obj> TYPE any.

    IF arg IS SUPPLIED.
      DATA lr_value TYPE REF TO data.
      lr_value = dyn_call( obj        = obj
                                 class_name = class_name
                                 name       = name
                                 arg        = arg
                                 arg_name   = arg_name
                                 t_param    = t_param ).
    ELSE.
      lr_value = dyn_call( obj        = obj
                           class_name = class_name
                           name       = name
                           t_param    = t_param ).
    ENDIF.
    IF lr_value IS NOT BOUND.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |{ name } returns nothing|.
    ENDIF.
    ASSIGN lr_value->* TO <obj>.
    result ?= <obj>.

  ENDMETHOD.

  METHOD lock_get_owner.

    DATA lr_value TYPE REF TO data.
    DATA lv_set   TYPE abap_bool.
    FIELD-SYMBOLS <value> TYPE any.

    " ABAP Cloud: the lock table cannot be read - an enqueue that fails
    " names the user holding the lock; one that succeeds is released again
    IF check_abap_cloud( ) = abap_true.
      lock_call_function( EXPORTING val     = val
                                    t_param = t_param
                          IMPORTING result  = lv_set ).
      IF lv_set = abap_true.
        lock_delete( val     = val
                     t_param = t_param ).
        RETURN.
      ENDIF.
      result = gv_lock_owner.
      RETURN.
    ENDIF.

    TRY.
        DATA lt_locks TYPE z2ui5_cl_ifm_context=>ty_t_lock.
        lt_locks = lock_read( ).

        " the lock argument SEQG3-GARG is the client and the key fields one
        " after the other, each at its full width: `A`, `B` of two CHAR10
        " keys are `A         B         `, which never contained `AB`, and
        " a short `1` was found in every argument holding a 1. The pattern
        " has each value at its width (a key not given: + per character)
        " and is matched from the start
        DATA lv_pattern TYPE string.
        lv_pattern = ``.
        DATA lv_arg TYPE string.
        lv_arg = ``.
        DATA lt_arg_param TYPE z2ui5_cl_ifm_context=>ty_t_fm_param.
        lt_arg_param = lock_get_arg_params( val ).
        DATA lv_use_pattern TYPE abap_bool.
        DATA temp10 TYPE xsdboolean.
        temp10 = boolc( lt_arg_param IS NOT INITIAL ).
        lv_use_pattern = temp10.
        DATA ls_arg_param LIKE LINE OF lt_arg_param.
        LOOP AT lt_arg_param INTO ls_arg_param.
          CLEAR lr_value.
          TRY.
              lr_value = sys_fm_create_param( ls_arg_param ).
            CATCH cx_root ##NO_HANDLER.
          ENDTRY.
          IF lr_value IS NOT BOUND.
            " a key of unknown width - the pattern cannot be built
            lv_use_pattern = abap_false.
            EXIT.
          ENDIF.
          ASSIGN lr_value->* TO <value>.
          DATA lo_type TYPE REF TO cl_abap_typedescr.
          lo_type = cl_abap_typedescr=>describe_by_data( <value> ).
          DATA lv_width TYPE i.
          lv_width = lo_type->length / cv_char_util_charsize.
          DATA lv_given LIKE abap_false.
          lv_given = abap_false.
          DATA ls_param LIKE LINE OF t_param.
          LOOP AT t_param INTO ls_param.
            " names in any case, as lock_call_function takes them - a
            " lower-case name counted as not given and matched any value
            IF c_trim_upper( ls_param-name ) <> ls_arg_param-parameter.
              CONTINUE.
            ENDIF.
            <value> = ls_param-value.
            lv_given = abap_true.
            EXIT.
          ENDLOOP.
          IF lv_given = abap_false AND ls_arg_param-parameter = `MANDT`.
            <value> = context_get_sy( )-mandt.
            lv_given = abap_true.
          ENDIF.
          IF lv_given = abap_true.
            DATA temp78 TYPE string.
            temp78 = <value>.
            DATA lv_piece LIKE temp78.
            lv_piece = temp78.
            lv_piece = replace( val = lv_piece sub = `#` with = `##` occ = 0 ).
            lv_piece = replace( val = lv_piece sub = `*` with = `#*` occ = 0 ).
            lv_piece = replace( val = lv_piece sub = `+` with = `#+` occ = 0 ).
            DATA temp79 TYPE string.
            temp79 = <value>.
            DATA lv_blanks TYPE i.
            lv_blanks = lv_width - strlen( temp79 ).
            lv_pattern = |{ lv_pattern }{ lv_piece }{ repeat( val = ` `
                                                              occ = nmax( val1 = lv_blanks val2 = 0 ) ) }|.
          ELSE.
            lv_pattern = lv_pattern && repeat( val = `+`
                                               occ = lv_width ).
          ENDIF.
        ENDLOOP.
        IF lv_use_pattern = abap_true.
          lv_pattern = lv_pattern && `*`.
        ELSE.
          CLEAR lv_pattern.
          " the module's interface could not be read: the values anywhere
          LOOP AT t_param INTO ls_param.
            lv_arg = lv_arg && ls_param-value.
          ENDLOOP.
        ENDIF.

        DATA lv_name TYPE string.
        lv_name = c_trim_upper( val ).
        lv_name = replace( val = lv_name sub = `ENQUEUE_` with = `` ).

        " SEQG3-GNAME (lock_object) holds the TABLE that is locked, not the
        " name of the lock object - the tables of a lock object are in
        " DD26E. Where DD26E cannot be read the names are compared as before
        TYPES ty_c30 TYPE c LENGTH 30.
        TYPES temp1 TYPE STANDARD TABLE OF ty_c30 WITH DEFAULT KEY.
DATA lt_tabname TYPE temp1.
        DATA lv_lock_object TYPE ty_c30.
        lv_lock_object = lv_name.
        TRY.
            DATA lv_dd26e TYPE string.
            lv_dd26e = `DD26E`.
            SELECT tabname FROM (lv_dd26e) INTO TABLE lt_tabname
              WHERE viewname = lv_lock_object
              ORDER BY tabname.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.

        DATA ls_lock LIKE LINE OF lt_locks.
        LOOP AT lt_locks INTO ls_lock.
          DATA temp80 LIKE sy-subrc.
          READ TABLE lt_tabname WITH KEY table_line = ls_lock-lock_object TRANSPORTING NO FIELDS.
          temp80 = sy-subrc.
          IF lt_tabname IS INITIAL.
            IF ls_lock-lock_object NS lv_name.
              CONTINUE.
            ENDIF.
          ELSEIF NOT temp80 = 0.
            CONTINUE.
          ENDIF.
          IF lv_pattern IS NOT INITIAL.
            " the argument with its trailing blanks - a CP on the CHAR
            " field would cut them
            IF |{ ls_lock-argument }{ repeat( val = ` ` occ = 120 ) }| NP lv_pattern.
              CONTINUE.
            ENDIF.
          ELSEIF lv_arg IS NOT INITIAL AND ls_lock-argument NS lv_arg.
            CONTINUE.
          ENDIF.
          result = ls_lock-user.
          RETURN.
        ENDLOOP.

      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD lock_get_dequeue_by_enqueue.

    result = replace( val  = c_trim_upper( val )
                      sub  = `ENQUEUE_`
                      with = `DEQUEUE_` ).

  ENDMETHOD.

  METHOD lock_read.

    DATA lr_enq TYPE REF TO data.
    FIELD-SYMBOLS <lt_enq>   TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_enq>   TYPE any.
    FIELD-SYMBOLS <lv_value> TYPE any.
    DATA lv_client     TYPE c LENGTH 3.
    DATA lv_name       TYPE c LENGTH 30.
    DATA lv_uname      TYPE c LENGTH 12.
    DATA lt_param      TYPE abap_func_parmbind_tab.
    DATA ls_param      TYPE abap_func_parmbind.
    DATA lt_exception  TYPE abap_func_excpbind_tab.
    DATA ls_exception  TYPE abap_func_excpbind.
    DATA lv_function   TYPE string.
    DATA ls_lock       TYPE ty_s_lock.

    x_raise_on_cloud( `lock_read` ).

    TRY.
        CREATE DATA lr_enq TYPE STANDARD TABLE OF (`SEQG3`).
        ASSIGN lr_enq->* TO <lt_enq>.

        IF client IS INITIAL.
          lv_client = context_get_sy( )-mandt.
        ELSE.
          lv_client = client.
        ENDIF.
        " table and user names are upper case in the lock table - a name
        " given in lower case found no entry
        lv_name  = to_upper( lock_object ).
        lv_uname = to_upper( user ).

        ls_param-name = `GCLIENT`.
        ls_param-kind = abap_func_exporting.
        GET REFERENCE OF lv_client INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_param-name = `GNAME`.
        GET REFERENCE OF lv_name INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_param-name = `GUNAME`.
        GET REFERENCE OF lv_uname INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_param-name = `ENQ`.
        ls_param-kind = abap_func_tables.
        GET REFERENCE OF <lt_enq> INTO ls_param-value.
        INSERT ls_param INTO TABLE lt_param.

        ls_exception-name  = `ERROR_MESSAGE`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.
        ls_exception-name  = `OTHERS`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.

        lv_function = `ENQUEUE_READ`.
        CALL FUNCTION lv_function
          PARAMETER-TABLE lt_param
          EXCEPTION-TABLE lt_exception.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = `LOCK_READ_FAILED`.
        ENDIF.

        LOOP AT <lt_enq> ASSIGNING <ls_enq>.
          CLEAR ls_lock.
          ASSIGN COMPONENT `GNAME` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-lock_object = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GARG` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-argument = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GUNAME` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-user = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GMODE` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-mode = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GCLIENT` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-client = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GTDATE` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-date = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GTTIME` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-time = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GUSR` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-owner = <lv_value>.
          ENDIF.
          ASSIGN COMPONENT `GUSRVB` OF STRUCTURE <ls_enq> TO <lv_value>.
          IF sy-subrc = 0.
            ls_lock-owner_vb = <lv_value>.
          ENDIF.
          INSERT ls_lock INTO TABLE result.
        ENDLOOP.

        DATA lx_error TYPE REF TO z2ui5_cx_ifm_error.
      CATCH z2ui5_cx_ifm_error INTO lx_error.
        RAISE EXCEPTION lx_error.
        DATA lx_root TYPE REF TO cx_root.
      CATCH cx_root INTO lx_root.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error EXPORTING val = lx_root.
    ENDTRY.

  ENDMETHOD.

  METHOD lock_delete.

    lock_call_function( EXPORTING val     = lock_get_dequeue_by_enqueue( val )
                                  t_param = t_param
                        IMPORTING result  = result ).

  ENDMETHOD.

  METHOD auth_check.

    DATA lv_object   TYPE c LENGTH 10.
    DATA lv_field    TYPE c LENGTH 10.
    DATA lv_value    TYPE c LENGTH 40.
    DATA lv_activity TYPE c LENGTH 2.

    lv_object   = object.
    lv_field    = field.
    lv_value    = value.
    lv_activity = activity.

    " an object without the field ACTVT (S_ADMI_FCD, S_TCODE) is checked
    " with an empty activity - naming a field the object does not have is
    " a failed check, never a granted one
    IF lv_activity IS INITIAL.
      AUTHORITY-CHECK OBJECT lv_object
        ID lv_field FIELD lv_value.
    ELSE.
      AUTHORITY-CHECK OBJECT lv_object
        ID lv_field FIELD lv_value
        ID 'ACTVT' FIELD lv_activity.
    ENDIF.

    DATA temp11 TYPE xsdboolean.
    temp11 = boolc( sy-subrc = 0 ).
    result = temp11.

  ENDMETHOD.

  METHOD text_get.

    DATA lv_msgid TYPE c LENGTH 20.
    DATA lv_msgno TYPE n LENGTH 3.
    DATA lv_msgv1 TYPE c LENGTH 50.
    DATA lv_msgv2 TYPE c LENGTH 50.
    DATA lv_msgv3 TYPE c LENGTH 50.
    DATA lv_msgv4 TYPE c LENGTH 50.
    DATA lv_langu TYPE c LENGTH 1.
    DATA lv_text  TYPE c LENGTH 73.

    lv_msgid = msgid.
    lv_msgno = msgno.
    lv_msgv1 = v1.
    lv_msgv2 = v2.
    lv_msgv3 = v3.
    lv_msgv4 = v4.
    " a two-letter ISO code is the SAP key first: moved as it is, `ES` was
    " cut to `E` and read the English text
    lv_langu = sys_langu( langu ).

    " another language than the logon one: the text from T100, the
    " variables put in as MESSAGE does (&1..&4, or & in their order)
    IF lv_langu IS NOT INITIAL AND lv_langu <> sy-langu AND check_abap_cloud( ) = abap_false.
      TRY.
          DATA lv_tab TYPE string.
          lv_tab = `T100`.
          SELECT SINGLE text FROM (lv_tab) INTO lv_text
            WHERE sprsl = lv_langu AND arbgb = lv_msgid AND msgnr = lv_msgno.
          IF sy-subrc = 0.
            result = lv_text.
            DATA temp81 TYPE string_table.
            CLEAR temp81.
            DATA temp1 TYPE string.
            temp1 = condense( lv_msgv1 ).
            INSERT temp1 INTO TABLE temp81.
            DATA temp2 TYPE string.
            temp2 = condense( lv_msgv2 ).
            INSERT temp2 INTO TABLE temp81.
            DATA temp3 TYPE string.
            temp3 = condense( lv_msgv3 ).
            INSERT temp3 INTO TABLE temp81.
            DATA temp4 TYPE string.
            temp4 = condense( lv_msgv4 ).
            INSERT temp4 INTO TABLE temp81.
            DATA lt_var LIKE temp81.
            lt_var = temp81.
            IF result CS `&1` OR result CS `&2` OR result CS `&3` OR result CS `&4`.
              DATA lv_var LIKE LINE OF lt_var.
              LOOP AT lt_var INTO lv_var.
                result = replace( val  = result
                                  sub  = |&{ sy-tabix }|
                                  with = lv_var
                                  occ  = 0 ).
              ENDLOOP.
            ELSE.
              LOOP AT lt_var INTO lv_var.
                result = replace( val  = result
                                  sub  = `&`
                                  with = lv_var ).
              ENDLOOP.
            ENDIF.
            RETURN.
          ENDIF.
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDIF.

    " MESSAGE ... INTO builds the text on every release and on ABAP Cloud,
    " where MESSAGE_TEXT_BUILD is not released
    TRY.
        MESSAGE ID lv_msgid TYPE `I` NUMBER lv_msgno
                WITH lv_msgv1 lv_msgv2 lv_msgv3 lv_msgv4
                INTO result.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

    IF result IS INITIAL.
      result = |{ lv_msgid } { lv_msgno }: { lv_msgv1 } { lv_msgv2 } { lv_msgv3 } { lv_msgv4 }|.
    ENDIF.

  ENDMETHOD.

  METHOD lock_call_function.

    DATA lt_param      TYPE abap_func_parmbind_tab.
    DATA ls_param      TYPE abap_func_parmbind.
    DATA ls_lock_param TYPE ty_s_lock_param.
    DATA lr_value      TYPE REF TO data.
    DATA lt_exception  TYPE abap_func_excpbind_tab.
    DATA ls_exception  TYPE abap_func_excpbind.
    DATA lv_function   TYPE string.
    DATA lt_interface  TYPE ty_t_fm_param.
    FIELD-SYMBOLS <value> TYPE any.

    CLEAR subrc.
    CLEAR result.
    CLEAR message.
    CLEAR owner.
    lv_function = c_trim_upper( val ).
    " the name without a namespace in front (/ABC/ENQUEUE_EZOBJ): ENQUEUE_
    " or DEQUEUE_ is read from there, the lock object keeps the namespace
    DATA lv_namespace TYPE string.
    lv_namespace = ``.
    DATA lv_base LIKE lv_function.
    lv_base = lv_function.
    IF strlen( lv_function ) > 1 AND lv_function(1) = `/`.
      DATA lv_ns_end TYPE i.
      lv_ns_end = find( val = lv_function
                              sub = `/`
                              off = 1 ).
      IF lv_ns_end > 1.
        lv_namespace = substring( val = lv_function
                                  len = lv_ns_end + 1 ).
        lv_base = substring( val = lv_function
                             off = lv_ns_end + 1 ).
      ENDIF.
    ENDIF.

    IF check_abap_cloud( ) = abap_true.
      " the function modules are not released - the lock object API is.
      " What the generated module takes as parameters of its own is a
      " parameter of its own there too: MODE_<table> the lock mode of a
      " table (IT_TABLE_MODE), _SCOPE and _WAIT; the key fields are the
      " lock argument (IT_PARAMETER). X_<field> and _COLLECT have no
      " counterpart and are left out
      TYPES:
        BEGIN OF ty_s_cloud_param,
          name  TYPE string,
          value TYPE REF TO data,
        END OF ty_s_cloud_param.
      TYPES:
        BEGIN OF ty_s_table_mode,
          table_name TYPE string,
          mode       TYPE string,
        END OF ty_s_table_mode.
      TYPES temp2 TYPE STANDARD TABLE OF ty_s_cloud_param WITH DEFAULT KEY.
DATA lt_cloud_param TYPE temp2.
      TYPES temp3 TYPE STANDARD TABLE OF ty_s_table_mode WITH DEFAULT KEY.
DATA lt_table_mode  TYPE temp3.
      DATA lt_extra       TYPE abap_parmbind_tab.
      FIELD-SYMBOLS <owner> TYPE any.
      CLEAR gv_lock_owner.
      TRY.
          DATA lv_lock_object TYPE string.
          lv_lock_object = lv_namespace && substring( val = lv_base
                                                            off = 8 ).
          LOOP AT t_param INTO ls_lock_param.
            DATA lv_pname TYPE string.
            lv_pname = c_trim_upper( ls_lock_param-name ).
            CREATE DATA lr_value TYPE string.
            ASSIGN lr_value->* TO <value>.
            <value> = ls_lock_param-value.
            IF lv_pname = `_SCOPE` OR lv_pname = `_WAIT`.
              DATA temp83 TYPE abap_parmbind.
              CLEAR temp83.
              temp83-name = lv_pname.
              temp83-kind = cl_abap_objectdescr=>exporting.
              temp83-value = lr_value.
              INSERT temp83 INTO TABLE lt_extra.
            ELSEIF lv_pname CP `MODE_*`.
              DATA temp84 TYPE ty_s_table_mode.
              CLEAR temp84.
              temp84-table_name = substring( val = lv_pname off = 5 ).
              temp84-mode = ls_lock_param-value.
              INSERT temp84 INTO TABLE lt_table_mode.
            ELSEIF lv_pname CP `X_*` OR lv_pname = `_COLLECT`.
              CONTINUE.
            ELSE.
              DATA temp85 TYPE ty_s_cloud_param.
              CLEAR temp85.
              temp85-name = lv_pname.
              temp85-value = lr_value.
              INSERT temp85 INTO TABLE lt_cloud_param.
            ENDIF.
          ENDLOOP.
          IF lt_table_mode IS NOT INITIAL AND lv_base CP `ENQUEUE_*`.
            DATA temp86 LIKE REF TO lt_table_mode.
            GET REFERENCE OF lt_table_mode INTO temp86.
DATA temp4 TYPE abap_parmbind.
CLEAR temp4.
temp4-name = `IT_TABLE_MODE`.
temp4-kind = cl_abap_objectdescr=>exporting.
temp4-value = temp86.
INSERT temp4 INTO TABLE lt_extra.
          ENDIF.
          IF lv_base CP `DEQUEUE_*`.
            " _WAIT is a parameter of the enqueue only
            DATA temp87 TYPE abap_parmname.
            temp87 = `_WAIT`.
            DELETE lt_extra WHERE name = temp87.
          ENDIF.
          DATA lo_lock TYPE REF TO object.
          lo_lock = dyn_call_obj( class_name = `CL_ABAP_LOCK_OBJECT_FACTORY`
                                        name       = `GET_INSTANCE`
                                        arg        = lv_lock_object ).
          DATA temp88 TYPE string.
          IF lv_base CP `DEQUEUE_*`.
            temp88 = `DEQUEUE`.
          ELSE.
            temp88 = `ENQUEUE`.
          ENDIF.
          dyn_call( obj      = lo_lock
                    name     = temp88
                    arg      = lt_cloud_param
                    arg_name = `IT_PARAMETER`
                    t_param  = lt_extra ).
          subrc = 0.
          DATA lx_cloud TYPE REF TO cx_root.
        CATCH cx_root INTO lx_cloud.
          DATA temp89 TYPE i.
          IF cl_abap_classdescr=>get_class_name( lx_cloud ) CS `FOREIGN_LOCK`.
            temp89 = 1.
          ELSEIF cl_abap_classdescr=>get_class_name( lx_cloud ) CS `LOCK`.
            temp89 = 4.
          ELSE.
            temp89 = 99.
          ENDIF.
          subrc = temp89.
          " the user holding the lock is an attribute of the exception -
          " lock_get_owner reads it from here, the lock table is not
          " released
          IF subrc = 1.
            ASSIGN lx_cloud->(`USER_NAME`) TO <owner>.
            IF <owner> IS ASSIGNED.
              gv_lock_owner = <owner>.
            ENDIF.
          ENDIF.
      ENDTRY.
      DATA temp12 TYPE xsdboolean.
      temp12 = boolc( subrc = 0 ).
      result = temp12.
      IF subrc = 1.
        owner = gv_lock_owner.
        message = |{ lv_function }: locked by { gv_lock_owner }|.
      ELSEIF subrc <> 0 AND lx_cloud IS BOUND.
        message = |{ lv_function }: { lx_cloud->get_text( ) }|.
      ENDIF.
      RETURN.
    ENDIF.

    TRY.
        " the types of the module's parameters - where they cannot be read
        " the values go as strings, as before
        TRY.
            lt_interface = sys_fm_get_interface( lv_function ).
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.

        LOOP AT t_param INTO ls_lock_param.
          ls_param-name = c_trim_upper( ls_lock_param-name ).
          ls_param-kind = abap_func_exporting.
          CLEAR lr_value.
          DATA ls_interface LIKE LINE OF lt_interface.
          LOOP AT lt_interface INTO ls_interface
               WHERE parameter = ls_param-name AND paramclass = `I`.
            TRY.
                lr_value = sys_fm_create_param( ls_interface ).
              CATCH cx_root ##NO_HANDLER.
            ENDTRY.
            EXIT.
          ENDLOOP.
          IF lr_value IS NOT BOUND.
            CREATE DATA lr_value TYPE string.
          ENDIF.
          ASSIGN lr_value->* TO <value>.
          <value> = ls_lock_param-value.
          ls_param-value = lr_value.
          INSERT ls_param INTO TABLE lt_param.
        ENDLOOP.

        " every generated ENQUEUE_ module has FOREIGN_LOCK - the one
        " failure that means "someone else holds it"
        IF lv_base CP `ENQUEUE_*`.
          ls_exception-name  = `FOREIGN_LOCK`.
          ls_exception-value = 1.
          INSERT ls_exception INTO TABLE lt_exception.
        ENDIF.
        " a MESSAGE TYPE E of the module would end the request
        ls_exception-name  = `ERROR_MESSAGE`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.
        ls_exception-name  = `OTHERS`.
        ls_exception-value = 4.
        INSERT ls_exception INTO TABLE lt_exception.

        CALL FUNCTION lv_function
          PARAMETER-TABLE lt_param
          EXCEPTION-TABLE lt_exception.

        subrc = sy-subrc.
        DATA temp13 TYPE xsdboolean.
        temp13 = boolc( subrc = 0 ).
        result = temp13.
        " the kernel names the user holding the lock in the first message
        " variable; any other failure has the message of the module
        IF subrc = 1.
          owner = sy-msgv1.
          message = |{ lv_function }: locked by { sy-msgv1 }|.
        ELSEIF subrc <> 0 AND sy-msgid IS NOT INITIAL.
          message = |{ lv_function }: { text_get( msgid = sy-msgid
                                                  msgno = sy-msgno
                                                  v1    = sy-msgv1
                                                  v2    = sy-msgv2
                                                  v3    = sy-msgv3
                                                  v4    = sy-msgv4 ) }|.
        ELSEIF subrc <> 0.
          message = |{ lv_function } failed (sy-subrc { subrc })|.
        ENDIF.

        DATA lx_call TYPE REF TO cx_root.
      CATCH cx_root INTO lx_call.
        subrc = 99.
        result = abap_false.
        message = |{ lv_function }: { lx_call->get_text( ) }|.
    ENDTRY.

  ENDMETHOD.

  METHOD lock_get_arg_params.

    TRY.
        DATA lv_function TYPE string.
        lv_function = c_trim_upper( val ).
        IF lv_function NP `ENQUEUE_*`.
          lv_function = |ENQUEUE_{ lv_function }|.
        ENDIF.
        DATA temp90 TYPE z2ui5_cl_ifm_context=>ty_t_fm_param.
        temp90 = sys_fm_get_interface( lv_function ).
        DATA ls_param LIKE LINE OF temp90.
        LOOP AT temp90 INTO ls_param
             WHERE paramclass = `I`.
          IF ls_param-parameter CP `MODE_*` OR ls_param-parameter CP `X_*` OR ls_param-parameter CP `#_*`.
            CONTINUE.
          ENDIF.
          INSERT ls_param INTO TABLE result.
        ENDLOOP.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD c_escape_html.

    " the ampersand first: escaping it afterwards would hit the ones the
    " replacements below have just written. The common value carries none
    " of the five characters - skip the copies then
    result = val.
    IF result NA `&<>"'`.
      RETURN.
    ENDIF.
    result = replace( val = result sub = `&` with = `&amp;` occ = 0 ).
    result = replace( val = result sub = `<` with = `&lt;` occ = 0 ).
    result = replace( val = result sub = `>` with = `&gt;` occ = 0 ).
    result = replace( val = result sub = `"` with = `&quot;` occ = 0 ).
    result = replace( val = result sub = `'` with = `&#39;` occ = 0 ).

  ENDMETHOD.

  METHOD lang_sap_to_iso.

    " not upper-cased: SAP language keys are case-sensitive (c is Catalan,
    " C Czech) - the lookup and the T002 read use the key as given
    DATA lv_sap TYPE string.
    lv_sap = c_trim( val ).

    TYPES temp4 TYPE STANDARD TABLE OF string WITH DEFAULT KEY.
DATA lt_pairs TYPE temp4.
    SPLIT cv_lang_map AT `;` INTO TABLE lt_pairs.
    DATA lv_pair LIKE LINE OF lt_pairs.
    LOOP AT lt_pairs INTO lv_pair.
      DATA lv_key TYPE string.
      DATA lv_iso TYPE string.
      SPLIT lv_pair AT `:` INTO lv_key lv_iso.
      IF lv_key = lv_sap.
        result = lv_iso.
        RETURN.
      ENDIF.
    ENDLOOP.

    TRY.
        " the released view on ABAP Cloud, where T002 cannot be read
        IF check_abap_cloud( ) = abap_true.
          DATA lv_view TYPE string.
          lv_view = `I_LANGUAGE`.
          SELECT SINGLE languageisocode FROM (lv_view) INTO result WHERE language = lv_sap.
        ELSE.
          DATA lv_tab TYPE string.
          lv_tab = `T002`.
          SELECT SINGLE laiso FROM (lv_tab) INTO result WHERE spras = lv_sap.
        ENDIF.
        IF sy-subrc = 0.
          result = to_lower( result ).
        ELSE.
          CLEAR result.
        ENDIF.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD lang_iso_to_sap.

    " ISO 639-1 codes are case-insensitive, the SAP key comes back as T002
    " or the map has it
    DATA lv_iso TYPE string.
    lv_iso = to_lower( c_trim( val ) ).

    TYPES temp5 TYPE STANDARD TABLE OF string WITH DEFAULT KEY.
DATA lt_pairs TYPE temp5.
    SPLIT cv_lang_map AT `;` INTO TABLE lt_pairs.
    DATA lv_pair LIKE LINE OF lt_pairs.
    LOOP AT lt_pairs INTO lv_pair.
      DATA lv_key TYPE string.
      DATA lv_map_iso TYPE string.
      SPLIT lv_pair AT `:` INTO lv_key lv_map_iso.
      IF lv_map_iso = lv_iso.
        result = lv_key.
        RETURN.
      ENDIF.
    ENDLOOP.

    TRY.
        DATA lv_laiso TYPE string.
        lv_laiso = to_upper( lv_iso ).
        " the released view on ABAP Cloud, where T002 cannot be read
        IF check_abap_cloud( ) = abap_true.
          DATA lv_view TYPE string.
          lv_view = `I_LANGUAGE`.
          SELECT SINGLE language FROM (lv_view) INTO result WHERE languageisocode = lv_laiso.
        ELSE.
          DATA lv_tab TYPE string.
          lv_tab = `T002`.
          SELECT SINGLE spras FROM (lv_tab) INTO result WHERE laiso = lv_laiso.
        ENDIF.
        IF sy-subrc <> 0.
          CLEAR result.
        ENDIF.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.

  ENDMETHOD.

  METHOD time_get_zone_local.

    " SY-ZONLO where the system has it; on ABAP Cloud it is no released
    " field - the user's time zone of the context API
    result = context_get_sy( )-zonlo.
    IF result IS INITIAL AND check_abap_cloud( ) = abap_true.
      result = time_get_user_timezone( ).
    ENDIF.

  ENDMETHOD.

  METHOD time_get_user_timezone.

    FIELD-SYMBOLS <zonlo> TYPE any.

    TRY.
        " by dyn_call - the name of the returning parameter is not ours to
        " assume
        result = context_info_call( `GET_USER_TIME_ZONE` ).
      CATCH cx_root.
        ASSIGN (`SY-ZONLO`) TO <zonlo>.
        IF <zonlo> IS ASSIGNED.
          result = <zonlo>.
        ENDIF.
    ENDTRY.

  ENDMETHOD.

  METHOD time_stampl_to_tz.

    DATA lv_tz TYPE c LENGTH 6.

    CLEAR date.
    CLEAR time.
    lv_tz = time_check_zone( tz ).

    " 8: the zone is not in TTZZ, 12: the time stamp is no valid one
    CONVERT TIME STAMP val TIME ZONE lv_tz INTO DATE date TIME time.
    IF sy-subrc >= 8.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |TIME_STAMPL_TO_TZ: { val } cannot be converted to time zone { lv_tz } (sy-subrc { sy-subrc })|.
    ENDIF.

  ENDMETHOD.

  METHOD time_stampl_from_tz.

    DATA lv_tz TYPE c LENGTH 6.

    lv_tz = time_check_zone( tz ).

    " 8: the zone is not in TTZZ, 12: date or time is no valid one
    CONVERT DATE date TIME time INTO TIME STAMP result TIME ZONE lv_tz.
    IF sy-subrc >= 8.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |TIME_STAMPL_FROM_TZ: { date } { time } cannot be converted from time zone { lv_tz } (sy-subrc { sy-subrc })|.
    ENDIF.

  ENDMETHOD.

  METHOD time_check_zone.

    result = c_trim( tz ).
    IF strlen( result ) > 6.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |{ result } is no SAP time zone key (TTZZ, at most six characters)|.
    ENDIF.

  ENDMETHOD.

  METHOD context_info_call.

    DATA lt_param TYPE abap_parmbind_tab.
    FIELD-SYMBOLS <method> TYPE abap_methdescr.
    FIELD-SYMBOLS <value>  TYPE any.

    DATA lv_class TYPE string.
    lv_class = `CL_ABAP_CONTEXT_INFO`.
    DATA temp91 TYPE string.
    temp91 = uname.
    DATA lv_user LIKE temp91.
    lv_user = temp91.
    IF lv_user IS NOT INITIAL.
      DATA temp92 TYPE REF TO cl_abap_classdescr.
      temp92 ?= rtti_describe_by_name( lv_class ).
      DATA lo_class LIKE temp92.
      lo_class = temp92.
      DATA temp93 TYPE string.
      temp93 = to_upper( method ).
      READ TABLE lo_class->methods WITH KEY name = temp93 ASSIGNING <method>.
      IF <method> IS ASSIGNED.
        DATA ls_param LIKE LINE OF <method>-parameters.
        LOOP AT <method>-parameters INTO ls_param
             WHERE parm_kind = cl_abap_objectdescr=>importing.
          DATA temp94 LIKE REF TO lv_user.
          GET REFERENCE OF lv_user INTO temp94.
DATA temp5 TYPE abap_parmbind.
CLEAR temp5.
temp5-name = ls_param-name.
temp5-kind = cl_abap_objectdescr=>exporting.
temp5-value = temp94.
INSERT temp5 INTO TABLE lt_param.
          EXIT.
        ENDLOOP.
      ENDIF.
      IF lt_param IS INITIAL.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = |{ lv_class }=>{ method } answers for the current user only|.
      ENDIF.
    ENDIF.
    DATA lr_value TYPE REF TO data.
    lr_value = dyn_call( class_name = lv_class
                               name       = method
                               t_param    = lt_param ).
    IF lr_value IS BOUND.
      ASSIGN lr_value->* TO <value>.
      DATA temp95 TYPE string.
      temp95 = <value>.
      result = condense( temp95 ).
    ENDIF.

  ENDMETHOD.

  METHOD check_msg_container.

    DATA lv_kind TYPE string.
    lv_kind = rtti_get_type_kind( val ).
    DATA temp14 TYPE xsdboolean.
    temp14 = boolc( lv_kind = cl_abap_datadescr=>typekind_table
OR lv_kind = cl_abap_datadescr=>typekind_struct1
OR lv_kind = cl_abap_datadescr=>typekind_struct2
OR lv_kind = cl_abap_datadescr=>typekind_oref ).
    result = temp14.

  ENDMETHOD.

  METHOD msg_get_by_oref_attri.

    FIELD-SYMBOLS <comp> TYPE any.

    result = is_msg.
    DATA lt_attri_o TYPE abap_attrdescr_tab.
    lt_attri_o = rtti_get_t_attri_by_oref( io_obj ).
    DATA temp96 LIKE LINE OF lt_attri_o.
    DATA ls_attri_o LIKE REF TO temp96.
    LOOP AT lt_attri_o REFERENCE INTO ls_attri_o "#EC CI_SORTSEQ
         WHERE visibility = cv_objectdescr_public.
      " UNASSIGN + IS ASSIGNED, not sy-subrc - the loop-carried case (see
      " error_get_attributes). Here a stale 0 maps the PREVIOUS attribute's
      " value onto this one's name, i.e. a message id, number or placeholder
      " taken from the wrong attribute
      UNASSIGN <comp>.
      ASSIGN io_obj->(ls_attri_o->name) TO <comp>.
      IF <comp> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.
      result = msg_map( name = ls_attri_o->name
                        val  = <comp>
                        msg  = result ).
    ENDLOOP.

  ENDMETHOD.

  METHOD msg_get_internal_tab.

    " the RAP shape is a property of the ROW TYPE: decided on the first
    " structured row and handed down, not asked of every row - the check
    " describes every table component of a row, which a business table of a
    " few thousand rows paid a few thousand times before the box even
    " decided it carries no message at all.
    " And so is "can a row carry a message": a row type without any of the
    " components msg_map looks for maps to an entry with nothing in it, row
    " by row - thousands of empty entries for a business table handed to a
    " message box, which every reader drops again before the data renderer
    " shows the first hundred rows. Such a table has no messages, and says
    " so before its first row is mapped
    DATA lv_rap LIKE abap_false.
    lv_rap = abap_false.
    DATA lv_first LIKE abap_true.
    lv_first = abap_true.
    FIELD-SYMBOLS <row> TYPE ANY.
    LOOP AT it_tab ASSIGNING <row>.
      IF lv_first = abap_true.
        lv_first = abap_false.
        DATA lv_row_kind TYPE string.
        lv_row_kind = rtti_get_type_kind( <row> ).
        IF lv_row_kind = cl_abap_datadescr=>typekind_struct1
            OR lv_row_kind = cl_abap_datadescr=>typekind_struct2.
          lv_rap = check_is_rap_struct( <row> ).
          IF lv_rap = abap_false AND msg_check_struct( <row> ) = abap_false.
            RETURN.
          ENDIF.
        ENDIF.
      ENDIF.
      IF lv_rap = abap_true AND <row> IS NOT INITIAL.
        INSERT LINES OF msg_get_rap( <row> ) INTO TABLE result.
      ELSE.
        INSERT LINES OF msg_get_internal( val          = <row>
                                          iv_check_rap = abap_false ) INTO TABLE result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD rtti_check_class_impl_intf.

    DATA lo_typedescr  TYPE REF TO cl_abap_typedescr.
    DATA lo_classdescr TYPE REF TO cl_abap_classdescr.
    DATA lv_class      TYPE string.
    DATA lv_intf       TYPE string.

    " cached per pair - see gt_class_impl_intf at the declaration
    lv_class = to_upper( class ).
    lv_intf  = to_upper( intf ).

    FIELD-SYMBOLS <ls_hit> TYPE z2ui5_cl_ifm_context=>ty_s_class_impl_intf.
    READ TABLE gt_class_impl_intf WITH KEY name = lv_class intf = lv_intf ASSIGNING <ls_hit>.
    IF <ls_hit> IS ASSIGNED.
      result = <ls_hit>-result.
      RETURN.
    ENDIF.

    " ONE describe: the non-functional form answers "no such class" with
    " sy-subrc rather than an exception, so the separate existence check
    " that used to run first (its own describe of the same class) is not
    " needed here
    TRY.
        cl_abap_classdescr=>describe_by_name( EXPORTING p_name          = lv_class
                                              RECEIVING p_descr_ref     = lo_typedescr
                                              EXCEPTIONS type_not_found = 1 ).
        IF sy-subrc = 0.
          " an interface or a data type carries the name too - the cast is
          " what says "class", and a failed one is a plain abap_false
          lo_classdescr ?= lo_typedescr.
          " a handful of rows per class - the read is not the cost here
          DATA temp97 LIKE sy-subrc.
          READ TABLE lo_classdescr->interfaces WITH KEY name = lv_intf TRANSPORTING NO FIELDS.
          temp97 = sy-subrc.
          DATA temp15 TYPE xsdboolean.
          temp15 = boolc( temp97 = 0 ).
          result = temp15. "#EC CI_SORTSEQ
        ENDIF.

      CATCH cx_sy_move_cast_error ##NO_HANDLER.
        " an interface or a data type - no class, a plain abap_false
      CATCH cx_root.
        " the descriptor failed - not cached, so a class fixed meanwhile is
        " checked anew; rtti_get_class_load_error( ) says why
        RETURN.
    ENDTRY.

    DATA temp98 TYPE z2ui5_cl_ifm_context=>ty_s_class_impl_intf.
    CLEAR temp98.
    temp98-name = lv_class.
    temp98-intf = lv_intf.
    temp98-result = result.
    INSERT temp98 INTO TABLE gt_class_impl_intf.

  ENDMETHOD.

  METHOD rtti_get_class_load_error.

    DATA lo_typedescr TYPE REF TO cl_abap_typedescr.

    TRY.
        cl_abap_classdescr=>describe_by_name( EXPORTING p_name          = to_upper( class )
                                              RECEIVING p_descr_ref     = lo_typedescr
                                              EXCEPTIONS type_not_found = 1 ).
        IF sy-subrc <> 0.
          " no such type at all - that is no load error
          CLEAR result.
        ENDIF.
      CATCH cx_root INTO result ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD time_get_iso_by_stamp.

    " the statements of ajson's format_timestamp, unchanged - the zone as
    " a C(6) constant, the date and the time initial before the
    " conversion, which leaves them alone for a time stamp it refuses
    CONSTANTS lc_utc TYPE c LENGTH 6 VALUE 'UTC'.

    DATA lv_date TYPE d.
    DATA lv_time TYPE t.

    CONVERT TIME STAMP val TIME ZONE lc_utc
      INTO DATE lv_date TIME lv_time.

    result = |{ lv_date+0(4) }-{ lv_date+4(2) }-{ lv_date+6(2) }T{ lv_time+0(2) }:{ lv_time+2(2) }:{ lv_time+4(2) }Z|.

  ENDMETHOD.

  METHOD time_get_iso_by_stampl.

    " the statements of ajson's format_timestampl, unchanged - see
    " time_get_iso_by_stamp; the fraction is taken from the rendered
    " number, not computed
    CONSTANTS lc_utc TYPE c LENGTH 6 VALUE 'UTC'.

    DATA lv_date TYPE d.
    DATA lv_time TYPE t.
    DATA lv_frac TYPE string.
    DATA lv_int  TYPE string.

    CONVERT TIME STAMP val TIME ZONE lc_utc
      INTO DATE lv_date TIME lv_time.

    SPLIT |{ val }| AT `.` INTO lv_int lv_frac.
    lv_frac = shift_right( val = lv_frac
                           sub = `0` ).
    lv_frac = shift_left( val = lv_frac
                          sub = ` ` ).
    IF lv_frac IS INITIAL.
      lv_frac = `0`.
    ENDIF.

    result = |{ lv_date+0(4) }-{ lv_date+4(2) }-{ lv_date+6(2) }T{ lv_time+0(2) }:{ lv_time+2(2) }:{ lv_time+4(2) }| &&
             |.{ lv_frac }Z|.

  ENDMETHOD.

  METHOD x_raise_on_cloud.

    IF check_abap_cloud( ) IS NOT INITIAL.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |{ method }: not available on ABAP Cloud|.
    ENDIF.

  ENDMETHOD.

  METHOD sys_langu.

    " a two-letter ISO code (EN, DE) becomes the one-letter SAP key
    DATA temp99 TYPE string.
    temp99 = val.
    DATA lv_val TYPE string.
    lv_val = c_trim( temp99 ).
    IF strlen( lv_val ) = 2.
      result = lang_iso_to_sap( lv_val ).
    ELSE.
      result = lv_val.
    ENDIF.

  ENDMETHOD.

  METHOD sys_fm_call.

    DATA lv_function TYPE c LENGTH 30.

    lv_function = c_trim_upper( function ).

    CALL FUNCTION lv_function
      PARAMETER-TABLE t_param
      EXCEPTION-TABLE t_exception.
    result = sy-subrc.

  ENDMETHOD.

  METHOD sys_fm_get_interface.

    DATA lr_params      TYPE REF TO data.
    DATA lv_funcname    TYPE c LENGTH 30.
    DATA lv_destination TYPE c LENGTH 32.
    DATA lv_fm          TYPE string.
    FIELD-SYMBOLS <params> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <param>  TYPE any.
    FIELD-SYMBOLS <field>  TYPE any.

    lv_funcname    = c_trim_upper( function ).
    lv_destination = destination.
    CREATE DATA lr_params TYPE STANDARD TABLE OF (`RFC_FUNINT`).
    ASSIGN lr_params->* TO <params>.

    " a static parameter list: RFC takes no parameter table below 7.57
    " (sys_fm_call), the name stays dynamic for ABAP Cloud
    lv_fm = `RFC_GET_FUNCTION_INTERFACE`.
    IF lv_destination IS INITIAL.
      CALL FUNCTION lv_fm
        EXPORTING
          funcname      = lv_funcname
        TABLES
          params        = <params>
        EXCEPTIONS
          fu_not_found  = 1
          error_message = 3
          OTHERS        = 2.
    ELSE.
      CALL FUNCTION lv_fm
        DESTINATION lv_destination
        EXPORTING
          funcname              = lv_funcname
        TABLES
          params                = <params>
        EXCEPTIONS
          fu_not_found          = 1
          system_failure        = 2
          communication_failure = 2
          OTHERS                = 2.
    ENDIF.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |function module { lv_funcname } not found|.
    ENDIF.

    LOOP AT <params> ASSIGNING <param>.
      DATA temp100 TYPE ty_s_fm_param.
      CLEAR temp100.
      DATA ls_param LIKE temp100.
      ls_param = temp100.
      ASSIGN COMPONENT `PARAMCLASS` OF STRUCTURE <param> TO <field>.
      ls_param-paramclass = <field>.
      ASSIGN COMPONENT `PARAMETER` OF STRUCTURE <param> TO <field>.
      DATA temp101 TYPE string.
      temp101 = <field>.
      ls_param-parameter = c_trim( temp101 ).
      ASSIGN COMPONENT `OPTIONAL` OF STRUCTURE <param> TO <field>.
      DATA temp16 TYPE xsdboolean.
      temp16 = boolc( <field> IS NOT INITIAL ).
      ls_param-optional = temp16.

      ASSIGN COMPONENT `TABNAME` OF STRUCTURE <param> TO <field>.
      DATA temp102 TYPE string.
      temp102 = <field>.
      DATA lv_tabname TYPE string.
      lv_tabname = c_trim( temp102 ).
      ASSIGN COMPONENT `FIELDNAME` OF STRUCTURE <param> TO <field>.
      DATA temp103 TYPE string.
      temp103 = <field>.
      DATA lv_fieldname TYPE string.
      lv_fieldname = c_trim( temp103 ).
      IF lv_tabname IS NOT INITIAL AND lv_fieldname IS NOT INITIAL.
        ls_param-typename = |{ lv_tabname }-{ lv_fieldname }|.
      ELSEIF lv_tabname IS NOT INITIAL.
        ls_param-typename = lv_tabname.
      ELSE.
        " a built-in type: EXID is the ABAP type id - C, N, D, T, P, X keep
        " their length (sys_fm_create_param), a string for them was a type
        " conflict of the dynamic call
        ASSIGN COMPONENT `EXID` OF STRUCTURE <param> TO <field>.
        ls_param-exid = <field>.
        ASSIGN COMPONENT `INTLENGTH` OF STRUCTURE <param> TO <field>.
        IF sy-subrc = 0.
          ls_param-intlength = <field>.
        ENDIF.
        ASSIGN COMPONENT `DECIMALS` OF STRUCTURE <param> TO <field>.
        IF sy-subrc = 0.
          ls_param-decimals = <field>.
        ENDIF.
        CASE ls_param-exid.
          WHEN `y`.
            ls_param-typename = `XSTRING`.
          WHEN `I`.
            ls_param-typename = `INT4`.
          WHEN `C` OR `N` OR `D` OR `T` OR `P` OR `X` OR `F`.
            " no name - sys_fm_create_param builds the type
          WHEN OTHERS.
            ls_param-typename = `STRING`.
        ENDCASE.
      ENDIF.

      INSERT ls_param INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD sys_fm_create_param.

    DATA lo_elem TYPE REF TO cl_abap_elemdescr.

    IF param-typename IS INITIAL AND param-exid IS NOT INITIAL.
      DATA temp104 TYPE i.
      IF param-intlength > 0.
        temp104 = param-intlength / cv_char_util_charsize.
      ELSE.
        temp104 = 1.
      ENDIF.
      DATA lv_chars LIKE temp104.
      lv_chars = temp104.
      DATA temp105 TYPE i.
      IF param-intlength > 0.
        temp105 = param-intlength.
      ELSE.
        temp105 = 1.
      ENDIF.
      DATA lv_bytes LIKE temp105.
      lv_bytes = temp105.
      CASE param-exid.
        WHEN `C`.
          lo_elem = cl_abap_elemdescr=>get_c( lv_chars ).
        WHEN `N`.
          lo_elem = cl_abap_elemdescr=>get_n( lv_chars ).
        WHEN `D`.
          lo_elem = cl_abap_elemdescr=>get_d( ).
        WHEN `T`.
          lo_elem = cl_abap_elemdescr=>get_t( ).
        WHEN `P`.
          lo_elem = cl_abap_elemdescr=>get_p( p_length   = lv_bytes
                                              p_decimals = param-decimals ).
        WHEN `X`.
          lo_elem = cl_abap_elemdescr=>get_x( lv_bytes ).
        WHEN `F`.
          lo_elem = cl_abap_elemdescr=>get_f( ).
      ENDCASE.
      IF lo_elem IS BOUND.
        IF param-paramclass = `T`.
          DATA lo_table TYPE REF TO cl_abap_tabledescr.
          lo_table = cl_abap_tabledescr=>create( lo_elem ).
          CREATE DATA result TYPE HANDLE lo_table.
        ELSE.
          CREATE DATA result TYPE HANDLE lo_elem.
        ENDIF.
        RETURN.
      ENDIF.
    ENDIF.

    IF param-paramclass = `T`.
      CREATE DATA result TYPE STANDARD TABLE OF (param-typename).
    ELSE.
      CREATE DATA result TYPE (param-typename).
    ENDIF.

  ENDMETHOD.

  METHOD filter_option_negate.

    result = val.
    CASE result.
      WHEN `EQ`. result = `NE`.
      WHEN `NE`. result = `EQ`.
      WHEN `LT`. result = `GE`.
      WHEN `LE`. result = `GT`.
      WHEN `GT`. result = `LE`.
      WHEN `GE`. result = `LT`.
      WHEN `CP`. result = `NP`.
      WHEN `NP`. result = `CP`.
      WHEN `BT`. result = `NB`.
      WHEN `NB`. result = `BT`.
    ENDCASE.

  ENDMETHOD.

  METHOD filter_sql_quote.

    DATA temp106 TYPE string.
    temp106 = val.
    result = |'{ replace( val  = temp106
                          sub  = `'`
                          with = `''`
                          occ  = 0 ) }'|.

  ENDMETHOD.

  METHOD msg_get_rap_cause_value.

    " the name of an IF_ABAP_BEHV=>T_FAIL_CAUSE value to its base value;
    " -1 for a name this release does not know, which the text keeps
    " the name in a variable: a SWITCH on to_upper( ) becomes a CASE on it
    " in the 7.02 downport, which 7.02 does not take
    DATA lv_cause TYPE string.
    lv_cause = to_upper( name ).
    DATA temp107 TYPE i.
    CASE lv_cause.
      WHEN `UNSPECIFIC`.
        temp107 = 0.
      WHEN `UNAUTHORIZED`.
        temp107 = 401.
      WHEN `NOT_FOUND`.
        temp107 = 404.
      WHEN `CONFLICT`.
        temp107 = 409.
      WHEN `LOCKED`.
        temp107 = 423.
      WHEN `DEPENDENCY`.
        temp107 = 424.
      WHEN `NOT_IMPLEMENTED`.
        temp107 = 501.
      WHEN `DISABLED`.
        temp107 = 4221.
      WHEN `READONLY`.
        temp107 = 4222.
      WHEN OTHERS.
        temp107 = -1.
    ENDCASE.
    result = temp107.

  ENDMETHOD.

  METHOD lock_check_function.

    DATA lv_view TYPE c LENGTH 16.
    DATA lv_rest TYPE string.

    DATA lv_function TYPE string.
    lv_function = c_trim_upper( val ).
    DATA lv_namespace TYPE string.
    lv_namespace = ``.

    " a namespace in front: /ABC/ENQUEUE_EZOBJ - the lock object is /ABC/EZOBJ
    IF strlen( lv_function ) > 1 AND lv_function(1) = `/`.
      DATA lv_end TYPE i.
      lv_end = find( val = lv_function
                           sub = `/`
                           off = 1 ).
      IF lv_end <= 1.
        RETURN.
      ENDIF.
      lv_namespace = substring( val = lv_function
                                len = lv_end + 1 ).
      lv_rest = substring( val = lv_function
                           off = lv_end + 1 ).
    ELSE.
      lv_rest = lv_function.
    ENDIF.

    IF c_starts_with( val    = lv_rest
                      prefix = `ENQUEUE_` ) = abap_true
        OR c_starts_with( val    = lv_rest
                          prefix = `DEQUEUE_` ) = abap_true.
      lv_rest = substring( val = lv_rest
                           off = 8 ).
    ELSE.
      RETURN.
    ENDIF.

    " a character set instead of a regex: PCRE is not on 7.02, POSIX not
    " on ABAP Cloud
    DATA lv_name TYPE string.
    lv_name = |{ lv_namespace }{ lv_rest }|.
    IF lv_rest IS INITIAL
        OR lv_name CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_/`
        OR strlen( lv_name ) > 16.
      RETURN.
    ENDIF.

    IF check_abap_cloud( ) = abap_true.
      TRY.
          dyn_call_obj( class_name = `CL_ABAP_LOCK_OBJECT_FACTORY`
                        name       = `GET_INSTANCE`
                        arg        = lv_name ).
          result = abap_true.
        CATCH cx_root.
          result = abap_false.
      ENDTRY.
      RETURN.
    ENDIF.

    lv_view = lv_name.
    TRY.
        DATA lv_tab TYPE string.
        lv_tab = `DD25L`.
        SELECT SINGLE viewname
          FROM (lv_tab) INTO lv_view
          WHERE viewname = lv_view
            AND aggtype  = 'E'
            AND as4local = 'A'.
        DATA temp17 TYPE xsdboolean.
        temp17 = boolc( sy-subrc = 0 ).
        result = temp17.
      CATCH cx_root.
        result = abap_false.
    ENDTRY.

  ENDMETHOD.

  METHOD sys_fm_raise_subrc.

    IF subrc = 0.
      RETURN.
    ENDIF.

    DATA lv_exception TYPE string.
    lv_exception = `OTHERS`.
    DATA ls_exception LIKE LINE OF t_exception.
    LOOP AT t_exception INTO ls_exception WHERE value = subrc.
      lv_exception = ls_exception-name.
    ENDLOOP.
    DATA lv_msg TYPE string.
    lv_msg = ``.
    IF sy-msgid IS NOT INITIAL.
      lv_msg = |: { text_get( msgid = sy-msgid
                              msgno = sy-msgno
                              v1    = sy-msgv1
                              v2    = sy-msgv2
                              v3    = sy-msgv3
                              v4    = sy-msgv4 ) }|.
    ENDIF.
    RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
      EXPORTING
        val = |{ function } raised { lv_exception }{ lv_msg }|.

  ENDMETHOD.

  METHOD range_check.

    FIELD-SYMBOLS <line>   TYPE any.
    FIELD-SYMBOLS <sign>   TYPE any.
    FIELD-SYMBOLS <option> TYPE any.
    FIELD-SYMBOLS <low>    TYPE any.
    FIELD-SYMBOLS <high>   TYPE any.
    DATA lv_has_include TYPE abap_bool.
    DATA lv_included    TYPE abap_bool.
    DATA lv_match       TYPE abap_bool.

    LOOP AT range ASSIGNING <line>.
      UNASSIGN: <sign>, <option>, <low>, <high>.
      ASSIGN COMPONENT `SIGN` OF STRUCTURE <line> TO <sign>.
      ASSIGN COMPONENT `OPTION` OF STRUCTURE <line> TO <option>.
      ASSIGN COMPONENT `LOW` OF STRUCTURE <line> TO <low>.
      ASSIGN COMPONENT `HIGH` OF STRUCTURE <line> TO <high>.
      IF <sign> IS NOT ASSIGNED OR <option> IS NOT ASSIGNED
          OR <low> IS NOT ASSIGNED OR <high> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.

      lv_match = range_line_check( val    = val
                                   option = <option>
                                   low    = <low>
                                   high   = <high> ).
      " `e` as the token list and the WHERE clause read it: an excluding row
      DATA temp108 TYPE string.
      temp108 = <sign>.
      IF to_upper( temp108 ) = `E`.
        IF lv_match = abap_true.
          RETURN.
        ENDIF.
      ELSE.
        lv_has_include = abap_true.
        IF lv_match = abap_true.
          lv_included = abap_true.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " no include line at all selects everything the excludes left over
    DATA temp18 TYPE xsdboolean.
    temp18 = boolc( lv_has_include = abap_false OR lv_included = abap_true ).
    result = temp18.

  ENDMETHOD.

  METHOD range_line_check.

    " `eq` is EQ, as the token list and the WHERE clause read it
    DATA temp109 TYPE string.
    temp109 = option.
    DATA temp1 TYPE string.
    temp1 = to_upper( temp109 ).
    CASE temp1.
      WHEN `EQ` OR ``.
        DATA temp19 TYPE xsdboolean.
        temp19 = boolc( val = low ).
        result = temp19.
      WHEN `NE`.
        DATA temp20 TYPE xsdboolean.
        temp20 = boolc( val <> low ).
        result = temp20.
      WHEN `GT`.
        DATA temp21 TYPE xsdboolean.
        temp21 = boolc( val > low ).
        result = temp21.
      WHEN `GE`.
        DATA temp22 TYPE xsdboolean.
        temp22 = boolc( val >= low ).
        result = temp22.
      WHEN `LT`.
        DATA temp23 TYPE xsdboolean.
        temp23 = boolc( val < low ).
        result = temp23.
      WHEN `LE`.
        DATA temp24 TYPE xsdboolean.
        temp24 = boolc( val <= low ).
        result = temp24.
      WHEN `BT`.
        DATA temp25 TYPE xsdboolean.
        temp25 = boolc( val >= low AND val <= high ).
        result = temp25.
      WHEN `NB`.
        DATA temp26 TYPE xsdboolean.
        temp26 = boolc( val < low OR val > high ).
        result = temp26.
      WHEN `CP`.
        DATA temp27 TYPE xsdboolean.
        temp27 = boolc( val CP low ).
        result = temp27.
      WHEN `NP`.
        DATA temp28 TYPE xsdboolean.
        temp28 = boolc( val NP low ).
        result = temp28.
    ENDCASE.

  ENDMETHOD.

  METHOD row_get_text.

    FIELD-SYMBOLS <field> TYPE any.

    DATA lv_name TYPE string.
    lv_name = to_upper( name ).
    ASSIGN COMPONENT lv_name OF STRUCTURE row TO <field>.
    IF sy-subrc = 0.
      DATA temp110 TYPE string.
      temp110 = <field>.
      result = c_trim( temp110 ).
    ENDIF.

  ENDMETHOD.

  METHOD db_select_ordered.

    FIELD-SYMBOLS <tab> TYPE STANDARD TABLE.

    DATA lv_tab TYPE string.
    lv_tab = to_upper( c_trim( tabname ) ).
    DATA temp111 TYPE string.
    temp111 = where.
    DATA lv_where LIKE temp111.
    lv_where = temp111.
    DATA temp112 TYPE string.
    temp112 = order_by.
    DATA lv_order LIKE temp112.
    lv_order = temp112.

    result = rtti_create_tab_by_name( lv_tab ).
    ASSIGN result->* TO <tab>.
    IF <tab> IS NOT ASSIGNED.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |DB_TABLE_NOT_FOUND - no table or view { lv_tab }|.
    ENDIF.

    TRY.
        IF max_rows > 0.
          SELECT * FROM (lv_tab) UP TO max_rows ROWS INTO TABLE <tab> WHERE (lv_where) ORDER BY (lv_order).
        ELSE.
          SELECT * FROM (lv_tab) INTO TABLE <tab> WHERE (lv_where) ORDER BY (lv_order).
        ENDIF.
        DATA x TYPE REF TO cx_root.
      CATCH cx_root INTO x.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = x.
    ENDTRY.

  ENDMETHOD.

  METHOD filter_sql_add_dates.

    result = where.
    IF date_from IS NOT INITIAL.
      DATA temp113 TYPE string.
      temp113 = date_from.
      DATA lv_from TYPE string.
      lv_from = |{ column } >= { filter_sql_quote( temp113 ) }|.
      DATA temp114 TYPE string.
      IF result IS INITIAL.
        temp114 = lv_from.
      ELSE.
        temp114 = |( { result } ) AND { lv_from }|.
      ENDIF.
      result = temp114.
    ENDIF.
    IF date_to IS NOT INITIAL.
      DATA temp115 TYPE string.
      temp115 = date_to.
      DATA lv_to TYPE string.
      lv_to = |{ column } <= { filter_sql_quote( temp115 ) }|.
      DATA temp116 TYPE string.
      IF result IS INITIAL.
        temp116 = lv_to.
      ELSE.
        temp116 = |( { result } ) AND { lv_to }|.
      ENDIF.
      result = temp116.
    ENDIF.

  ENDMETHOD.

  METHOD idoc_docnum_in.

    result = c_trim( val ).
    IF result IS NOT INITIAL AND result CO `0123456789` AND strlen( result ) < 16.
      result = |{ repeat( val = `0`
                          occ = 16 - strlen( result ) ) }{ result }|.
    ENDIF.

  ENDMETHOD.

  METHOD idoc_status_text.

    result = c_trim( text ).
    IF result IS INITIAL.
      RETURN.
    ENDIF.
    DATA temp117 TYPE string_table.
    CLEAR temp117.
    INSERT c_trim( v1 ) INTO TABLE temp117.
    INSERT c_trim( v2 ) INTO TABLE temp117.
    INSERT c_trim( v3 ) INTO TABLE temp117.
    INSERT c_trim( v4 ) INTO TABLE temp117.
    DATA lt_value LIKE temp117.
    lt_value = temp117.
    " by number first, so that a value holding `&` is not read again
    DATA lv_out TYPE string.
    lv_out = ``.
    DATA lv_next TYPE i.
    lv_next = 1.
    DATA lv_length TYPE i.
    lv_length = strlen( result ).
    DATA lv_offset TYPE i.
    lv_offset = 0.
    WHILE lv_offset < lv_length.
      DATA lv_char TYPE string.
      lv_char = result+lv_offset(1).
      lv_offset = lv_offset + 1.
      IF lv_char <> `&`.
        lv_out = lv_out && lv_char.
        CONTINUE.
      ENDIF.
      DATA lv_index LIKE lv_next.
      lv_index = lv_next.
      IF lv_offset < lv_length.
        DATA lv_digit TYPE string.
        lv_digit = result+lv_offset(1).
        IF lv_digit CO `1234`.
          lv_index = lv_digit.
          lv_offset = lv_offset + 1.
        ELSE.
          lv_next = lv_next + 1.
        ENDIF.
      ELSE.
        lv_next = lv_next + 1.
      ENDIF.
      IF lv_index <= 4.
        FIELD-SYMBOLS <temp119> LIKE LINE OF lt_value.
        DATA temp120 LIKE sy-tabix.
        temp120 = sy-tabix.
        READ TABLE lt_value INDEX lv_index ASSIGNING <temp119>.
        sy-tabix = temp120.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        lv_out = lv_out && <temp119>.
      ENDIF.
    ENDWHILE.
    result = c_trim( lv_out ).

  ENDMETHOD.

  METHOD idoc_map_row.

    result-docnum           = row_get_text( row  = row
                                            name = `DOCNUM` ).
    result-status           = row_get_text( row  = row
                                            name = `STATUS` ).
    result-direction        = row_get_text( row  = row
                                            name = `DIRECT` ).
    result-message_type     = row_get_text( row  = row
                                            name = `MESTYP` ).
    result-basic_type       = row_get_text( row  = row
                                            name = `IDOCTP` ).
    result-extension        = row_get_text( row  = row
                                            name = `CIMTYP` ).
    result-sender_port      = row_get_text( row  = row
                                            name = `SNDPOR` ).
    result-sender_type      = row_get_text( row  = row
                                            name = `SNDPRT` ).
    result-sender_partner   = row_get_text( row  = row
                                            name = `SNDPRN` ).
    result-receiver_port    = row_get_text( row  = row
                                            name = `RCVPOR` ).
    result-receiver_type    = row_get_text( row  = row
                                            name = `RCVPRT` ).
    result-receiver_partner = row_get_text( row  = row
                                            name = `RCVPRN` ).
    result-created_date     = row_get_text( row  = row
                                            name = `CREDAT` ).
    result-created_time     = row_get_text( row  = row
                                            name = `CRETIM` ).
    result-changed_date     = row_get_text( row  = row
                                            name = `UPDDAT` ).
    result-changed_time     = row_get_text( row  = row
                                            name = `UPDTIM` ).

  ENDMETHOD.

  METHOD idoc_search.

    DATA lt_filter TYPE ty_t_filter_multi.
    FIELD-SYMBOLS <rows> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <row>  TYPE any.

    x_raise_on_cloud( `idoc_search` ).

    " DOCNUM is NUMC 16: a number is compared with its leading zeros
    DATA lt_docnum LIKE t_docnum.
    lt_docnum = t_docnum.
    FIELD-SYMBOLS <ls_docnum> LIKE LINE OF lt_docnum.
    LOOP AT lt_docnum ASSIGNING <ls_docnum>.
      <ls_docnum>-low  = idoc_docnum_in( <ls_docnum>-low ).
      <ls_docnum>-high = idoc_docnum_in( <ls_docnum>-high ).
    ENDLOOP.

    DATA temp121 TYPE z2ui5_cl_ifm_context=>ty_s_filter_multi.
    CLEAR temp121.
    temp121-name = `DOCNUM`.
    temp121-t_range = lt_docnum.
    INSERT temp121 INTO TABLE lt_filter.
    DATA temp122 TYPE z2ui5_cl_ifm_context=>ty_s_filter_multi.
    CLEAR temp122.
    temp122-name = `STATUS`.
    temp122-t_range = t_status.
    INSERT temp122 INTO TABLE lt_filter.
    DATA temp123 TYPE z2ui5_cl_ifm_context=>ty_s_filter_multi.
    CLEAR temp123.
    temp123-name = `DIRECT`.
    temp123-t_range = t_direction.
    INSERT temp123 INTO TABLE lt_filter.
    DATA temp124 TYPE z2ui5_cl_ifm_context=>ty_s_filter_multi.
    CLEAR temp124.
    temp124-name = `MESTYP`.
    temp124-t_range = t_message_type.
    INSERT temp124 INTO TABLE lt_filter.
    DATA temp125 TYPE z2ui5_cl_ifm_context=>ty_s_filter_multi.
    CLEAR temp125.
    temp125-name = `IDOCTP`.
    temp125-t_range = t_basic_type.
    INSERT temp125 INTO TABLE lt_filter.
    DATA lv_where TYPE string.
    lv_where = filter_get_sql_where( lt_filter ).

    " the partner on either side
    IF t_partner IS NOT INITIAL.
      DATA temp126 TYPE z2ui5_cl_ifm_context=>ty_t_filter_multi.
      CLEAR temp126.
      DATA temp127 LIKE LINE OF temp126.
      temp127-name = `SNDPRN`.
      temp127-t_range = t_partner.
      INSERT temp127 INTO TABLE temp126.
      DATA lv_sender TYPE string.
      lv_sender = filter_get_sql_where( temp126 ).
      DATA temp128 TYPE z2ui5_cl_ifm_context=>ty_t_filter_multi.
      CLEAR temp128.
      DATA temp129 LIKE LINE OF temp128.
      temp129-name = `RCVPRN`.
      temp129-t_range = t_partner.
      INSERT temp129 INTO TABLE temp128.
      DATA lv_receiver TYPE string.
      lv_receiver = filter_get_sql_where( temp128 ).
      IF lv_sender IS NOT INITIAL AND lv_receiver IS NOT INITIAL.
        DATA lv_partner TYPE string.
        lv_partner = |( ( { lv_sender } ) OR ( { lv_receiver } ) )|.
        DATA temp130 TYPE string.
        IF lv_where IS INITIAL.
          temp130 = lv_partner.
        ELSE.
          temp130 = |( { lv_where } ) AND { lv_partner }|.
        ENDIF.
        lv_where = temp130.
      ENDIF.
    ENDIF.

    lv_where = filter_sql_add_dates( where     = lv_where
                                     column    = `CREDAT`
                                     date_from = date_from
                                     date_to   = date_to ).

    DATA lr_rows TYPE REF TO data.
    lr_rows = db_select_ordered( tabname  = `EDIDC`
                                       where    = lv_where
                                       order_by = `CREDAT DESCENDING, CRETIM DESCENDING, DOCNUM DESCENDING`
                                       max_rows = max_rows ).
    ASSIGN lr_rows->* TO <rows>.
    LOOP AT <rows> ASSIGNING <row>.
      INSERT idoc_map_row( <row> ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD idoc_map_status.

    result-counter = row_get_text( row  = row
                                   name = `COUNTR` ).
    result-date    = row_get_text( row  = row
                                   name = `LOGDAT` ).
    result-time    = row_get_text( row  = row
                                   name = `LOGTIM` ).
    result-status  = row_get_text( row  = row
                                   name = `STATUS` ).
    result-msgtype = row_get_text( row  = row
                                   name = `STATYP` ).
    result-msgid   = row_get_text( row  = row
                                   name = `STAMID` ).
    result-msgno   = row_get_text( row  = row
                                   name = `STAMNO` ).
    result-user    = row_get_text( row  = row
                                   name = `UNAME` ).
    result-program = row_get_text( row  = row
                                   name = `REPID` ).
    result-segment = row_get_text( row  = row
                                   name = `SEGNUM` ).
    result-field   = row_get_text( row  = row
                                   name = `SEGFLD` ).
    " the text of a record without a message id; idoc_get_status puts the
    " T100 message in its place where there is one
    result-text    = idoc_status_text( text = row_get_text( row  = row
                                                            name = `STATXT` )
                                       v1   = row_get_text( row  = row
                                                            name = `STAPA1` )
                                       v2   = row_get_text( row  = row
                                                            name = `STAPA2` )
                                       v3   = row_get_text( row  = row
                                                            name = `STAPA3` )
                                       v4   = row_get_text( row  = row
                                                            name = `STAPA4` ) ).

  ENDMETHOD.

  METHOD idoc_get_status.

    TYPES:
      BEGIN OF ty_s_teds2,
        status TYPE c LENGTH 2,
        descrp TYPE c LENGTH 70,
      END OF ty_s_teds2.
    TYPES temp6 TYPE STANDARD TABLE OF ty_s_teds2 WITH DEFAULT KEY.
DATA lt_teds2 TYPE temp6.
    FIELD-SYMBOLS <rows> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <row>  TYPE any.

    x_raise_on_cloud( `idoc_get_status` ).

    DATA lv_docnum TYPE string.
    lv_docnum = idoc_docnum_in( docnum ).
    IF lv_docnum IS INITIAL.
      RETURN.
    ENDIF.

    DATA lr_rows TYPE REF TO data.
    lr_rows = db_select_ordered( tabname  = `EDIDS`
                                       where    = |DOCNUM = { filter_sql_quote( lv_docnum ) }|
                                       order_by = `LOGDAT, LOGTIM, COUNTR`
                                       max_rows = 0 ).
    ASSIGN lr_rows->* TO <rows>.
    IF <rows> IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        DATA lv_tab TYPE string.
        lv_tab = `TEDS2`.
        DATA lv_langu TYPE z2ui5_cl_ifm_context=>ty_syst-langu.
        lv_langu = context_get_sy( )-langu.
        SELECT status descrp FROM (lv_tab) INTO CORRESPONDING FIELDS OF TABLE lt_teds2 WHERE langua = lv_langu
          ORDER BY status.
      CATCH cx_root.
        CLEAR lt_teds2.
    ENDTRY.

    FIELD-SYMBOLS <ls_teds2> LIKE LINE OF lt_teds2.
    LOOP AT <rows> ASSIGNING <row>.
      DATA ls_status TYPE z2ui5_cl_ifm_context=>ty_s_idoc_status.
      ls_status = idoc_map_status( <row> ).
      UNASSIGN <ls_teds2>.
      READ TABLE lt_teds2 WITH KEY status = ls_status-status ASSIGNING <ls_teds2>.
      IF <ls_teds2> IS ASSIGNED.
        DATA temp131 TYPE string.
        temp131 = <ls_teds2>-descrp.
        ls_status-status_text = c_trim( temp131 ).
      ENDIF.
      IF ls_status-msgid IS NOT INITIAL.
        TRY.
            DATA lv_text TYPE string.
            lv_text = text_get( msgid = ls_status-msgid
                                      msgno = ls_status-msgno
                                      v1    = row_get_text( row  = <row>
                                                            name = `STAPA1` )
                                      v2    = row_get_text( row  = <row>
                                                            name = `STAPA2` )
                                      v3    = row_get_text( row  = <row>
                                                            name = `STAPA3` )
                                      v4    = row_get_text( row  = <row>
                                                            name = `STAPA4` ) ).
            IF lv_text IS NOT INITIAL.
              ls_status-text = lv_text.
            ENDIF.
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
      ENDIF.
      INSERT ls_status INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD sys_fm_bind.

    DATA ls_interface TYPE ty_s_fm_param.
    DATA lv_found     TYPE abap_bool.
    FIELD-SYMBOLS <target> TYPE any.

    CLEAR ref.
    DATA lv_name TYPE string.
    lv_name = c_trim_upper( name ).
    LOOP AT t_interface INTO ls_interface WHERE parameter = lv_name AND paramclass <> `X`.
      lv_found = abap_true.
      EXIT.
    ENDLOOP.

    IF lv_found = abap_true.
      TRY.
          ref = sys_fm_create_param( ls_interface ).
        CATCH cx_root.
          " a parameter without a type the dictionary knows
          CLEAR ref.
      ENDTRY.
    ENDIF.
    IF ref IS NOT BOUND.
      IF optional = abap_true.
        RETURN.
      ENDIF.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING
          val = |{ function }: no parameter { lv_name }|.
    ENDIF.

    IF value IS SUPPLIED.
      ASSIGN ref->* TO <target>.
      <target> = value.
    ENDIF.

    DATA temp132 TYPE abap_func_parmbind.
    CLEAR temp132.
    temp132-name = lv_name.
    DATA temp6 LIKE temp132-kind.
    CASE ls_interface-paramclass.
      WHEN `I`.
        temp6 = abap_func_exporting.
      WHEN `E`.
        temp6 = abap_func_importing.
      WHEN `C`.
        temp6 = abap_func_changing.
      WHEN OTHERS.
        temp6 = abap_func_tables.
    ENDCASE.
    temp132-kind = temp6.
    temp132-value = ref.
    INSERT temp132 INTO TABLE t_param.

  ENDMETHOD.

  METHOD sys_fm_bind_missing.

    " an exporting parameter of the module is never mandatory for a caller
    DATA ls_interface LIKE LINE OF t_interface.
    LOOP AT t_interface INTO ls_interface
         WHERE optional = abap_false AND paramclass <> `X` AND paramclass <> `E`.
      DATA temp133 LIKE sy-subrc.
      READ TABLE t_param WITH KEY name = ls_interface-parameter TRANSPORTING NO FIELDS.
      temp133 = sy-subrc.
      IF temp133 = 0.
        CONTINUE.
      ENDIF.
      sys_fm_bind( EXPORTING function    = function
                             t_interface = t_interface
                             name        = ls_interface-parameter
                             optional    = abap_true
                   CHANGING  t_param     = t_param ).
    ENDLOOP.

  ENDMETHOD.

  METHOD idoc_reprocess.

    DATA lv_function TYPE string VALUE `APPLICATION_IDOC_POST_IMMEDIAT`.
    DATA lt_param    TYPE abap_func_parmbind_tab.
    DATA lr_control  TYPE REF TO data.
    DATA lv_table    TYPE string.
    FIELD-SYMBOLS <rows>     TYPE STANDARD TABLE.
    FIELD-SYMBOLS <row>      TYPE any.
    FIELD-SYMBOLS <controls> TYPE STANDARD TABLE.

    DATA lv_docnum TYPE string.
    lv_docnum = idoc_docnum_in( docnum ).
    IF lv_docnum IS INITIAL.
      x_raise( `idoc_reprocess: the IDoc number is missing` ).
    ENDIF.
    x_raise_on_cloud( `idoc_reprocess` ).

    DATA lv_where TYPE string.
    lv_where = |DOCNUM = { filter_sql_quote( lv_docnum ) }|.
    DATA lr_rows TYPE REF TO data.
    lr_rows = db_select_ordered( tabname  = `EDIDC`
                                       where    = lv_where
                                       order_by = `DOCNUM`
                                       max_rows = 1 ).
    ASSIGN lr_rows->* TO <rows>.
    IF <rows> IS INITIAL.
      x_raise( |idoc_reprocess: no IDoc { lv_docnum }| ).
    ENDIF.
    LOOP AT <rows> ASSIGNING <row>.
      EXIT.
    ENDLOOP.
    IF row_get_text( row  = <row>
                     name = `DIRECT` ) <> `2`.
      x_raise( |idoc_reprocess: IDoc { lv_docnum } is not inbound| ).
    ENDIF.

    TRY.
        " the table of control records: found by its type, whatever the
        " release names the parameter
        DATA lt_interface TYPE z2ui5_cl_ifm_context=>ty_t_fm_param.
        lt_interface = sys_fm_get_interface( lv_function ).
        DATA ls_interface LIKE LINE OF lt_interface.
        LOOP AT lt_interface INTO ls_interface WHERE paramclass = `T` AND typename = `EDIDC`.
          lv_table = ls_interface-parameter.
          EXIT.
        ENDLOOP.
        IF lv_table IS INITIAL.
          x_raise( |{ lv_function }: no table of control records in this release| ).
        ENDIF.
        sys_fm_bind( EXPORTING function    = lv_function
                               t_interface = lt_interface
                               name        = lv_table
                     IMPORTING ref         = lr_control
                     CHANGING  t_param     = lt_param ).
        sys_fm_bind_missing( EXPORTING function    = lv_function
                                       t_interface = lt_interface
                             CHANGING  t_param     = lt_param ).
        ASSIGN lr_control->* TO <controls>.
        INSERT <row> INTO TABLE <controls>.

        DATA temp134 TYPE abap_func_excpbind_tab.
        CLEAR temp134.
        DATA temp135 LIKE LINE OF temp134.
        temp135-name = `ERROR_MESSAGE`.
        temp135-value = 1.
        INSERT temp135 INTO TABLE temp134.
        temp135-name = `OTHERS`.
        temp135-value = 2.
        INSERT temp135 INTO TABLE temp134.
        DATA lt_exception LIKE temp134.
        lt_exception = temp134.
        sys_fm_raise_subrc( function    = lv_function
                            subrc       = sys_fm_call( function    = lv_function
                                                       t_param     = lt_param
                                                       t_exception = lt_exception )
                            t_exception = lt_exception ).

        DATA lx TYPE REF TO z2ui5_cx_ifm_error.
      CATCH z2ui5_cx_ifm_error INTO lx.
        RAISE EXCEPTION lx.
        DATA x TYPE REF TO cx_root.
      CATCH cx_root INTO x.
        RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
          EXPORTING
            val = x.
    ENDTRY.

    " the status the application left the IDoc in
    UNASSIGN <rows>.
    lr_rows = db_select_ordered( tabname  = `EDIDC`
                                 where    = lv_where
                                 order_by = `DOCNUM`
                                 max_rows = 1 ).
    ASSIGN lr_rows->* TO <rows>.
    LOOP AT <rows> ASSIGNING <row>.
      result = row_get_text( row  = <row>
                             name = `STATUS` ).
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
