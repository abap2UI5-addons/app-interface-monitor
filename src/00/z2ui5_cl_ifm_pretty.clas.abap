"! The content of a message as a person reads it: JSON and XML indented by
"! two blanks a level, anything else as it is. No parser - a walk over the
"! characters that keeps every value as it was written. What does not come
"! out even (a bracket or a tag too many) is returned unchanged.
CLASS z2ui5_cl_ifm_pretty DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! The indentation of one level.
    CONSTANTS c_indent TYPE string VALUE `  `.

    "! The content indented: JSON when it begins with { or [, XML when it
    "! begins with &lt;, else unchanged. Never raises.
    "! @parameter val    | the content
    "! @parameter result | the content indented, lines separated by a line feed
    CLASS-METHODS pretty
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! JSON indented: an object or an array opens a level, a comma ends a
    "! line, a colon is followed by a blank; strings are kept as they are.
    "! @parameter val    | the JSON
    "! @parameter result | the JSON indented; val unchanged when the brackets do not come out even
    CLASS-METHODS json
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! XML indented: an element a line, its children a level further in; an
    "! element with only text keeps it on its line.
    "! @parameter val    | the XML
    "! @parameter result | the XML indented; val unchanged when the tags do not come out even
    CLASS-METHODS xml
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.
    "! val with every line feed, carriage return and tab turned into a blank
    CLASS-METHODS blanks
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS line
      IMPORTING
        !level        TYPE i
        !text         TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS z2ui5_cl_ifm_pretty IMPLEMENTATION.

  METHOD pretty.
    " a line feed, a carriage return or a tab before the first bracket or
    " tag is whitespace too
    DATA lv_text TYPE string.
    lv_text = condense( blanks( val ) ).
    IF lv_text IS INITIAL.
      result = val.
      RETURN.
    ENDIF.
    DATA temp1 TYPE string.
    temp1 = substring( val = lv_text len = 1 ).
    CASE temp1.
      WHEN `{` OR `[`.
        result = json( val ).
      WHEN `<`.
        result = xml( val ).
      WHEN OTHERS.
        result = val.
    ENDCASE.
  ENDMETHOD.

  METHOD json.
    DATA lv_level     TYPE i.
    DATA lv_in_string TYPE abap_bool.
    DATA lv_escaped   TYPE abap_bool.
    DATA lv_line      TYPE string.
    DATA lt_line      TYPE string_table.

    DATA lv_length TYPE i.
    lv_length = strlen( val ).
    DATA lv_pos TYPE i.
    lv_pos = 0.
    WHILE lv_pos < lv_length.
      DATA lv_char TYPE string.
      lv_char = substring( val = val off = lv_pos len = 1 ).
      lv_pos = lv_pos + 1.

      IF lv_in_string = abap_true.
        lv_line = lv_line && lv_char.
        IF lv_escaped = abap_true.
          lv_escaped = abap_false.
        ELSEIF lv_char = `\`.
          lv_escaped = abap_true.
        ELSEIF lv_char = `"`.
          lv_in_string = abap_false.
        ENDIF.
        CONTINUE.
      ENDIF.

      CASE lv_char.
        WHEN `"`.
          lv_in_string = abap_true.
          lv_line = lv_line && lv_char.
        WHEN `{` OR `[`.
          " an empty object or array stays on its line
          DATA lv_next TYPE string.
          lv_next = shift_left( substring( val = val off = lv_pos ) ).
          IF lv_next IS NOT INITIAL
             AND ( ( lv_char = `{` AND substring( val = lv_next len = 1 ) = `}` )
                OR ( lv_char = `[` AND substring( val = lv_next len = 1 ) = `]` ) ).
            lv_line = lv_line && lv_char && substring( val = lv_next len = 1 ).
            lv_pos = lv_length - strlen( lv_next ) + 1.
            CONTINUE.
          ENDIF.
          INSERT line( level = lv_level text = lv_line && lv_char ) INTO TABLE lt_line.
          CLEAR lv_line.
          lv_level = lv_level + 1.
        WHEN `}` OR `]`.
          IF lv_line IS NOT INITIAL.
            INSERT line( level = lv_level text = lv_line ) INTO TABLE lt_line.
          ENDIF.
          lv_level = lv_level - 1.
          IF lv_level < 0.
            result = val.
            RETURN.
          ENDIF.
          lv_line = lv_char.
        WHEN `,`.
          INSERT line( level = lv_level text = lv_line && lv_char ) INTO TABLE lt_line.
          CLEAR lv_line.
        WHEN `:`.
          lv_line = lv_line && `: `.
        WHEN ` ` OR cl_abap_char_utilities=>newline OR cl_abap_char_utilities=>horizontal_tab OR cl_abap_char_utilities=>cr_lf(1).
          " whitespace between the tokens goes - the lines carry their own
        WHEN OTHERS.
          lv_line = lv_line && lv_char.
      ENDCASE.
    ENDWHILE.

    IF lv_level <> 0 OR lv_in_string = abap_true.
      result = val.
      RETURN.
    ENDIF.
    IF lv_line IS NOT INITIAL.
      INSERT line( level = lv_level text = lv_line ) INTO TABLE lt_line.
    ENDIF.
    result = concat_lines_of( table = lt_line
                              sep   = cl_abap_char_utilities=>newline ).
  ENDMETHOD.

  METHOD xml.
    TYPES:
      BEGIN OF ty_s_token,
        text TYPE string,
        "! OPEN, CLOSE, EMPTY (self-closing, declaration, comment) or TEXT
        kind TYPE string,
      END OF ty_s_token.
    DATA lt_token TYPE STANDARD TABLE OF ty_s_token WITH DEFAULT KEY.
    DATA lt_line  TYPE string_table.
    DATA lv_level TYPE i.

    " the tags and the texts between them
    DATA lv_rest LIKE val.
    lv_rest = val.
    WHILE lv_rest IS NOT INITIAL.
      DATA lv_open TYPE i.
      lv_open = find( val = lv_rest sub = `<` ).
      IF lv_open < 0.
        DATA lv_text TYPE string.
        lv_text = condense( blanks( lv_rest ) ).
        IF lv_text IS NOT INITIAL.
          DATA temp11 TYPE ty_s_token.
          CLEAR temp11.
          temp11-text = lv_text.
          temp11-kind = `TEXT`.
          INSERT temp11 INTO TABLE lt_token.
        ENDIF.
        EXIT.
      ENDIF.
      IF lv_open > 0.
        " the line breaks and the indentation between the tags go
        lv_text = condense( blanks( substring( val = lv_rest len = lv_open ) ) ).
        IF lv_text IS NOT INITIAL.
          DATA temp12 TYPE ty_s_token.
          CLEAR temp12.
          temp12-text = lv_text.
          temp12-kind = `TEXT`.
          INSERT temp12 INTO TABLE lt_token.
        ENDIF.
      ENDIF.
      DATA lv_close TYPE i.
      lv_close = find( val = lv_rest sub = `>` off = lv_open ).
      IF lv_close < 0.
        result = val.
        RETURN.
      ENDIF.
      DATA lv_tag TYPE string.
      lv_tag = substring( val = lv_rest off = lv_open len = lv_close - lv_open + 1 ).
      DATA temp13 TYPE ty_s_token.
      CLEAR temp13.
      temp13-text = lv_tag.
      DATA temp1 TYPE ty_s_token-kind.
      IF strlen( lv_tag ) > 1 AND substring( val = lv_tag off = 1 len = 1 ) = `/`.
        temp1 = `CLOSE`.
      ELSEIF strlen( lv_tag ) > 1 AND substring( val = lv_tag off = 1 len = 1 ) CA `?!`.
        temp1 = `EMPTY`.
      ELSEIF strlen( lv_tag ) > 2 AND substring( val = lv_tag off = strlen( lv_tag ) - 2 len = 1 ) = `/`.
        temp1 = `EMPTY`.
      ELSE.
        temp1 = `OPEN`.
      ENDIF.
      temp13-kind = temp1.
      INSERT temp13 INTO TABLE lt_token.
      lv_rest = substring( val = lv_rest off = lv_close + 1 ).
    ENDWHILE.

    DATA lv_index TYPE i.
    lv_index = 1.
    WHILE lv_index <= lines( lt_token ).
      DATA ls_token LIKE LINE OF lt_token.
      FIELD-SYMBOLS <temp2> LIKE LINE OF lt_token.
      DATA temp3 LIKE sy-tabix.
      temp3 = sy-tabix.
      READ TABLE lt_token INDEX lv_index ASSIGNING <temp2>.
      sy-tabix = temp3.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      ls_token = <temp2>.
      CASE ls_token-kind.
        WHEN `OPEN`.
          " an element with only a text stays on one line
          FIELD-SYMBOLS <temp14> LIKE LINE OF lt_token.
          DATA temp15 LIKE sy-tabix.
          IF lv_index + 2 <= lines( lt_token ).
            temp15 = sy-tabix.
            READ TABLE lt_token INDEX lv_index + 1 ASSIGNING <temp14>.
            sy-tabix = temp15.
            IF sy-subrc <> 0.
              ASSERT 1 = 0.
            ENDIF.
          ENDIF.
          FIELD-SYMBOLS <temp4> LIKE LINE OF lt_token.
          DATA temp5 LIKE sy-tabix.
          IF lv_index + 2 <= lines( lt_token ) AND <temp14>-kind = `TEXT`.
            temp5 = sy-tabix.
            READ TABLE lt_token INDEX lv_index + 2 ASSIGNING <temp4>.
            sy-tabix = temp5.
            IF sy-subrc <> 0.
              ASSERT 1 = 0.
            ENDIF.
          ENDIF.
          IF lv_index + 2 <= lines( lt_token )
             AND <temp14>-kind = `TEXT`
             AND <temp4>-kind = `CLOSE`.
            FIELD-SYMBOLS <temp16> LIKE LINE OF lt_token.
            DATA temp17 LIKE sy-tabix.
            temp17 = sy-tabix.
            READ TABLE lt_token INDEX lv_index + 1 ASSIGNING <temp16>.
            sy-tabix = temp17.
            IF sy-subrc <> 0.
              ASSERT 1 = 0.
            ENDIF.
            FIELD-SYMBOLS <temp6> LIKE LINE OF lt_token.
            DATA temp7 LIKE sy-tabix.
            temp7 = sy-tabix.
            READ TABLE lt_token INDEX lv_index + 2 ASSIGNING <temp6>.
            sy-tabix = temp7.
            IF sy-subrc <> 0.
              ASSERT 1 = 0.
            ENDIF.
            INSERT line( level = lv_level
                         text  = ls_token-text && <temp16>-text && <temp6>-text ) INTO TABLE lt_line.
            lv_index = lv_index + 3.
            CONTINUE.
          ENDIF.
          INSERT line( level = lv_level text = ls_token-text ) INTO TABLE lt_line.
          lv_level = lv_level + 1.
        WHEN `CLOSE`.
          lv_level = lv_level - 1.
          IF lv_level < 0.
            result = val.
            RETURN.
          ENDIF.
          INSERT line( level = lv_level text = ls_token-text ) INTO TABLE lt_line.
        WHEN OTHERS.
          INSERT line( level = lv_level text = ls_token-text ) INTO TABLE lt_line.
      ENDCASE.
      lv_index = lv_index + 1.
    ENDWHILE.

    IF lv_level <> 0.
      result = val.
      RETURN.
    ENDIF.
    result = concat_lines_of( table = lt_line
                              sep   = cl_abap_char_utilities=>newline ).
  ENDMETHOD.

  METHOD blanks.
    result = translate( val  = val
                        from = |\n\r\t|
                        to   = `   ` ).
  ENDMETHOD.

  METHOD line.
    DO level TIMES.
      result = result && c_indent.
    ENDDO.
    result = result && text.
  ENDMETHOD.

ENDCLASS.
