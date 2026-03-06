       IDENTIFICATION DIVISION.
       PROGRAM-ID.    BFEXT01.
       AUTHOR.        MAINFRAME-DEV.
       DATE-WRITTEN.  2024-01-15.
      *================================================================*
      *  PROGRAM : BFEXT01                                              *
      *  DESC    : DB2 CUSTOMER/ACCOUNT EXTRACT PROGRAM                 *
      *            READS DB2 TABLES VIA CURSOR AND WRITES               *
      *            JOINED RECORDS TO SEQUENTIAL OUTPUT FILE              *
      *                                                                 *
      *  DB2 TABLES:                                                    *
      *    - TBCUST (CUSTOMER MASTER)                                   *
      *    - TBACCT (ACCOUNT DETAIL)                                    *
      *                                                                 *
      *  FILES:                                                         *
      *    - EXTRACT  (OUTPUT) - JOINED CUSTOMER/ACCOUNT RECORDS        *
      *    - ERRFILE  (OUTPUT) - RECORDS THAT FAILED DB2 FETCH          *
      *                                                                 *
      *  RETURN CODES:                                                  *
      *    0  - SUCCESSFUL COMPLETION                                   *
      *    4  - COMPLETED WITH WARNINGS (SOME FETCH ERRORS)             *
      *    12 - DB2 SEVERE ERROR (SQLCODE < -100)                       *
      *    16 - ABEND CONDITION                                         *
      *================================================================*

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EXTRACT-FILE
               ASSIGN TO EXTRACT
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-EXTRACT-FS.

           SELECT ERROR-FILE
               ASSIGN TO ERRFILE
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-ERROR-FS.

       DATA DIVISION.
       FILE SECTION.

       FD  EXTRACT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 500 CHARACTERS.
       01  EXTRACT-RECORD                  PIC X(500).

       FD  ERROR-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 200 CHARACTERS.
       01  ERROR-RECORD                    PIC X(200).

       WORKING-STORAGE SECTION.

       01  WS-PROGRAM-NAME                 PIC X(08) VALUE 'BFEXT01'.
       01  WS-PROGRAM-VERSION              PIC X(06) VALUE 'V01.03'.

      *------- FILE STATUS FIELDS -------*
       01  WS-EXTRACT-FS                   PIC X(02).
       01  WS-ERROR-FS                     PIC X(02).

      *------- COUNTERS AND ACCUMULATORS -------*
       01  WS-COUNTERS.
           05  WS-RECORDS-READ             PIC 9(09) VALUE 0.
           05  WS-RECORDS-WRITTEN          PIC 9(09) VALUE 0.
           05  WS-RECORDS-ERROR            PIC 9(09) VALUE 0.
           05  WS-COMMIT-COUNT             PIC 9(09) VALUE 0.
           05  WS-COMMIT-FREQ              PIC 9(05) VALUE 10000.

      *------- WORK FIELDS -------*
       01  WS-FLAGS.
           05  WS-EOF-FLAG                 PIC X(01) VALUE 'N'.
               88  END-OF-CURSOR                     VALUE 'Y'.
               88  NOT-END-OF-CURSOR                 VALUE 'N'.
           05  WS-ERROR-FLAG               PIC X(01) VALUE 'N'.
               88  DB2-ERROR-OCCURRED                VALUE 'Y'.

       01  WS-CURRENT-TIMESTAMP            PIC X(26).
       01  WS-RETURN-CODE                  PIC S9(04) COMP VALUE 0.

      *------- OUTPUT RECORD LAYOUT -------*
       01  WS-OUTPUT-RECORD.
           05  WS-OUT-CUST-ID              PIC X(10).
           05  WS-OUT-CUST-NAME.
               10  WS-OUT-LAST-NAME        PIC X(30).
               10  WS-OUT-FIRST-NAME       PIC X(20).
               10  WS-OUT-MIDDLE-INIT      PIC X(01).
           05  WS-OUT-CUST-STATUS          PIC X(01).
           05  WS-OUT-ACCT-NUMBER          PIC X(12).
           05  WS-OUT-ACCT-TYPE            PIC X(02).
           05  WS-OUT-ACCT-STATUS          PIC X(01).
           05  WS-OUT-BALANCE              PIC S9(13)V99 COMP-3.
           05  WS-OUT-AVAIL-BAL            PIC S9(13)V99 COMP-3.
           05  WS-OUT-INT-RATE             PIC S9(03)V9(6) COMP-3.
           05  WS-OUT-YTD-INT              PIC S9(11)V99 COMP-3.
           05  WS-OUT-OPEN-DATE            PIC X(10).
           05  WS-OUT-LAST-ACTIVITY        PIC X(10).
           05  WS-OUT-REGION-CD            PIC X(03).
           05  WS-OUT-BRANCH-CD            PIC X(05).
           05  WS-OUT-ADDR-LINE1           PIC X(30).
           05  WS-OUT-CITY                 PIC X(20).
           05  WS-OUT-STATE                PIC X(02).
           05  WS-OUT-ZIP                  PIC X(10).
           05  WS-OUT-FILLER               PIC X(303).

      *------- COPYBOOKS -------*
           COPY CPYERR.

      *------- DB2 HOST VARIABLES -------*
           EXEC SQL INCLUDE SQLCA END-EXEC.

       01  HV-CUSTOMER.
           05  HV-CUST-ID                  PIC X(10).
           05  HV-CUST-LAST-NAME           PIC X(30).
           05  HV-CUST-FIRST-NAME          PIC X(20).
           05  HV-CUST-MIDDLE-INIT         PIC X(01).
           05  HV-CUST-STATUS              PIC X(01).
           05  HV-CUST-ADDR-LINE1          PIC X(30).
           05  HV-CUST-CITY               PIC X(20).
           05  HV-CUST-STATE              PIC X(02).
           05  HV-CUST-ZIP                PIC X(10).

       01  HV-ACCOUNT.
           05  HV-ACCT-NUMBER              PIC X(12).
           05  HV-ACCT-TYPE                PIC X(02).
           05  HV-ACCT-STATUS              PIC X(01).
           05  HV-ACCT-BALANCE             PIC S9(13)V99 COMP-3.
           05  HV-ACCT-AVAIL-BAL           PIC S9(13)V99 COMP-3.
           05  HV-ACCT-INT-RATE            PIC S9(03)V9(6) COMP-3.
           05  HV-ACCT-YTD-INT             PIC S9(11)V99 COMP-3.
           05  HV-ACCT-OPEN-DATE           PIC X(10).
           05  HV-ACCT-LAST-ACTIVITY       PIC X(10).
           05  HV-ACCT-REGION-CD           PIC X(03).
           05  HV-ACCT-BRANCH-CD           PIC X(05).

      *------- DB2 CURSOR DECLARATION -------*
           EXEC SQL
             DECLARE CSR-CUST-ACCT CURSOR WITH HOLD FOR
               SELECT C.CUST_ID,
                      C.LAST_NAME,
                      C.FIRST_NAME,
                      C.MIDDLE_INIT,
                      C.STATUS,
                      C.ADDR_LINE1,
                      C.CITY,
                      C.STATE_CODE,
                      C.ZIP_CODE,
                      A.ACCT_NUMBER,
                      A.ACCT_TYPE,
                      A.ACCT_STATUS,
                      A.BALANCE,
                      A.AVAIL_BALANCE,
                      A.INT_RATE,
                      A.YTD_INTEREST,
                      A.OPEN_DATE,
                      A.LAST_ACTIVITY_DATE,
                      A.REGION_CODE,
                      A.BRANCH_CODE
               FROM   TBCUST C
               INNER JOIN TBACCT A
                 ON   C.CUST_ID = A.CUST_ID
               WHERE  C.STATUS IN ('A', 'S')
                 AND  A.ACCT_STATUS = 'O'
               ORDER BY A.REGION_CODE,
                        A.BRANCH_CODE,
                        C.CUST_ID,
                        A.ACCT_NUMBER
               FOR FETCH ONLY
               OPTIMIZE FOR 1000 ROWS
           END-EXEC.

       PROCEDURE DIVISION.

       0000-MAIN-PROCESS.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS-CURSOR
              UNTIL END-OF-CURSOR
                 OR DB2-ERROR-OCCURRED
           PERFORM 3000-FINALIZE
           MOVE WS-RETURN-CODE TO RETURN-CODE
           STOP RUN.

      *================================================================*
      *  1000-INITIALIZE                                                *
      *  - OPEN FILES                                                   *
      *  - OPEN DB2 CURSOR                                             *
      *  - DISPLAY START MESSAGE                                        *
      *================================================================*
       1000-INITIALIZE.
           DISPLAY WS-PROGRAM-NAME ' ' WS-PROGRAM-VERSION
                   ' - STARTED'

           OPEN OUTPUT EXTRACT-FILE
           IF WS-EXTRACT-FS NOT = '00'
              DISPLAY 'ERROR OPENING EXTRACT FILE: '
                      WS-EXTRACT-FS
              MOVE 16 TO WS-RETURN-CODE
              PERFORM 3000-FINALIZE
              STOP RUN
           END-IF

           OPEN OUTPUT ERROR-FILE
           IF WS-ERROR-FS NOT = '00'
              DISPLAY 'ERROR OPENING ERROR FILE: '
                      WS-ERROR-FS
              MOVE 16 TO WS-RETURN-CODE
              PERFORM 3000-FINALIZE
              STOP RUN
           END-IF

           EXEC SQL
             OPEN CSR-CUST-ACCT
           END-EXEC

           IF SQLCODE NOT = 0
              DISPLAY 'ERROR OPENING CURSOR: SQLCODE='
                      SQLCODE
              MOVE 12 TO WS-RETURN-CODE
              SET DB2-ERROR-OCCURRED TO TRUE
           END-IF.

      *================================================================*
      *  2000-PROCESS-CURSOR                                            *
      *  - FETCH FROM CURSOR                                            *
      *  - BUILD OUTPUT RECORD                                          *
      *  - WRITE TO EXTRACT FILE                                        *
      *  - COMMIT EVERY N ROWS                                          *
      *================================================================*
       2000-PROCESS-CURSOR.
           EXEC SQL
             FETCH CSR-CUST-ACCT
               INTO :HV-CUST-ID,
                    :HV-CUST-LAST-NAME,
                    :HV-CUST-FIRST-NAME,
                    :HV-CUST-MIDDLE-INIT,
                    :HV-CUST-STATUS,
                    :HV-CUST-ADDR-LINE1,
                    :HV-CUST-CITY,
                    :HV-CUST-STATE,
                    :HV-CUST-ZIP,
                    :HV-ACCT-NUMBER,
                    :HV-ACCT-TYPE,
                    :HV-ACCT-STATUS,
                    :HV-ACCT-BALANCE,
                    :HV-ACCT-AVAIL-BAL,
                    :HV-ACCT-INT-RATE,
                    :HV-ACCT-YTD-INT,
                    :HV-ACCT-OPEN-DATE,
                    :HV-ACCT-LAST-ACTIVITY,
                    :HV-ACCT-REGION-CD,
                    :HV-ACCT-BRANCH-CD
           END-EXEC

           EVALUATE SQLCODE
             WHEN 0
               ADD 1 TO WS-RECORDS-READ
               PERFORM 2100-BUILD-OUTPUT
               PERFORM 2200-WRITE-EXTRACT
               PERFORM 2300-CHECK-COMMIT
             WHEN +100
               SET END-OF-CURSOR TO TRUE
             WHEN -911
               DISPLAY 'DEADLOCK DETECTED - RETRYING'
               EXEC SQL ROLLBACK END-EXEC
               EXEC SQL CLOSE CSR-CUST-ACCT END-EXEC
               EXEC SQL OPEN CSR-CUST-ACCT END-EXEC
             WHEN OTHER
               DISPLAY 'DB2 ERROR: SQLCODE=' SQLCODE
               IF SQLCODE < -100
                  MOVE 12 TO WS-RETURN-CODE
                  SET DB2-ERROR-OCCURRED TO TRUE
               ELSE
                  ADD 1 TO WS-RECORDS-ERROR
                  PERFORM 2400-WRITE-ERROR
                  MOVE 4 TO WS-RETURN-CODE
               END-IF
           END-EVALUATE.

      *================================================================*
      *  2100-BUILD-OUTPUT - MAP HOST VARIABLES TO OUTPUT RECORD        *
      *================================================================*
       2100-BUILD-OUTPUT.
           INITIALIZE WS-OUTPUT-RECORD
           MOVE HV-CUST-ID          TO WS-OUT-CUST-ID
           MOVE HV-CUST-LAST-NAME   TO WS-OUT-LAST-NAME
           MOVE HV-CUST-FIRST-NAME  TO WS-OUT-FIRST-NAME
           MOVE HV-CUST-MIDDLE-INIT TO WS-OUT-MIDDLE-INIT
           MOVE HV-CUST-STATUS      TO WS-OUT-CUST-STATUS
           MOVE HV-ACCT-NUMBER      TO WS-OUT-ACCT-NUMBER
           MOVE HV-ACCT-TYPE        TO WS-OUT-ACCT-TYPE
           MOVE HV-ACCT-STATUS      TO WS-OUT-ACCT-STATUS
           MOVE HV-ACCT-BALANCE     TO WS-OUT-BALANCE
           MOVE HV-ACCT-AVAIL-BAL   TO WS-OUT-AVAIL-BAL
           MOVE HV-ACCT-INT-RATE    TO WS-OUT-INT-RATE
           MOVE HV-ACCT-YTD-INT     TO WS-OUT-YTD-INT
           MOVE HV-ACCT-OPEN-DATE   TO WS-OUT-OPEN-DATE
           MOVE HV-ACCT-LAST-ACTIVITY
                                     TO WS-OUT-LAST-ACTIVITY
           MOVE HV-ACCT-REGION-CD   TO WS-OUT-REGION-CD
           MOVE HV-ACCT-BRANCH-CD   TO WS-OUT-BRANCH-CD
           MOVE HV-CUST-ADDR-LINE1  TO WS-OUT-ADDR-LINE1
           MOVE HV-CUST-CITY        TO WS-OUT-CITY
           MOVE HV-CUST-STATE       TO WS-OUT-STATE
           MOVE HV-CUST-ZIP         TO WS-OUT-ZIP.

      *================================================================*
      *  2200-WRITE-EXTRACT - WRITE RECORD TO OUTPUT FILE              *
      *================================================================*
       2200-WRITE-EXTRACT.
           WRITE EXTRACT-RECORD FROM WS-OUTPUT-RECORD
           IF WS-EXTRACT-FS = '00'
              ADD 1 TO WS-RECORDS-WRITTEN
           ELSE
              DISPLAY 'WRITE ERROR: FS=' WS-EXTRACT-FS
              MOVE 16 TO WS-RETURN-CODE
              SET DB2-ERROR-OCCURRED TO TRUE
           END-IF.

      *================================================================*
      *  2300-CHECK-COMMIT - COMMIT EVERY N ROWS (CURSOR WITH HOLD)    *
      *================================================================*
       2300-CHECK-COMMIT.
           ADD 1 TO WS-COMMIT-COUNT
           IF WS-COMMIT-COUNT >= WS-COMMIT-FREQ
              EXEC SQL COMMIT END-EXEC
              IF SQLCODE NOT = 0
                 DISPLAY 'COMMIT ERROR: SQLCODE=' SQLCODE
              END-IF
              MOVE 0 TO WS-COMMIT-COUNT
              DISPLAY 'CHECKPOINT: ' WS-RECORDS-WRITTEN
                      ' RECORDS WRITTEN'
           END-IF.

      *================================================================*
      *  2400-WRITE-ERROR - LOG FAILED RECORD TO ERROR FILE            *
      *================================================================*
       2400-WRITE-ERROR.
           INITIALIZE WS-ERROR-RECORD
           MOVE 'ER'              TO WS-ERR-REC-TYPE
           MOVE WS-PROGRAM-NAME   TO WS-ERR-SOURCE-PGM
           SET  ERR-SEV-ERROR     TO TRUE
           MOVE HV-CUST-ID        TO WS-ERR-SOURCE-KEY
           STRING 'DB2 FETCH ERROR SQLCODE='
                  SQLCODE
                  DELIMITED BY SIZE
                  INTO WS-ERR-DESCRIPTION
           END-STRING
           WRITE ERROR-RECORD FROM WS-ERROR-RECORD.

      *================================================================*
      *  3000-FINALIZE - CLOSE FILES, DISPLAY STATS, SET RC            *
      *================================================================*
       3000-FINALIZE.
           EXEC SQL
             CLOSE CSR-CUST-ACCT
           END-EXEC

           EXEC SQL COMMIT END-EXEC

           CLOSE EXTRACT-FILE
           CLOSE ERROR-FILE

           DISPLAY '======================================='
           DISPLAY WS-PROGRAM-NAME ' PROCESSING COMPLETE'
           DISPLAY 'RECORDS READ   : ' WS-RECORDS-READ
           DISPLAY 'RECORDS WRITTEN: ' WS-RECORDS-WRITTEN
           DISPLAY 'RECORDS ERROR  : ' WS-RECORDS-ERROR
           DISPLAY 'RETURN CODE    : ' WS-RETURN-CODE
           DISPLAY '======================================='.
