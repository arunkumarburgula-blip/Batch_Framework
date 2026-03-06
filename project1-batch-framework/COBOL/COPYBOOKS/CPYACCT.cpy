      *================================================================*
      *  COPYBOOK: CPYACCT                                              *
      *  DESC    : ACCOUNT DETAIL RECORD LAYOUT                         *
      *  LRECL   : 300 BYTES                                            *
      *  USED BY : BFEXT01, BFVAL01, BFTRN01, BFRPT01                 *
      *================================================================*
       01  WS-ACCOUNT-RECORD.
           05  WS-ACCT-HEADER.
               10  WS-ACCT-REC-TYPE        PIC X(02).
                   88  ACCT-REC-DETAIL      VALUE 'AD'.
                   88  ACCT-REC-SUMMARY     VALUE 'AS'.
               10  WS-ACCT-NUMBER          PIC X(12).
               10  WS-ACCT-CUST-ID         PIC X(10).
               10  WS-ACCT-TYPE            PIC X(02).
                   88  ACCT-TYPE-CHECKING   VALUE 'CK'.
                   88  ACCT-TYPE-SAVINGS    VALUE 'SV'.
                   88  ACCT-TYPE-MONEY-MKT  VALUE 'MM'.
                   88  ACCT-TYPE-CERT-DEP   VALUE 'CD'.
               10  WS-ACCT-STATUS          PIC X(01).
                   88  ACCT-OPEN            VALUE 'O'.
                   88  ACCT-CLOSED          VALUE 'C'.
                   88  ACCT-FROZEN          VALUE 'F'.
           05  WS-ACCT-FINANCIAL.
               10  WS-ACCT-BALANCE         PIC S9(13)V99 COMP-3.
               10  WS-ACCT-AVAIL-BAL       PIC S9(13)V99 COMP-3.
               10  WS-ACCT-HOLD-AMT        PIC S9(11)V99 COMP-3.
               10  WS-ACCT-INT-RATE        PIC S9(03)V9(6) COMP-3.
               10  WS-ACCT-INT-ACCRUED     PIC S9(11)V99 COMP-3.
               10  WS-ACCT-YTD-INT         PIC S9(11)V99 COMP-3.
               10  WS-ACCT-MTD-FEES        PIC S9(09)V99 COMP-3.
           05  WS-ACCT-DATES.
               10  WS-ACCT-OPEN-DATE       PIC X(10).
               10  WS-ACCT-CLOSE-DATE      PIC X(10).
               10  WS-ACCT-LAST-ACTIVITY   PIC X(10).
               10  WS-ACCT-STMT-DATE       PIC X(10).
           05  WS-ACCT-BRANCH-INFO.
               10  WS-ACCT-REGION-CD       PIC X(03).
               10  WS-ACCT-BRANCH-CD       PIC X(05).
               10  WS-ACCT-OFFICER-ID      PIC X(08).
           05  WS-ACCT-TRANSACTION-COUNTS.
               10  WS-ACCT-MTD-DEBITS      PIC S9(05) COMP-3.
               10  WS-ACCT-MTD-CREDITS     PIC S9(05) COMP-3.
               10  WS-ACCT-YTD-DEBITS      PIC S9(07) COMP-3.
               10  WS-ACCT-YTD-CREDITS     PIC S9(07) COMP-3.
           05  WS-ACCT-FILLER              PIC X(131).
