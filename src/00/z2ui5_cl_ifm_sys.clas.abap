"! The system calls the context class of abap-util/technical-api does not
"! have yet - one small method each. Each is listed in AGENTS.md under
"! "Needed in technical-api" with the signature it gets there; once
"! technical-api has it, it is taken over with the copy of the context class
"! and removed here. No other class of this repository makes a system call
"! of its own.
CLASS z2ui5_cl_ifm_sys DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! Commits the database changes of the current LUW (COMMIT WORK). The
    "! counterpart of the context method db_rollback.
    CLASS-METHODS db_commit.

ENDCLASS.


CLASS z2ui5_cl_ifm_sys IMPLEMENTATION.

  METHOD db_commit.
    COMMIT WORK.
  ENDMETHOD.

ENDCLASS.
