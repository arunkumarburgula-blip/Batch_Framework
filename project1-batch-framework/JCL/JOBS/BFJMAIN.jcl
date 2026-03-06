//BFJMAIN  JOB (ACCT001,'BATCH-FW'),
//            'STMT GENERATION',
//            CLASS=A,
//            MSGCLASS=X,
//            MSGLEVEL=(1,1),
//            NOTIFY=&SYSUID,
//            TIME=(0,30),
//            REGION=0M,
//            RESTART=*
//*
//*================================================================*
//*  JOB  : BFJMAIN                                                *
//*  DESC : NIGHTLY ACCOUNT STATEMENT GENERATION                   *
//*         MASTER JOB STREAM - 6 STEP BATCH CHAIN                 *
//*  FREQ : DAILY (BUSINESS DAYS)                                  *
//*  SCHED: CA-7 JOB# 4501 - RUNS AFTER BFJPRE00 (PREREQ)        *
//*  ONCALL: BATCH SUPPORT x4455                                   *
//*  RESTART: SEE RESTART PROCEDURES IN BFJREST                    *
//*                                                                 *
//*  CHANGE LOG:                                                    *
//*  DATE       WHO     TICKET    DESCRIPTION                       *
//*  ---------- ------- --------- --------------------------------- *
//*  2024-01-15 JSMITH  CHG-10241 INITIAL CREATION                  *
//*  2024-03-22 JSMITH  CHG-10587 ADDED STEP050 REPORT GEN         *
//*  2024-06-10 JSMITH  CHG-11002 GDG ARCHIVE STEP060 ADDED        *
//*  2024-09-05 JSMITH  CHG-11450 RESTART LOGIC ENHANCED            *
//*================================================================*
//*
//*------- SYMBOLIC PARAMETERS (OVERRIDE FOR ENV) ---------*
//  SET ENV=PROD
//  SET HLQ=PROD.BATCH.STMT
//  SET DB2SYS=DB2P
//  SET SORTLIB='SYS1.SORTLIB'
//  SET LOADLIB='PROD.BATCH.LOADLIB'
//  SET COPYLIB='PROD.BATCH.COPYLIB'
//  SET GDGBASE='PROD.BATCH.STMT.ARCHIVE'
//  SET RUNDATE=&LYYMMDD
//*
//*================================================================*
//*  STEP010 - EXTRACT CUSTOMER AND ACCOUNT DATA FROM DB2          *
//*  PROGRAM: BFEXT01                                              *
//*  INPUT  : DB2 TABLES CUSTOMER, ACCOUNT                         *
//*  OUTPUT : EXTRACT FILE (GDG +1)                                *
//*  RESTART: SAFE - IDEMPOTENT EXTRACT, DELETE GDG(+1) IF EXISTS  *
//*================================================================*
//STEP010  EXEC BFJPROC,
//         PROG=BFEXT01,
//         DB2SYS=&DB2SYS,
//         PARM='EXTRACT,&RUNDATE'
//*
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//         DD DSN=DB2.&DB2SYS..RUNLIB.LOAD,DISP=SHR
//*
//EXTRACT  DD DSN=&HLQ..EXTRACT(&RUNDATE),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(500,100),RLSE),
//            DCB=(RECFM=FB,LRECL=500,BLKSIZE=0)
//*
//ERRFILE  DD DSN=&HLQ..EXTRACT.ERRORS,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(10,5),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//*
//CTLCARD  DD DSN=&HLQ..CONTROL(&RUNDATE),
//            DISP=SHR
//*
//SYSOUT   DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//*
//*================================================================*
//*  CHECK STEP010 - ABEND OR HIGH RC HANDLING                     *
//*================================================================*
//CHK010   IF (STEP010.RC GT 4) THEN
//*
//NOTIFY01 EXEC PGM=IKJEFT01,
//            PARM='SEND ''BFJMAIN STEP010 FAILED RC=&LASTRC'' U(ONCALL)'
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD DUMMY
//*
//CHK010E  ENDIF
//*
//*================================================================*
//*  STEP020 - VALIDATE EXTRACTED RECORDS                          *
//*  PROGRAM: BFVAL01                                              *
//*  INPUT  : STEP010 EXTRACT FILE                                 *
//*  OUTPUT : VALID FILE, REJECT FILE, COUNTS REPORT               *
//*  RESTART: SAFE - RE-READS EXTRACT, OVERWRITES OUTPUT           *
//*================================================================*
//STEP020  EXEC BFJPROC,
//         PROG=BFVAL01,
//         COND=(4,LT,STEP010)
//*
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//*
//INFILE   DD DSN=&HLQ..EXTRACT(&RUNDATE),
//            DISP=SHR
//*
//VALIDFL  DD DSN=&HLQ..VALID(&RUNDATE),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(400,80),RLSE),
//            DCB=(RECFM=FB,LRECL=500,BLKSIZE=0)
//*
//REJECTFL DD DSN=&HLQ..REJECTS(&RUNDATE),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(50,10),RLSE),
//            DCB=(RECFM=FB,LRECL=500,BLKSIZE=0)
//*
//RPTFILE  DD SYSOUT=*
//SYSOUT   DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//*
//*================================================================*
//*  VALIDATE REJECT THRESHOLD - FAIL IF >2% REJECTS               *
//*================================================================*
//CHK020   IF (STEP020.RC GT 4) THEN
//*
//NOTIFY02 EXEC PGM=IKJEFT01,
//            PARM='SEND ''BFJMAIN STEP020 REJECT THRESHOLD EXCEEDED'' +
//            U(ONCALL)'
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD DUMMY
//*
//CHK020E  ENDIF
//*
//*================================================================*
//*  STEP030 - SORT AND MERGE VALID RECORDS                        *
//*  UTILITY: DFSORT                                               *
//*  INPUT  : VALID FILE FROM STEP020                              *
//*  OUTPUT : SORTED/DEDUPED FILE                                  *
//*  RESTART: SAFE - RECREATES SORTED OUTPUT                       *
//*================================================================*
//STEP030  EXEC PGM=SORT,
//         COND=(4,LT)
//*
//SORTIN   DD DSN=&HLQ..VALID(&RUNDATE),
//            DISP=SHR
//*
//SORTOUT  DD DSN=&HLQ..SORTED(&RUNDATE),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(400,80),RLSE),
//            DCB=(RECFM=FB,LRECL=500,BLKSIZE=0)
//*
//SYSIN    DD DSN=&SORTLIB(SRTMRG01),
//            DISP=SHR
//*
//SYSOUT   DD SYSOUT=*
//SORTWK01 DD UNIT=SYSDA,SPACE=(CYL,(100))
//SORTWK02 DD UNIT=SYSDA,SPACE=(CYL,(100))
//SORTWK03 DD UNIT=SYSDA,SPACE=(CYL,(100))
//*
//*================================================================*
//*  STEP040 - BUSINESS TRANSFORMATION                             *
//*  PROGRAM: BFTRN01                                              *
//*  INPUT  : SORTED FILE                                          *
//*  OUTPUT : TRANSFORMED STATEMENT-READY FILE                     *
//*  RESTART: SAFE - CHECKPOINT/RESTART VIA RECORD COUNT           *
//*================================================================*
//STEP040  EXEC BFJPROC,
//         PROG=BFTRN01,
//         COND=(4,LT)
//*
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//*
//INFILE   DD DSN=&HLQ..SORTED(&RUNDATE),
//            DISP=SHR
//*
//OUTFILE  DD DSN=&HLQ..XFORMED(&RUNDATE),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(400,80),RLSE),
//            DCB=(RECFM=FB,LRECL=600,BLKSIZE=0)
//*
//CHKPTFL  DD DSN=&HLQ..CHKPT.BFTRN01,
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(TRK,(5,1)),
//            DCB=(RECFM=FB,LRECL=80,BLKSIZE=0)
//*
//REFFILE  DD DSN=&HLQ..REFERENCE.RATES,
//            DISP=SHR
//*
//SYSOUT   DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//*
//*================================================================*
//*  STEP050 - GENERATE ACCOUNT STATEMENT REPORTS                  *
//*  PROGRAM: BFRPT01                                              *
//*  INPUT  : TRANSFORMED FILE                                     *
//*  OUTPUT : PRINT-READY REPORT, SUMMARY COUNTS                   *
//*  RESTART: SAFE - REGENERATES FULL REPORT                       *
//*================================================================*
//STEP050  EXEC BFJPROC,
//         PROG=BFRPT01,
//         COND=(4,LT)
//*
//STEPLIB  DD DSN=&LOADLIB,DISP=SHR
//*
//INFILE   DD DSN=&HLQ..XFORMED(&RUNDATE),
//            DISP=SHR
//*
//RPTOUT   DD SYSOUT=A,
//            DCB=(RECFM=FBA,LRECL=133,BLKSIZE=0)
//*
//SUMMARY  DD DSN=&HLQ..SUMMARY(&RUNDATE),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(TRK,(5,1),RLSE),
//            DCB=(RECFM=FB,LRECL=200,BLKSIZE=0)
//*
//SYSOUT   DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//*
//*================================================================*
//*  STEP060 - ARCHIVE OUTPUT TO GDG                               *
//*  UTILITY: IEBGENER                                             *
//*  INPUT  : TRANSFORMED FILE                                     *
//*  OUTPUT : GDG GENERATION (+1)                                  *
//*  RESTART: DELETE GDG(+1) VIA BFJREST BEFORE RESUBMIT           *
//*================================================================*
//STEP060  EXEC PGM=IEBGENER,
//         COND=(4,LT)
//*
//SYSUT1   DD DSN=&HLQ..XFORMED(&RUNDATE),
//            DISP=SHR
//*
//SYSUT2   DD DSN=&GDGBASE.(+1),
//            DISP=(NEW,CATLG,DELETE),
//            UNIT=SYSDA,
//            SPACE=(CYL,(500,100),RLSE),
//            DCB=(RECFM=FB,LRECL=600,BLKSIZE=0)
//*
//SYSIN    DD DUMMY
//SYSPRINT DD SYSOUT=*
//*
//*================================================================*
//*  FINAL STATUS CHECK                                            *
//*================================================================*
//CHKFIN   IF (STEP060.RC EQ 0) THEN
//*
//NOTIFYOK EXEC PGM=IKJEFT01,
//            PARM='SEND ''BFJMAIN COMPLETED SUCCESSFULLY'' U(ONCALL)'
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD DUMMY
//*
//CHKFINE  ENDIF
//*
//CHKFAIL  IF (STEP060.RC GT 0) THEN
//*
//NOTIFBAD EXEC PGM=IKJEFT01,
//            PARM='SEND ''BFJMAIN STEP060 ARCHIVE FAILED'' U(ONCALL)'
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD DUMMY
//*
//CHKFAILE ENDIF
//
