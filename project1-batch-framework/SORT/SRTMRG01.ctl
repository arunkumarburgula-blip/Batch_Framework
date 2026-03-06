*================================================================*
*  SORT CARD: SRTMRG01                                           *
*  DESC    : SORT AND DEDUPLICATE EXTRACTED RECORDS               *
*            PRIMARY KEY: REGION(1,3) + BRANCH(4,5) + CUSTID      *
*            DEDUP ON: ACCOUNT NUMBER                              *
*            REFORMATS INCLUDE FIELDS FOR DOWNSTREAM PROCESSING    *
*================================================================*
*
  SORT FIELDS=(386,3,CH,A,      * REGION CODE  (POS 386, LEN 3)
               389,5,CH,A,      * BRANCH CODE  (POS 389, LEN 5)
               1,10,CH,A,       * CUSTOMER ID  (POS 1,   LEN 10)
               63,12,CH,A)      * ACCOUNT NUM  (POS 63,  LEN 12)
*
  SUM FIELDS=NONE               * DEDUP - KEEP FIRST OF DUPLICATES
*
*================================================================*
*  INCLUDE ONLY ACTIVE ACCOUNTS (STATUS = 'O' AT POS 77)         *
*================================================================*
  INCLUDE COND=(77,1,CH,EQ,C'O')
*
*================================================================*
*  OUTFIL - WRITE RECORD COUNTS TO SEPARATE FILE                 *
*================================================================*
  OUTFIL FNAMES=RPTOUT,
    REMOVECC,
    HEADER1=('SORT SRTMRG01 - RECORD COUNT SUMMARY',/,
             '====================================',/),
    TRAILER1=('TOTAL INPUT  RECORDS: ',COUNT=(M11,LENGTH=9),/,
              'TOTAL OUTPUT RECORDS: ',TOT=(M11,LENGTH=9))
