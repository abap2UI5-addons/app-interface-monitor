CLASS z2ui5_cl_demo_data DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_ifm_handler.
    CLASS-METHODS seed RAISING cx_static_check.
ENDCLASS.

CLASS z2ui5_cl_demo_data IMPLEMENTATION.
  METHOD seed.
    DATA config TYPE z2ui5_if_ifm_types=>ty_s_interface.
    config-name = 'WEB_ORDERS'.
    config-direction = 'IN'.
    config-description = 'Web shop orders'.
    config-handler = 'Z2UI5_CL_DEMO_DATA'.
    z2ui5_cl_ifm=>register( config ).
    z2ui5_cl_ifm=>process( interface = config-name partner = 'SHOP'
      key = 'SO-1041' payload = `{"order":"SO-1041","customer":"1000"}` ).
    z2ui5_cl_ifm=>process( interface = config-name partner = 'SHOP'
      key = 'SO-1042' payload = `{"order":"SO-1042","customer":"9999"}` ).
  ENDMETHOD.

  METHOD z2ui5_if_ifm_handler~process.
    IF message->payload( ) NS `"1000"`.
      RAISE EXCEPTION TYPE z2ui5_cx_ifm_error
        EXPORTING val = `Unknown customer. Change the customer to 1000 and process again.`.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
