"! Placeholder until the core of src/00 exists - removed with task 1.1.
CLASS z2ui5_cl_ifm_placeholder DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! The name of the addon.
    "! @parameter result | the short name
    CLASS-METHODS name
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS z2ui5_cl_ifm_placeholder IMPLEMENTATION.

  METHOD name.
    result = `IFM`.
  ENDMETHOD.

ENDCLASS.
