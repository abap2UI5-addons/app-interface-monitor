"! A source whose messages remain in their native store.
INTERFACE z2ui5_if_ifm_adapter PUBLIC.
  "! Source prefix for message IDs.
  METHODS name RETURNING VALUE(result) TYPE string.
  "! Read the matching window before combined paging.
  METHODS read_messages
    IMPORTING filter TYPE z2ui5_if_ifm_types=>ty_s_filter
    RETURNING VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_message.
  "! Read one native message.
  METHODS read
    IMPORTING message_id TYPE string
    RETURNING VALUE(result) TYPE z2ui5_if_ifm_types=>ty_s_message.
  "! Retry one authorized failed message.
  METHODS restart IMPORTING message_id TYPE string.
ENDINTERFACE.
