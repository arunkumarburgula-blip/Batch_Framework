      *================================================================*
      *  COPYBOOK: CPYCUST                                              *
      *  DESC    : CUSTOMER MASTER RECORD LAYOUT                        *
      *  LRECL   : 200 BYTES                                            *
      *  USED BY : BFEXT01, BFVAL01, BFTRN01                           *
      *================================================================*
       01  WS-CUSTOMER-RECORD.
           05  WS-CUST-HEADER.
               10  WS-CUST-REC-TYPE        PIC X(02).
                   88  CUST-REC-HEADER      VALUE 'CH'.
                   88  CUST-REC-DETAIL      VALUE 'CD'.
                   88  CUST-REC-TRAILER     VALUE 'CT'.
               10  WS-CUST-ID              PIC X(10).
               10  WS-CUST-STATUS          PIC X(01).
                   88  CUST-ACTIVE          VALUE 'A'.
                   88  CUST-INACTIVE        VALUE 'I'.
                   88  CUST-CLOSED          VALUE 'C'.
                   88  CUST-SUSPENDED       VALUE 'S'.
           05  WS-CUST-NAME-INFO.
               10  WS-CUST-LAST-NAME       PIC X(30).
               10  WS-CUST-FIRST-NAME      PIC X(20).
               10  WS-CUST-MIDDLE-INIT     PIC X(01).
           05  WS-CUST-ADDRESS-INFO.
               10  WS-CUST-ADDR-LINE1      PIC X(30).
               10  WS-CUST-ADDR-LINE2      PIC X(30).
               10  WS-CUST-CITY            PIC X(20).
               10  WS-CUST-STATE           PIC X(02).
               10  WS-CUST-ZIP-CODE        PIC X(10).
           05  WS-CUST-CONTACT-INFO.
               10  WS-CUST-PHONE           PIC X(10).
               10  WS-CUST-EMAIL           PIC X(30).
           05  WS-CUST-FILLER              PIC X(04).
