       IDENTIFICATION DIVISION.
       PROGRAM-ID.    BFVAL01.
       AUTHOR.        MAINFRAME-DEV.
       DATE-WRITTEN.  2024-01-15.
      *================================================================*
      *  PROGRAM : BFVAL01                                              *
      *  DESC    : RECORD VALIDATION WITH MULTI-RULE ENGINE             *
      *            APPLIES BUSINESS RULES, CROSS-REFERENCE CHECKS       *
      *            ROUTES TO VALID OR REJECT FILE                       *
      *                                                                 *
      *  VALIDATION RULES:                                              *
      *    V001 - CUSTOMER ID MUST BE NUMERIC                          *
      *    V002 - ACCOUNT NUMBER FORMAT CHECK                          *
      *    V003 - BALANCE CANNOT BE NEGATIVE FOR SAVINGS               *
      *    V004 - DATE FORMAT VALIDATION (YYYY-MM-DD)                  *
      *    V005 - REGION CODE MUST EXIST IN REFERENCE TABLE            *
      *    V009 - INTEREST RATE WITHIN ALLOWED RANGE                   *
      *                                                                 *
      *  RETURN CODES:                                                  *
      *    0  - ALL RECORDS VALID                                       *
      *    4  - SOME REJECTS, BELOW THRESHOLD (2%)                     *
      *    8  - REJECT RATE EXCEEDS 2% THRESHOLD                       *
      *    16 - FILE I/O ERROR                                          *
      *================================================================*

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT INPUT-FILE
               ASSIGN TO INFILE
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-INPUT-FS.

           SELECT VALID-FILE
               ASSIGN TO VALIDFL
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-VALID-FS.

           SELECT REJECT-FILE
               ASSIGN TO REJECTFL
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-REJECT-FS.

       DATA DIVISION.
       FILE SECTION.

       FD  INPUT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 500 CHARACTERS.
       01  INPUT-RECORD                    PIC X(500).

       FD  VALID-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 500 CHARACTERS.
       01  VALID-RECORD                    PIC X(500).

       FD  REJECT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 500 CHARACTERS.
       01  REJECT-RECORD                   PIC X(500).

       WORKING-STORAGE SECTION.

       01  WS-PROGRAM-NAME                 PIC X(08) VALUE 'BFVAL01'.

      *------- FILE STATUS -------*
       01  WS-INPUT-FS                     PIC X(02).
       01  WS-VALID-FS                     PIC X(02).
       01  WS-REJECT-FS                    PIC X(02).

      *------- COUNTERS -------*
       01  WS-COUNTERS.
           05  WS-TOTAL-READ               PIC 9(09) VALUE 0.
           05  WS-TOTAL-VALID              PIC 9(09) VALUE 0.
           05  WS-TOTAL-REJECT             PIC 9(09) VALUE 0.
           05  WS-REJECT-V001              PIC 9(07) VALUE 0.
           05  WS-REJECT-V002              PIC 9(07) VALUE 0.
           05  WS-REJECT-V003              PIC 9(07) VALUE 0.
           05  WS-REJECT-V004              PIC 9(07) VALUE 0.
           05  WS-REJECT-V005              PIC 9(07) VALUE 0.
           05  WS-REJECT-V009              PIC 9(07) VALUE 0.

      *------- WORK FIELDS -------*
       01  WS-FLAGS.
           05  WS-EOF-FLAG                 PIC X(01) VALUE 'N'.
               88  END-OF-FILE                       VALUE 'Y'.
           05  WS-VALID-FLAG               PIC X(01) VALUE 'Y'.
               88  RECORD-IS-VALID                   VALUE 'Y'.
               88  RECORD-IS-INVALID                 VALUE 'N'.

       01  WS-REJECT-PCT                   PIC 9(03)V99 VALUE 0.
       01  WS-REJECT-THRESHOLD             PIC 9(03)V99 VALUE 2.00.
       01  WS-RETURN-CODE                  PIC S9(04) COMP VALUE 0.

      *------- INPUT RECORD MAP -------*
       01  WS-INPUT-MAP.
           05  WS-INP-CUST-ID             PIC X(10).
           05  WS-INP-CUST-NAME           PIC X(51).
           05  WS-INP-CUST-STATUS         PIC X(01).
           05  WS-INP-ACCT-NUMBER         PIC X(12).
           05  WS-INP-ACCT-TYPE           PIC X(02).
           05  WS-INP-ACCT-STATUS         PIC X(01).
           05  WS-INP-BALANCE             PIC S9(13)V99 COMP-3.
           05  WS-INP-AVAIL-BAL           PIC S9(13)V99 COMP-3.
           05  WS-INP-INT-RATE            PIC S9(03)V9(6) COMP-3.
           05  WS-INP-YTD-INT             PIC S9(11)V99 COMP-3.
           05  WS-INP-OPEN-DATE           PIC X(10).
           05  WS-INP-LAST-ACTIVITY       PIC X(10).
           05  WS-INP-REGION-CD           PIC X(03).
           05  WS-INP-BRANCH-CD           PIC X(05).
           05  WS-INP-REMAINDER           PIC X(365).

      *------- DATE VALIDATION -------*
       01  WS-DATE-WORK.
           05  WS-DATE-YYYY               PIC 9(04).
           05  WS-DATE-SEP1               PIC X(01).
           05  WS-DATE-MM                 PIC 9(02).
           05  WS-DATE-SEP2               PIC X(01).
           05  WS-DATE-DD                 PIC 9(02).

      *------- VALID REGION TABLE -------*
       01  WS-VALID-REGIONS.
           05  FILLER  PIC X(03) VALUE 'NE '.
           05  FILLER  PIC X(03) VALUE 'SE '.
           05  FILLER  PIC X(03) VALUE 'MW '.
           05  FILLER  PIC X(03) VALUE 'SW '.
           05  FILLER  PIC X(03) VALUE 'WC '.
           05  FILLER  PIC X(03) VALUE 'NW '.
           05  FILLER  PIC X(03) VALUE 'CE '.
       01  WS-REGION-TABLE REDEFINES WS-VALID-REGIONS.
           05  WS-REGION-ENTRY OCCURS 7 TIMES
                                           PIC X(03).
       01  WS-REGION-IDX                   PIC 9(02).
       01  WS-REGION-FOUND                 PIC X(01).

           COPY CPYERR.

       PROCEDURE DIVISION.

       0000-MAIN-PROCESS.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS-RECORDS
              UNTIL END-OF-FILE
           PERFORM 3000-FINALIZE
           MOVE WS-RETURN-CODE TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           DISPLAY WS-PROGRAM-NAME ' - VALIDATION STARTED'
           OPEN INPUT  INPUT-FILE
           OPEN OUTPUT VALID-FILE
           OPEN OUTPUT REJECT-FILE
           READ INPUT-FILE INTO WS-INPUT-MAP
             AT END SET END-OF-FILE TO TRUE
           END-READ.

       2000-PROCESS-RECORDS.
           ADD 1 TO WS-TOTAL-READ
           SET RECORD-IS-VALID TO TRUE

           PERFORM 2100-VALIDATE-CUST-ID
           PERFORM 2200-VALIDATE-ACCT-NUM
           PERFORM 2300-VALIDATE-BALANCE
           PERFORM 2400-VALIDATE-DATES
           PERFORM 2500-VALIDATE-REGION
           PERFORM 2600-VALIDATE-INT-RATE

           IF RECORD-IS-VALID
              WRITE VALID-RECORD FROM WS-INPUT-MAP
              ADD 1 TO WS-TOTAL-VALID
           ELSE
              WRITE REJECT-RECORD FROM WS-INPUT-MAP
              ADD 1 TO WS-TOTAL-REJECT
           END-IF

           READ INPUT-FILE INTO WS-INPUT-MAP
             AT END SET END-OF-FILE TO TRUE
           END-READ.

      *------- V001: CUSTOMER ID MUST BE NUMERIC -------*
       2100-VALIDATE-CUST-ID.
           IF WS-INP-CUST-ID IS NOT NUMERIC
              SET RECORD-IS-INVALID TO TRUE
              ADD 1 TO WS-REJECT-V001
              DISPLAY 'V001: NON-NUMERIC CUSTID='
                      WS-INP-CUST-ID
           END-IF.

      *------- V002: ACCOUNT NUMBER FORMAT -------*
       2200-VALIDATE-ACCT-NUM.
           IF WS-INP-ACCT-NUMBER(1:4) IS NOT NUMERIC
           OR WS-INP-ACCT-NUMBER = SPACES
              SET RECORD-IS-INVALID TO TRUE
              ADD 1 TO WS-REJECT-V002
           END-IF.

      *------- V003: SAVINGS CANNOT BE NEGATIVE -------*
       2300-VALIDATE-BALANCE.
           IF WS-INP-ACCT-TYPE = 'SV'
              AND WS-INP-BALANCE < 0
              SET RECORD-IS-INVALID TO TRUE
              ADD 1 TO WS-REJECT-V003
           END-IF.

      *------- V004: DATE FORMAT YYYY-MM-DD -------*
       2400-VALIDATE-DATES.
           MOVE WS-INP-OPEN-DATE TO WS-DATE-WORK
           IF WS-DATE-YYYY IS NOT NUMERIC
           OR WS-DATE-MM IS NOT NUMERIC
           OR WS-DATE-DD IS NOT NUMERIC
           OR WS-DATE-SEP1 NOT = '-'
           OR WS-DATE-SEP2 NOT = '-'
           OR WS-DATE-MM < 01 OR WS-DATE-MM > 12
           OR WS-DATE-DD < 01 OR WS-DATE-DD > 31
              SET RECORD-IS-INVALID TO TRUE
              ADD 1 TO WS-REJECT-V004
           END-IF.

      *------- V005: REGION CODE IN REFERENCE TABLE -------*
       2500-VALIDATE-REGION.
           MOVE 'N' TO WS-REGION-FOUND
           PERFORM VARYING WS-REGION-IDX
              FROM 1 BY 1
              UNTIL WS-REGION-IDX > 7
                 OR WS-REGION-FOUND = 'Y'
              IF WS-INP-REGION-CD =
                 WS-REGION-ENTRY(WS-REGION-IDX)
                 MOVE 'Y' TO WS-REGION-FOUND
              END-IF
           END-PERFORM
           IF WS-REGION-FOUND = 'N'
              SET RECORD-IS-INVALID TO TRUE
              ADD 1 TO WS-REJECT-V005
           END-IF.

      *------- V009: INTEREST RATE RANGE CHECK -------*
       2600-VALIDATE-INT-RATE.
           IF WS-INP-INT-RATE < 0
           OR WS-INP-INT-RATE > 25.000000
              SET RECORD-IS-INVALID TO TRUE
              ADD 1 TO WS-REJECT-V009
           END-IF.

       3000-FINALIZE.
           CLOSE INPUT-FILE
           CLOSE VALID-FILE
           CLOSE REJECT-FILE

      *------- CALCULATE REJECT PERCENTAGE -------*
           IF WS-TOTAL-READ > 0
              COMPUTE WS-REJECT-PCT =
                 (WS-TOTAL-REJECT / WS-TOTAL-READ) * 100
           END-IF

           IF WS-TOTAL-REJECT = 0
              MOVE 0 TO WS-RETURN-CODE
           ELSE IF WS-REJECT-PCT <= WS-REJECT-THRESHOLD
              MOVE 4 TO WS-RETURN-CODE
           ELSE
              MOVE 8 TO WS-RETURN-CODE
           END-IF

           DISPLAY '======================================='
           DISPLAY WS-PROGRAM-NAME ' VALIDATION COMPLETE'
           DISPLAY 'TOTAL READ     : ' WS-TOTAL-READ
           DISPLAY 'TOTAL VALID    : ' WS-TOTAL-VALID
           DISPLAY 'TOTAL REJECTED : ' WS-TOTAL-REJECT
           DISPLAY 'REJECT RATE    : ' WS-REJECT-PCT '%'
           DISPLAY '  V001 CUST-ID : ' WS-REJECT-V001
           DISPLAY '  V002 ACCT-NUM: ' WS-REJECT-V002
           DISPLAY '  V003 BALANCE : ' WS-REJECT-V003
           DISPLAY '  V004 DATES   : ' WS-REJECT-V004
           DISPLAY '  V005 REGION  : ' WS-REJECT-V005
           DISPLAY '  V009 INT-RATE: ' WS-REJECT-V009
           DISPLAY 'RETURN CODE    : ' WS-RETURN-CODE
           DISPLAY '======================================='.
