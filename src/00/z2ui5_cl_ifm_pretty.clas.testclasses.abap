"! JSON and XML indented, everything else unchanged.
CLASS ltcl_pretty DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS lines_of
      IMPORTING
        !val          TYPE string
      RETURNING
        VALUE(result) TYPE string_table.

    METHODS json_object        FOR TESTING.
    METHODS json_strings_kept  FOR TESTING.
    METHODS json_empty         FOR TESTING.
    METHODS json_uneven        FOR TESTING.
    METHODS xml_elements       FOR TESTING.
    METHODS xml_indented       FOR TESTING.
    METHODS xml_uneven         FOR TESTING.
    METHODS pretty_chooses     FOR TESTING.

ENDCLASS.


CLASS ltcl_pretty IMPLEMENTATION.

  METHOD lines_of.
    SPLIT val AT cl_abap_char_utilities=>newline INTO TABLE result.
  ENDMETHOD.

  METHOD json_object.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( `{` )
                                  ( `  "order": "4500000001",` )
                                  ( `  "items": [` )
                                  ( `    {` )
                                  ( `      "material": "4711",` )
                                  ( `      "quantity": 2` )
                                  ( `    }` )
                                  ( `  ]` )
                                  ( `}` ) )
        act = lines_of( z2ui5_cl_ifm_pretty=>json( `{"order":"4500000001", "items":[{"material":"4711","quantity":2}]}` ) ) ).
  ENDMETHOD.

  METHOD json_strings_kept.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( `{` )
                                  ( `  "text": "a, b: {c} [d] \"e\""` )
                                  ( `}` ) )
        act = lines_of( z2ui5_cl_ifm_pretty=>json( `{"text":"a, b: {c} [d] \"e\""}` ) ) ).
  ENDMETHOD.

  METHOD json_empty.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( `{` )
                                  ( `  "a": {},` )
                                  ( `  "b": []` )
                                  ( `}` ) )
        act = lines_of( z2ui5_cl_ifm_pretty=>json( `{"a":{ },"b":[]}` ) ) ).
  ENDMETHOD.

  METHOD json_uneven.
    cl_abap_unit_assert=>assert_equals( exp = `{"a":1`
                                        act = z2ui5_cl_ifm_pretty=>json( `{"a":1` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `{"a":1}}`
                                        act = z2ui5_cl_ifm_pretty=>json( `{"a":1}}` ) ).
  ENDMETHOD.

  METHOD xml_elements.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( `<?xml version="1.0"?>` )
                                  ( `<order id="1">` )
                                  ( `  <customer>ACME GmbH</customer>` )
                                  ( `  <items>` )
                                  ( `    <item/>` )
                                  ( `  </items>` )
                                  ( `</order>` ) )
        act = lines_of( z2ui5_cl_ifm_pretty=>xml( `<?xml version="1.0"?><order id="1"><customer>ACME GmbH</customer>` &&
                                                  `<items> <item/> </items></order>` ) ) ).
  ENDMETHOD.

  METHOD xml_indented.
    " XML that has line breaks between its tags already - as the content
    " the app saved after Edit - comes out as it went in
    DATA(lv_xml) = concat_lines_of( table = VALUE string_table( ( `<order>` )
                                                                ( `  <customer>ACME GmbH</customer>` )
                                                                ( `</order>` ) )
                                    sep   = cl_abap_char_utilities=>newline ).

    cl_abap_unit_assert=>assert_equals( exp = lv_xml
                                        act = z2ui5_cl_ifm_pretty=>xml( lv_xml ) ).
  ENDMETHOD.

  METHOD xml_uneven.
    cl_abap_unit_assert=>assert_equals( exp = `<a><b></a>`
                                        act = z2ui5_cl_ifm_pretty=>xml( `<a><b></a>` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `<a`
                                        act = z2ui5_cl_ifm_pretty=>xml( `<a` ) ).
  ENDMETHOD.

  METHOD pretty_chooses.
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lines_of( z2ui5_cl_ifm_pretty=>pretty( ` {"a":1}` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lines_of( z2ui5_cl_ifm_pretty=>pretty( `<a><b/></a>` ) ) ) ).
    " a line break before the first bracket
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lines_of( z2ui5_cl_ifm_pretty=>pretty( cl_abap_char_utilities=>newline && `{"a":1}` ) ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = `order 4711`
                                        act = z2ui5_cl_ifm_pretty=>pretty( `order 4711` ) ).
    cl_abap_unit_assert=>assert_initial( z2ui5_cl_ifm_pretty=>pretty( `` ) ).
  ENDMETHOD.

ENDCLASS.
