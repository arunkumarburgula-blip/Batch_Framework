*================================================================*
*  SORT CARD: SRTRPT01                                            *
*  DESC    : PRE-REPORT SORT FOR CONTROL BREAK PROCESSING         *
*            SORTS BY REGION/BRANCH/CUSTNAME FOR REPORT OUTPUT     *
*            ADDS FORMATTED FIELDS VIA OUTREC                      *
*================================================================*
*
  SORT FIELDS=(386,3,CH,A,      * REGION CODE
               389,5,CH,A,      * BRANCH CODE
               11,30,CH,A)      * CUSTOMER LAST NAME
*
*================================================================*
*  OUTREC - ADD FORMATTED TYPE DESCRIPTION                        *
*  ACCT TYPE AT POS 75: CK=CHECKING, SV=SAVINGS, MM=MONEY MKT   *
*================================================================*
  OUTREC IFTHEN=(WHEN=(75,2,CH,EQ,C'CK'),
                 OVERLAY=(500:C'CHECKING  ')),
         IFTHEN=(WHEN=(75,2,CH,EQ,C'SV'),
                 OVERLAY=(500:C'SAVINGS   ')),
         IFTHEN=(WHEN=(75,2,CH,EQ,C'MM'),
                 OVERLAY=(500:C'MONEY MKT ')),
         IFTHEN=(WHEN=(75,2,CH,EQ,C'CD'),
                 OVERLAY=(500:C'CERT DEPST')),
         IFTHEN=(WHEN=NONE,
                 OVERLAY=(500:C'UNKNOWN   '))
*
*================================================================*
*  STATISTICAL SUMMARY                                            *
*================================================================*
  OUTFIL FNAMES=STATS,
    REMOVECC,
    SECTIONS=(386,3,
      HEADER3=('REGION: ',386,3,/,
               '  ACCOUNTS: ',COUNT=(M11,LENGTH=7)),
      TRAILER3=('  SUBTOTAL: ',TOT=(M11,LENGTH=9)))
