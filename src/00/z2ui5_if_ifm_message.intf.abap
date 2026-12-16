"! A message as its handler sees it: what came in, and the business keys and
"! the partner the handler finds while it processes it.
INTERFACE z2ui5_if_ifm_message PUBLIC.

  "! The id of the message.
  "! @parameter result | the id
  METHODS id
    RETURNING
      VALUE(result) TYPE string.

  "! The interface the message belongs to.
  "! @parameter result | the name of the interface
  METHODS interface
    RETURNING
      VALUE(result) TYPE string.

  "! The content of the message - its current version.
  "! @parameter result | the content, as it was received or last corrected
  METHODS payload
    RETURNING
      VALUE(result) TYPE string.

  "! Adds a business key to search the message by, or changes the value of
  "! the key of that name. Raises z2ui5_cx_ifm_error for an empty name or one
  "! longer than 30 characters.
  "! @parameter name  | the name of the key, kept in upper case: ORDER, SUPPLIER
  "! @parameter value | the value; kept up to 120 characters
  METHODS add_key
    IMPORTING
      !name  TYPE clike
      !value TYPE clike.

  "! Sets the partner the message comes from or goes to.
  "! @parameter partner | the partner; kept up to 60 characters
  METHODS set_partner
    IMPORTING
      !partner TYPE clike.

  "! The partner the message comes from or goes to.
  "! @parameter result | the partner
  METHODS partner
    RETURNING
      VALUE(result) TYPE string.

  "! The business keys of the message.
  "! @parameter result | the keys, by name
  METHODS keys
    RETURNING
      VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_key.

  "! What happened to the message before this processing.
  "! @parameter result | the entries of its history, oldest first
  METHODS history
    RETURNING
      VALUE(result) TYPE z2ui5_if_ifm_types=>ty_t_history.

ENDINTERFACE.
