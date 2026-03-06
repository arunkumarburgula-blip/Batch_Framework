//BFJREST  JOB (ACCT001,'BATCH-FW'),
//            'RESTART UTILITY',
//            CLASS=A,
//            MSGCLASS=X,
//            MSGLEVEL=(1,1),
//            NOTIFY=&SYSUID,
//            TIME=(0,15),
//            REGION=0M
//*
//*================================================================*
//*  JOB  : BFJREST                                                *
//*  DESC : RESTART UTILITY FOR BFJMAIN BATCH CHAIN                *
//*         CLEANS UP INTERMEDIATE DATASETS AND GDG GENS           *
//*         BEFORE RESTARTING FROM A SPECIFIC STEP                  *
//*                                                                 *
//*  USAGE: SET &RSTSTEP TO THE STEP TO RESTART FROM:              *
//*         STEP010 - FULL RESTART (DELETES ALL INTERMEDIATE)      *
//*         STEP020 - KEEPS EXTRACT, DELETES VALID+                *
//*         STEP030 - KEEPS EXTRACT+VALID, DELETES SORTED+         *
//*         STEP040 - KEEPS THRU SORTED, DELETES XFORMED+          *
//*         STEP050 - KEEPS THRU XFORMED, DELETES REPORT+          *
//*         STEP060 - KEEPS THRU REPORT, DELETES GDG(+1)           *
//*                                                                 *
//*  IMPORTANT: ALWAYS VERIFY GDG CATALOG STATUS VIA LISTCAT       *
//*             BEFORE RESTART WHEN STEP060 FAILED                  *
//*================================================================*
//*
//  SET HLQ=PROD.BATCH.STMT
//  SET GDGBASE='PROD.BATCH.STMT.ARCHIVE'
//  SET RUNDATE=&LYYMMDD
//  SET RSTSTEP=STEP010
//*
//*================================================================*
//*  CLEANUP010 - DELETE ALL INTERMEDIATE FILES (FULL RESTART)      *
//*================================================================*
//CLN010   IF (&RSTSTEP EQ STEP010) THEN
//*
//DEL010   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE &HLQ..EXTRACT(&RUNDATE)        PURGE
  DELETE &HLQ..EXTRACT.ERRORS           PURGE
  DELETE &HLQ..VALID(&RUNDATE)          PURGE
  DELETE &HLQ..REJECTS(&RUNDATE)        PURGE
  DELETE &HLQ..SORTED(&RUNDATE)         PURGE
  DELETE &HLQ..XFORMED(&RUNDATE)        PURGE
  DELETE &HLQ..SUMMARY(&RUNDATE)        PURGE
  DELETE &HLQ..CHKPT.BFTRN01           PURGE
  SET MAXCC = 0
/*
//*
//CLN010E  ENDIF
//*
//*================================================================*
//*  CLEANUP020 - KEEP EXTRACT, DELETE VALID ONWARDS                *
//*================================================================*
//CLN020   IF (&RSTSTEP EQ STEP020) THEN
//*
//DEL020   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE &HLQ..VALID(&RUNDATE)          PURGE
  DELETE &HLQ..REJECTS(&RUNDATE)        PURGE
  DELETE &HLQ..SORTED(&RUNDATE)         PURGE
  DELETE &HLQ..XFORMED(&RUNDATE)        PURGE
  DELETE &HLQ..SUMMARY(&RUNDATE)        PURGE
  DELETE &HLQ..CHKPT.BFTRN01           PURGE
  SET MAXCC = 0
/*
//*
//CLN020E  ENDIF
//*
//*================================================================*
//*  CLEANUP030 - KEEP THRU VALID, DELETE SORTED ONWARDS            *
//*================================================================*
//CLN030   IF (&RSTSTEP EQ STEP030) THEN
//*
//DEL030   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE &HLQ..SORTED(&RUNDATE)         PURGE
  DELETE &HLQ..XFORMED(&RUNDATE)        PURGE
  DELETE &HLQ..SUMMARY(&RUNDATE)        PURGE
  DELETE &HLQ..CHKPT.BFTRN01           PURGE
  SET MAXCC = 0
/*
//*
//CLN030E  ENDIF
//*
//*================================================================*
//*  CLEANUP040 - KEEP THRU SORTED, DELETE XFORMED ONWARDS          *
//*================================================================*
//CLN040   IF (&RSTSTEP EQ STEP040) THEN
//*
//DEL040   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE &HLQ..XFORMED(&RUNDATE)        PURGE
  DELETE &HLQ..SUMMARY(&RUNDATE)        PURGE
  DELETE &HLQ..CHKPT.BFTRN01           PURGE
  SET MAXCC = 0
/*
//*
//CLN040E  ENDIF
//*
//*================================================================*
//*  CLEANUP050 - KEEP THRU XFORMED, DELETE REPORT FILES            *
//*================================================================*
//CLN050   IF (&RSTSTEP EQ STEP050) THEN
//*
//DEL050   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE &HLQ..SUMMARY(&RUNDATE)        PURGE
  SET MAXCC = 0
/*
//*
//CLN050E  ENDIF
//*
//*================================================================*
//*  CLEANUP060 - GDG GENERATION CLEANUP                            *
//*  CAUTION: VERIFY CATALOG STATUS BEFORE RUNNING                  *
//*================================================================*
//CLN060   IF (&RSTSTEP EQ STEP060) THEN
//*
//LSTCAT   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  LISTCAT ENTRIES(&GDGBASE) ALL
/*
//*
//DEL060   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DELETE &GDGBASE.(0)                   PURGE
  SET MAXCC = 0
/*
//*
//CLN060E  ENDIF
//*
//*================================================================*
//*  VERIFY - LISTCAT ALL INTERMEDIATE FILES POST CLEANUP           *
//*================================================================*
//VERIFY   EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  LISTCAT ENTRIES(&HLQ..**) ALL
  SET MAXCC = 0
/*
//*
//*================================================================*
//*  NOTIFY ONCALL THAT CLEANUP IS COMPLETE                        *
//*================================================================*
//NOTREST  EXEC PGM=IKJEFT01,
//            PARM='SEND ''BFJREST CLEANUP COMPLETE FOR &RSTSTEP'' +
//            U(ONCALL)'
//SYSTSPRT DD SYSOUT=*
//SYSTSIN  DD DUMMY
//
