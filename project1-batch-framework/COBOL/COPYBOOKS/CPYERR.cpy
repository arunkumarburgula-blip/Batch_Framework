      *================================================================*
      *  COPYBOOK: CPYERR                                               *
      *  DESC    : ERROR/REJECT RECORD LAYOUT WITH REASON CODES         *
      *  LRECL   : 200 BYTES                                            *
      *  USED BY : BFVAL01                                              *
      *================================================================*
       01  WS-ERROR-RECORD.
           05  WS-ERR-REC-TYPE             PIC X(02) VALUE 'ER'.
           05  WS-ERR-TIMESTAMP            PIC X(26).
           05  WS-ERR-SOURCE-PGM           PIC X(08).
           05  WS-ERR-SEVERITY             PIC X(01).
               88  ERR-SEV-WARNING          VALUE 'W'.
               88  ERR-SEV-ERROR            VALUE 'E'.
               88  ERR-SEV-CRITICAL         VALUE 'C'.
           05  WS-ERR-REASON-CODE          PIC X(04).
               88  ERR-INVALID-CUSTID       VALUE 'V001'.
               88  ERR-INVALID-ACCTNUM      VALUE 'V002'.
               88  ERR-NEGATIVE-BALANCE     VALUE 'V003'.
               88  ERR-INVALID-DATE         VALUE 'V004'.
               88  ERR-MISSING-REGION       VALUE 'V005'.
               88  ERR-DUPLICATE-KEY        VALUE 'V006'.
               88  ERR-ACCT-TYPE-MISMATCH   VALUE 'V007'.
               88  ERR-STATUS-CONFLICT      VALUE 'V008'.
               88  ERR-RATE-OUT-OF-RANGE    VALUE 'V009'.
               88  ERR-XREF-NOT-FOUND       VALUE 'V010'.
           05  WS-ERR-DESCRIPTION          PIC X(60).
           05  WS-ERR-FIELD-NAME           PIC X(20).
           05  WS-ERR-FIELD-VALUE          PIC X(30).
           05  WS-ERR-SOURCE-KEY           PIC X(12).
           05  WS-ERR-FILLER               PIC X(37).
