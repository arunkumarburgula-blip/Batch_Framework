      *================================================================*
      *  COPYBOOK: CPYRPT                                               *
      *  DESC    : REPORT LINE LAYOUTS - HEADER/DETAIL/TRAILER          *
      *  LRECL   : 133 BYTES (FBA - ASA CARRIAGE CONTROL)              *
      *  USED BY : BFRPT01                                              *
      *================================================================*
       01  WS-RPT-PAGE-HEADER.
           05  WS-RPT-PH-CC             PIC X(01) VALUE '1'.
           05  FILLER                    PIC X(05) VALUE SPACES.
           05  WS-RPT-PH-TITLE          PIC X(40)
               VALUE 'ACCOUNT STATEMENT GENERATION REPORT'.
           05  FILLER                    PIC X(30) VALUE SPACES.
           05  WS-RPT-PH-DATE-LBL       PIC X(06) VALUE 'DATE: '.
           05  WS-RPT-PH-DATE           PIC X(10).
           05  FILLER                    PIC X(10) VALUE SPACES.
           05  WS-RPT-PH-PAGE-LBL       PIC X(06) VALUE 'PAGE: '.
           05  WS-RPT-PH-PAGE-NUM       PIC Z(4)9.
           05  FILLER                    PIC X(20) VALUE SPACES.

       01  WS-RPT-COL-HEADER.
           05  WS-RPT-CH-CC             PIC X(01) VALUE '-'.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-CH-REGION         PIC X(08) VALUE 'REGION'.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-CH-BRANCH         PIC X(08) VALUE 'BRANCH'.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-CH-ACCTNUM        PIC X(14) VALUE 'ACCOUNT NUM'.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-CH-CUSTNAME       PIC X(25) VALUE 'CUSTOMER NAME'.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-CH-TYPE           PIC X(06) VALUE 'TYPE'.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-CH-BALANCE        PIC X(18) VALUE 'CURRENT BALANCE'.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-CH-INTRATE        PIC X(10) VALUE 'INT RATE'.
           05  FILLER                    PIC X(36) VALUE SPACES.

       01  WS-RPT-DETAIL-LINE.
           05  WS-RPT-DL-CC             PIC X(01) VALUE ' '.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-DL-REGION         PIC X(08).
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-DL-BRANCH         PIC X(08).
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-DL-ACCTNUM        PIC X(14).
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-DL-CUSTNAME       PIC X(25).
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-DL-TYPE           PIC X(06).
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-DL-BALANCE        PIC -(13)9.99.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-DL-INTRATE        PIC 9(03).9(4).
           05  FILLER                    PIC X(33) VALUE SPACES.

       01  WS-RPT-SUBTOTAL-LINE.
           05  WS-RPT-ST-CC             PIC X(01) VALUE ' '.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-ST-LABEL          PIC X(40)
               VALUE '  *** SUBTOTAL'.
           05  FILLER                    PIC X(10) VALUE SPACES.
           05  WS-RPT-ST-COUNT-LBL      PIC X(08) VALUE 'ACCTS: '.
           05  WS-RPT-ST-COUNT          PIC Z(6)9.
           05  FILLER                    PIC X(05) VALUE SPACES.
           05  WS-RPT-ST-TOTAL-LBL      PIC X(06) VALUE 'BAL: '.
           05  WS-RPT-ST-BALANCE        PIC -(15)9.99.
           05  FILLER                    PIC X(37) VALUE SPACES.

       01  WS-RPT-GRAND-TOTAL.
           05  WS-RPT-GT-CC             PIC X(01) VALUE '-'.
           05  FILLER                    PIC X(01) VALUE SPACES.
           05  WS-RPT-GT-LABEL          PIC X(40)
               VALUE '  *** GRAND TOTAL'.
           05  FILLER                    PIC X(10) VALUE SPACES.
           05  WS-RPT-GT-COUNT-LBL      PIC X(08) VALUE 'ACCTS: '.
           05  WS-RPT-GT-COUNT          PIC Z(8)9.
           05  FILLER                    PIC X(03) VALUE SPACES.
           05  WS-RPT-GT-TOTAL-LBL      PIC X(06) VALUE 'BAL: '.
           05  WS-RPT-GT-BALANCE        PIC -(15)9.99.
           05  FILLER                    PIC X(37) VALUE SPACES.
