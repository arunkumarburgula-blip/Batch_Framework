       IDENTIFICATION DIVISION.
       PROGRAM-ID.    BFRPT01.
       AUTHOR.        MAINFRAME-DEV.
       DATE-WRITTEN.  2024-03-22.
      *================================================================*
      *  PROGRAM : BFRPT01                                              *
      *  DESC    : MULTI-LEVEL CONTROL BREAK REPORT GENERATOR          *
      *            PRODUCES ACCOUNT STATEMENT SUMMARY REPORT             *
      *            WITH SUBTOTALS BY REGION AND BRANCH                   *
      *                                                                 *
      *  CONTROL BREAK HIERARCHY:                                       *
      *    LEVEL 1 - REGION CODE (MAJOR)                               *
      *    LEVEL 2 - BRANCH CODE (MINOR)                               *
      *                                                                 *
      *  OUTPUT: PRINT-READY REPORT WITH ASA CARRIAGE CONTROL          *
      *          SUMMARY COUNTS FILE FOR DOWNSTREAM RECONCILIATION     *
      *================================================================*

       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT INPUT-FILE
               ASSIGN TO INFILE
               FILE STATUS IS WS-INPUT-FS.

           SELECT REPORT-FILE
               ASSIGN TO RPTOUT
               FILE STATUS IS WS-REPORT-FS.

           SELECT SUMMARY-FILE
               ASSIGN TO SUMMARY
               FILE STATUS IS WS-SUMMARY-FS.

       DATA DIVISION.
       FILE SECTION.

       FD  INPUT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 600 CHARACTERS.
       01  INPUT-RECORD                    PIC X(600).

       FD  REPORT-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 133 CHARACTERS.
       01  REPORT-RECORD                   PIC X(133).

       FD  SUMMARY-FILE
           RECORDING MODE IS F
           RECORD CONTAINS 200 CHARACTERS.
       01  SUMMARY-RECORD                  PIC X(200).

       WORKING-STORAGE SECTION.

       01  WS-PROGRAM-NAME                 PIC X(08) VALUE 'BFRPT01'.

       01  WS-INPUT-FS                     PIC X(02).
       01  WS-REPORT-FS                    PIC X(02).
       01  WS-SUMMARY-FS                   PIC X(02).

       01  WS-EOF-FLAG                     PIC X(01) VALUE 'N'.
           88  END-OF-FILE                           VALUE 'Y'.

      *------- INPUT MAP -------*
       01  WS-INP-REC.
           05  WS-INP-CUST-ID             PIC X(10).
           05  WS-INP-CUST-NAME           PIC X(51).
           05  WS-INP-ACCT-NUMBER         PIC X(12).
           05  WS-INP-ACCT-TYPE           PIC X(02).
           05  WS-INP-BALANCE             PIC S9(13)V99 COMP-3.
           05  WS-INP-DAILY-INT           PIC S9(09)V99 COMP-3.
           05  WS-INP-MTD-INT             PIC S9(11)V99 COMP-3.
           05  WS-INP-YTD-INT             PIC S9(11)V99 COMP-3.
           05  WS-INP-MAINT-FEE           PIC S9(05)V99 COMP-3.
           05  WS-INP-TIER                PIC X(10).
           05  WS-INP-STMT-FROM           PIC X(10).
           05  WS-INP-STMT-TO             PIC X(10).
           05  WS-INP-REGION-CD           PIC X(03).
           05  WS-INP-BRANCH-CD           PIC X(05).
           05  WS-INP-FILLER              PIC X(441).

      *------- CONTROL BREAK FIELDS -------*
       01  WS-PREV-REGION                 PIC X(03) VALUE HIGH-VALUES.
       01  WS-PREV-BRANCH                 PIC X(05) VALUE HIGH-VALUES.

      *------- ACCUMULATORS - BRANCH LEVEL -------*
       01  WS-BRANCH-TOTALS.
           05  WS-BR-ACCT-COUNT            PIC 9(07) VALUE 0.
           05  WS-BR-BAL-TOTAL             PIC S9(15)V99 COMP-3
                                           VALUE 0.
           05  WS-BR-FEE-TOTAL             PIC S9(11)V99 COMP-3
                                           VALUE 0.

      *------- ACCUMULATORS - REGION LEVEL -------*
       01  WS-REGION-TOTALS.
           05  WS-RG-ACCT-COUNT            PIC 9(09) VALUE 0.
           05  WS-RG-BAL-TOTAL             PIC S9(15)V99 COMP-3
                                           VALUE 0.

      *------- ACCUMULATORS - GRAND TOTAL -------*
       01  WS-GRAND-TOTALS.
           05  WS-GT-ACCT-COUNT            PIC 9(09) VALUE 0.
           05  WS-GT-BAL-TOTAL             PIC S9(15)V99 COMP-3
                                           VALUE 0.

      *------- PAGE CONTROL -------*
       01  WS-PAGE-NUMBER                  PIC 9(05) VALUE 0.
       01  WS-LINE-COUNT                   PIC 9(03) VALUE 99.
       01  WS-MAX-LINES                    PIC 9(03) VALUE 55.
       01  WS-REPORT-DATE                  PIC X(10).
       01  WS-RETURN-CODE                  PIC S9(04) COMP VALUE 0.

      *------- REPORT LAYOUTS -------*
           COPY CPYRPT.

      *------- SUMMARY OUTPUT LAYOUT -------*
       01  WS-SUMMARY-REC.
           05  WS-SUM-REGION               PIC X(03).
           05  WS-SUM-BRANCH               PIC X(05).
           05  WS-SUM-ACCT-COUNT           PIC 9(09).
           05  WS-SUM-BAL-TOTAL            PIC S9(15)V99.
           05  WS-SUM-FILLER               PIC X(156).

       PROCEDURE DIVISION.

       0000-MAIN-PROCESS.
           PERFORM 1000-INITIALIZE
           PERFORM 2000-PROCESS-RECORDS
              UNTIL END-OF-FILE
           IF WS-GT-ACCT-COUNT > 0
              PERFORM 2500-BRANCH-BREAK
              PERFORM 2600-REGION-BREAK
              PERFORM 2700-GRAND-TOTAL
           END-IF
           PERFORM 3000-FINALIZE
           MOVE WS-RETURN-CODE TO RETURN-CODE
           STOP RUN.

       1000-INITIALIZE.
           DISPLAY WS-PROGRAM-NAME ' - REPORT GENERATION STARTED'
           MOVE FUNCTION CURRENT-DATE(1:4) TO WS-REPORT-DATE(1:4)
           MOVE '-' TO WS-REPORT-DATE(5:1)
           MOVE FUNCTION CURRENT-DATE(5:2) TO WS-REPORT-DATE(6:2)
           MOVE '-' TO WS-REPORT-DATE(8:1)
           MOVE FUNCTION CURRENT-DATE(7:2) TO WS-REPORT-DATE(9:2)
           OPEN INPUT  INPUT-FILE
           OPEN OUTPUT REPORT-FILE
           OPEN OUTPUT SUMMARY-FILE
           READ INPUT-FILE INTO WS-INP-REC
             AT END SET END-OF-FILE TO TRUE
           END-READ.

       2000-PROCESS-RECORDS.
      *------- CHECK FOR CONTROL BREAKS -------*
           IF WS-INP-REGION-CD NOT = WS-PREV-REGION
              IF WS-PREV-REGION NOT = HIGH-VALUES
                 PERFORM 2500-BRANCH-BREAK
                 PERFORM 2600-REGION-BREAK
              END-IF
              MOVE WS-INP-REGION-CD TO WS-PREV-REGION
              MOVE HIGH-VALUES TO WS-PREV-BRANCH
           END-IF

           IF WS-INP-BRANCH-CD NOT = WS-PREV-BRANCH
              IF WS-PREV-BRANCH NOT = HIGH-VALUES
                 PERFORM 2500-BRANCH-BREAK
              END-IF
              MOVE WS-INP-BRANCH-CD TO WS-PREV-BRANCH
              INITIALIZE WS-BRANCH-TOTALS
           END-IF

      *------- PRINT PAGE HEADER IF NEEDED -------*
           IF WS-LINE-COUNT >= WS-MAX-LINES
              PERFORM 2100-PAGE-HEADER
           END-IF

      *------- PRINT DETAIL LINE -------*
           PERFORM 2200-DETAIL-LINE

      *------- ACCUMULATE -------*
           ADD 1                TO WS-BR-ACCT-COUNT
           ADD WS-INP-BALANCE   TO WS-BR-BAL-TOTAL
           ADD WS-INP-MAINT-FEE TO WS-BR-FEE-TOTAL
           ADD 1                TO WS-GT-ACCT-COUNT
           ADD WS-INP-BALANCE   TO WS-GT-BAL-TOTAL

           READ INPUT-FILE INTO WS-INP-REC
             AT END SET END-OF-FILE TO TRUE
           END-READ.

      *------- PAGE HEADER -------*
       2100-PAGE-HEADER.
           ADD 1 TO WS-PAGE-NUMBER
           MOVE WS-REPORT-DATE  TO WS-RPT-PH-DATE
           MOVE WS-PAGE-NUMBER  TO WS-RPT-PH-PAGE-NUM
           WRITE REPORT-RECORD FROM WS-RPT-PAGE-HEADER
           WRITE REPORT-RECORD FROM WS-RPT-COL-HEADER
           MOVE 3 TO WS-LINE-COUNT.

      *------- DETAIL LINE -------*
       2200-DETAIL-LINE.
           INITIALIZE WS-RPT-DETAIL-LINE
           MOVE SPACE            TO WS-RPT-DL-CC
           MOVE WS-INP-REGION-CD TO WS-RPT-DL-REGION
           MOVE WS-INP-BRANCH-CD TO WS-RPT-DL-BRANCH
           MOVE WS-INP-ACCT-NUMBER
                                 TO WS-RPT-DL-ACCTNUM
           MOVE WS-INP-CUST-NAME(1:25)
                                 TO WS-RPT-DL-CUSTNAME
           MOVE WS-INP-ACCT-TYPE TO WS-RPT-DL-TYPE
           MOVE WS-INP-BALANCE   TO WS-RPT-DL-BALANCE
           WRITE REPORT-RECORD FROM WS-RPT-DETAIL-LINE
           ADD 1 TO WS-LINE-COUNT.

      *------- BRANCH SUBTOTAL -------*
       2500-BRANCH-BREAK.
           MOVE WS-BR-ACCT-COUNT TO WS-RPT-ST-COUNT
           MOVE WS-BR-BAL-TOTAL  TO WS-RPT-ST-BALANCE
           WRITE REPORT-RECORD FROM WS-RPT-SUBTOTAL-LINE
           ADD 2 TO WS-LINE-COUNT

      *------- WRITE SUMMARY RECORD FOR RECONCILIATION -------*
           INITIALIZE WS-SUMMARY-REC
           MOVE WS-PREV-REGION    TO WS-SUM-REGION
           MOVE WS-PREV-BRANCH    TO WS-SUM-BRANCH
           MOVE WS-BR-ACCT-COUNT  TO WS-SUM-ACCT-COUNT
           MOVE WS-BR-BAL-TOTAL   TO WS-SUM-BAL-TOTAL
           WRITE SUMMARY-RECORD FROM WS-SUMMARY-REC

           ADD WS-BR-ACCT-COUNT  TO WS-RG-ACCT-COUNT
           ADD WS-BR-BAL-TOTAL   TO WS-RG-BAL-TOTAL.

      *------- REGION SUBTOTAL -------*
       2600-REGION-BREAK.
           MOVE WS-RG-ACCT-COUNT TO WS-RPT-ST-COUNT
           MOVE WS-RG-BAL-TOTAL  TO WS-RPT-ST-BALANCE
           MOVE '  *** REGION TOTAL'
                                 TO WS-RPT-ST-LABEL
           WRITE REPORT-RECORD FROM WS-RPT-SUBTOTAL-LINE
           ADD 2 TO WS-LINE-COUNT
           INITIALIZE WS-REGION-TOTALS.

      *------- GRAND TOTAL -------*
       2700-GRAND-TOTAL.
           MOVE WS-GT-ACCT-COUNT TO WS-RPT-GT-COUNT
           MOVE WS-GT-BAL-TOTAL  TO WS-RPT-GT-BALANCE
           WRITE REPORT-RECORD FROM WS-RPT-GRAND-TOTAL.

       3000-FINALIZE.
           CLOSE INPUT-FILE
           CLOSE REPORT-FILE
           CLOSE SUMMARY-FILE

           DISPLAY '======================================='
           DISPLAY WS-PROGRAM-NAME ' REPORT COMPLETE'
           DISPLAY 'TOTAL ACCOUNTS : ' WS-GT-ACCT-COUNT
           DISPLAY 'TOTAL BALANCE  : ' WS-GT-BAL-TOTAL
           DISPLAY 'PAGES PRINTED  : ' WS-PAGE-NUMBER
           DISPLAY '======================================='.
