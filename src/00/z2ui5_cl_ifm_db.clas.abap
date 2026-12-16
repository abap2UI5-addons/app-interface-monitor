"! Every read and write of the tables z2ui5_t_ifm_01 ... z2ui5_t_ifm_05 -
"! the one class with SQL (AGENTS.md, rule 4). No logic: what is read and
"! written is decided by the callers.
CLASS z2ui5_cl_ifm_db DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! A row of the registered interfaces.
    TYPES ty_s_interface TYPE z2ui5_t_ifm_01.
    "! A row of the messages.
    TYPES ty_s_message TYPE z2ui5_t_ifm_02.
    "! A row of the business keys.
    TYPES ty_s_key TYPE z2ui5_t_ifm_03.
    "! A row of the content versions.
    TYPES ty_s_content TYPE z2ui5_t_ifm_04.
    "! A row of the history.
    TYPES ty_s_history TYPE z2ui5_t_ifm_05.

ENDCLASS.


CLASS z2ui5_cl_ifm_db IMPLEMENTATION.
ENDCLASS.
