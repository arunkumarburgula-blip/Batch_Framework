       IDENTIFICATION DIVISION.
       PROGRAM-ID.    BFTRN01.
       AUTHOR.        MAINFRAME-DEV.
       DATE-WRITTEN.  2024-01-15.
      *================================================================*
      *  PROGRAM : BFTRN01                                              *
      *  DESC    : BUSINESS TRANSFORMATION ENGINE                       *
      *            APPLIES INTEREST CALCULATIONS, FEE LOGIC,            *
      *            STATEMENT FORMATTING, AND CHECKPOINT/RESTART         *
      *                                                                 *
      *  BUSINESS RULES:                                                *
      *    - CALCULATE DAILY ACCRUED INTEREST                          *
      *    - APPLY MONTHLY MAINTENANCE FEE ($12) IF BAL < $1000        *
      *    - FORMAT STATEMENT PERIOD DATES                              *
      *    - CLASSIFY ACCOUNTS BY TIER (BASIC/PREMIUM/PLATINUM)        *
      *                                                                 *
      *  CHECKPOINT/RESTART:                                            *
      *    WRITES CHECKPOINT RECORD EVERY 50,000 RECORDS               *
      *    ON RESTART, READS CHECKPOINT TO RESUME POSITION              *
      *================================================================*

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT INPUT-FILE
               ASSIGN TO INFILE
               FILE STATUS IS WS-INPUT-FS.

           SELECT OUTPUT-FILE
               ASSIGN TO OUTFILE
               FILE STATUS IS WS-OUTPUT-FS.

           SELECT CHECKPOINT-FILE
               ASSIGN TO CHKPTFL
               FILE STATUS IS WS-CHKPT-FS.

           SELECT RATE-REF-FILE
               ASSIGN TO REFFILE
               FILE STATUS IS WS-REF-FS.

       DATA DIVISION.
       FILE SECTION.

       FD  INPUT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 500 CHARACTERS.
       01  INPUT-RECORD                    PIC X(500).

       FD  OUTPUT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 600 CHARACTERS.
       01  OUTPUT-RECORD                   PIC X(600).

       FD  CHECKPOINT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 80 CHARACTERS.
       01  CHECKPOINT-RECORD               PIC X(80).

       FD  RATE-REF-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 40 CHARACTERS.
       01  RATE-REF-RECORD                 PIC X(40).

       WORKING-STORAGE SECTION.

       01  WS-PROGRAM-NAME                 PIC X(08) VALUE 'BFTRN01'.

       01  WS-INPUT-FS                     PIC X(02).
       01  WS-OUTPUT-FS                    PIC X(02).
       01  WS-CHKPT-FS                     PIC X(02).
       01  WS-REF-FS                       PIC X(02).

      *------- COUNTERS -------*
       01  WS-TOTAL-READ                   PIC 9(09) VALUE 0.
       01  WS-TOTAL-WRITTEN                PIC 9(09) VALUE 0.
       01  WS-CHKPT-FREQ                  PIC 9(05) VALUE 50000.
       01  WS-CHKPT-COUNTER               PIC 9(09) VALUE 0.

       01  WS-EOF-FLAG                     PIC X(01) VALUE 'N'.
           88  END-OF-FILE                           VALUE 'Y'.
       01  WS-RESTART-FLAG                 PIC X(01) VALUE 'N'.
           88  IS-RESTART                            VALUE 'Y'.

      *------- CHECKPOINT LAYOUT -------*
       01  WS-CHKPT-DATA.
           05  WS-CHKPT-RECORDS-PROC       PIC 9(09).
           05  WS-CHKPT-LAST-KEY           PIC X(22).
           05  WS-CHKPT-TIMESTAMP          PIC X(26).
           05  WS-CHKPT-FILLER             PIC X(23).

      *------- INPUT MAP -------*
       01  WS-INP-REC.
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

      *------- OUTPUT MAP (600 BYTES) -------*
       01  WS-OUT-REC.
           05  WS-OUT-CUST-ID             PIC X(10).
           05  WS-OUT-CUST-NAME           PIC X(51).
           05  WS-OUT-ACCT-NUMBER         PIC X(12).
           05  WS-OUT-ACCT-TYPE           PIC X(02).
           05  WS-OUT-BALANCE             PIC S9(13)V99 COMP-3.
           05  WS-OUT-DAILY-INT           PIC S9(09)V99 COMP-3.
           05  WS-OUT-MTD-INT             PIC S9(11)V99 COMP-3.
           05  WS-OUT-YTD-INT             PIC S9(11)V99 COMP-3.
           05  WS-OUT-MAINT-FEE           PIC S9(05)V99 COMP-3.
           05  WS-OUT-TIER                PIC X(10).
           05  WS-OUT-STMT-FROM           PIC X(10).
           05  WS-OUT-STMT-TO             PIC X(10).
           05  WS-OUT-REGION-CD           PIC X(03).
           05  WS-OUT-BRANCH-CD           PIC X(05).
           05  WS-OUT-FILLER              PIC X(441).

      *------- CALCULATION WORK FIELDS -------*
       01  WS-DAILY-RATE                   PIC S9(01)V9(10) COMP-3.
       01  WS-DAILY-INTEREST               PIC S9(09)V99 COMP-3.
       01  WS-DAYS-IN-YEAR                PIC 9(03) VALUE 365.
       01  WS-MAINT-FEE-AMT              PIC S9(05)V99
                                          COMP-3 VALUE +12.00.
       01  WS-MAINT-FEE-THRESHOLD        PIC S9(13)V99
                                          COMP-3 VALUE +1000.00.

      *------- TIER THRESHOLDS -------*
       01  WS-TIER-PREMIUM-MIN            PIC S9(13)V99
                                          COMP-3 VALUE +25000.00.
       01  WS-TIER-PLATINUM-MIN           PIC S9(13)V99
                                          COMP-3 VALUE +100000.00.

       01  WS-RETURN-CODE                  PIC S9(04) COMP VALUE 0.

       PROCEDURE DIVISION.

       0000-MAIN-PROCESS.
           PERFORM 1000-INITIALIZE
           PERFORM 1500-CHECK-RESTART
           PERFORM 2000-PROCESS-RECORDS
              UNTIL END-OF-FILE
           PERFORM 3000-FINALIZE
           MOVE WS-RETURN-CODE TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           DISPLAY WS-PROGRAM-NAME ' - TRANSFORMATION STARTED'
           OPEN INPUT  INPUT-FILE
           IF IS-RESTART
              OPEN EXTEND OUTPUT-FILE
           ELSE
              OPEN OUTPUT OUTPUT-FILE
           END-IF
           OPEN I-O     CHECKPOINT-FILE
           OPEN INPUT   RATE-REF-FILE.

      *================================================================*
      *  1500-CHECK-RESTART                                             *
      *  READS CHECKPOINT FILE TO DETERMINE RESTART POSITION            *
      *  SKIPS ALREADY-PROCESSED RECORDS ON RESTART                     *
      *================================================================*
       1500-CHECK-RESTART.
           READ CHECKPOINT-FILE INTO WS-CHKPT-DATA
             AT END
                DISPLAY 'NO CHECKPOINT - STARTING FRESH'
                MOVE 'N' TO WS-RESTART-FLAG
             NOT AT END
                DISPLAY 'RESTART FROM RECORD: '
                        WS-CHKPT-RECORDS-PROC
                MOVE 'Y' TO WS-RESTART-FLAG
                PERFORM VARYING WS-TOTAL-READ
                   FROM 1 BY 1
                   UNTIL WS-TOTAL-READ >= WS-CHKPT-RECORDS-PROC
                      OR END-OF-FILE
                   READ INPUT-FILE INTO WS-INP-REC
                     AT END SET END-OF-FILE TO TRUE
                   END-READ
                END-PERFORM
                DISPLAY 'SKIPPED TO POSITION: '
                        WS-TOTAL-READ
           END-READ.

       2000-PROCESS-RECORDS.
           READ INPUT-FILE INTO WS-INP-REC
             AT END
                SET END-OF-FILE TO TRUE
             NOT AT END
                ADD 1 TO WS-TOTAL-READ
                PERFORM 2100-CALCULATE-INTEREST
                PERFORM 2200-APPLY-FEES
                PERFORM 2300-CLASSIFY-TIER
                PERFORM 2400-BUILD-OUTPUT
                PERFORM 2500-WRITE-OUTPUT
                PERFORM 2600-CHECKPOINT
           END-READ.

      *------- DAILY INTEREST = BALANCE * (RATE/365) -------*
       2100-CALCULATE-INTEREST.
           COMPUTE WS-DAILY-RATE =
              WS-INP-INT-RATE / WS-DAYS-IN-YEAR
           COMPUTE WS-DAILY-INTEREST ROUNDED =
              WS-INP-BALANCE * WS-DAILY-RATE.

      *------- MAINTENANCE FEE IF BELOW THRESHOLD -------*
       2200-APPLY-FEES.
           IF WS-INP-BALANCE < WS-MAINT-FEE-THRESHOLD
              AND WS-INP-ACCT-TYPE NOT = 'CD'
              MOVE WS-MAINT-FEE-AMT TO WS-OUT-MAINT-FEE
           ELSE
              MOVE 0 TO WS-OUT-MAINT-FEE
           END-IF.

      *------- TIER CLASSIFICATION -------*
       2300-CLASSIFY-TIER.
           EVALUATE TRUE
             WHEN WS-INP-BALANCE >= WS-TIER-PLATINUM-MIN
                MOVE 'PLATINUM' TO WS-OUT-TIER
             WHEN WS-INP-BALANCE >= WS-TIER-PREMIUM-MIN
                MOVE 'PREMIUM' TO WS-OUT-TIER
             WHEN OTHER
                MOVE 'BASIC' TO WS-OUT-TIER
           END-EVALUATE.

       2400-BUILD-OUTPUT.
           INITIALIZE WS-OUT-REC
           MOVE WS-INP-CUST-ID      TO WS-OUT-CUST-ID
           MOVE WS-INP-CUST-NAME    TO WS-OUT-CUST-NAME
           MOVE WS-INP-ACCT-NUMBER  TO WS-OUT-ACCT-NUMBER
           MOVE WS-INP-ACCT-TYPE    TO WS-OUT-ACCT-TYPE
           MOVE WS-INP-BALANCE      TO WS-OUT-BALANCE
           MOVE WS-DAILY-INTEREST   TO WS-OUT-DAILY-INT
           MOVE WS-INP-YTD-INT      TO WS-OUT-YTD-INT
           MOVE WS-INP-REGION-CD    TO WS-OUT-REGION-CD
           MOVE WS-INP-BRANCH-CD    TO WS-OUT-BRANCH-CD.

       2500-WRITE-OUTPUT.
           WRITE OUTPUT-RECORD FROM WS-OUT-REC
           ADD 1 TO WS-TOTAL-WRITTEN.

      *------- WRITE CHECKPOINT EVERY N RECORDS -------*
       2600-CHECKPOINT.
           ADD 1 TO WS-CHKPT-COUNTER
           IF WS-CHKPT-COUNTER >= WS-CHKPT-FREQ
              INITIALIZE WS-CHKPT-DATA
              MOVE WS-TOTAL-READ TO WS-CHKPT-RECORDS-PROC
              STRING WS-INP-CUST-ID WS-INP-ACCT-NUMBER
                 DELIMITED BY SIZE
                 INTO WS-CHKPT-LAST-KEY
              END-STRING
              REWRITE CHECKPOINT-RECORD FROM WS-CHKPT-DATA
              MOVE 0 TO WS-CHKPT-COUNTER
              DISPLAY 'CHECKPOINT AT: ' WS-TOTAL-READ
           END-IF.

       3000-FINALIZE.
           CLOSE INPUT-FILE
           CLOSE OUTPUT-FILE
           CLOSE CHECKPOINT-FILE
           CLOSE RATE-REF-FILE

           DISPLAY '======================================='
           DISPLAY WS-PROGRAM-NAME ' TRANSFORM COMPLETE'
           DISPLAY 'RECORDS READ   : ' WS-TOTAL-READ
           DISPLAY 'RECORDS WRITTEN: ' WS-TOTAL-WRITTEN
           DISPLAY 'RETURN CODE    : ' WS-RETURN-CODE
           DISPLAY '======================================='.
