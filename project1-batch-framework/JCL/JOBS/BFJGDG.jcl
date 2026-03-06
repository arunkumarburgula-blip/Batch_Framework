//BFJGDG   JOB (ACCT001,'BATCH-FW'),
//            'GDG MANAGEMENT',
//            CLASS=A,
//            MSGCLASS=X,
//            MSGLEVEL=(1,1),
//            NOTIFY=&SYSUID
//*
//*================================================================*
//*  JOB  : BFJGDG                                                 *
//*  DESC : GDG BASE DEFINITION AND GENERATION MANAGEMENT          *
//*         RUN ONCE DURING INITIAL SETUP OR GDG EXPANSION         *
//*                                                                 *
//*  GDG RETENTION STRATEGY:                                        *
//*    ARCHIVE  - 30 GENERATIONS (NOEMPTY) - DAILY STMT OUTPUT     *
//*    BACKUP   - 7 GENERATIONS  (EMPTY)   - WEEKLY FULL BACKUP    *
//*================================================================*
//*
//  SET GDGARC='PROD.BATCH.STMT.ARCHIVE'
//  SET GDGBKP='PROD.BATCH.STMT.BACKUP'
//*
//*================================================================*
//*  STEP010 - DEFINE ARCHIVE GDG BASE (30 GENS, NOEMPTY)          *
//*  NOEMPTY: UNCATALOG OLDEST WHEN LIMIT REACHED                  *
//*           (DOES NOT DELETE ALL GENERATIONS)                     *
//*================================================================*
//STEP010  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DEFINE GDG                               -
    (NAME(&GDGARC)                         -
     LIMIT(30)                             -
     NOEMPTY                               -
     SCRATCH)
  SET MAXCC = 0
/*
//*
//*================================================================*
//*  STEP020 - DEFINE BACKUP GDG BASE (7 GENS, EMPTY)              *
//*  EMPTY: DELETE ALL GENERATIONS WHEN LIMIT REACHED               *
//*         (FULL REFRESH WEEKLY)                                   *
//*================================================================*
//STEP020  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  DEFINE GDG                               -
    (NAME(&GDGBKP)                         -
     LIMIT(7)                              -
     EMPTY                                 -
     SCRATCH)
  SET MAXCC = 0
/*
//*
//*================================================================*
//*  STEP030 - LIST CATALOG TO VERIFY DEFINITIONS                  *
//*================================================================*
//STEP030  EXEC PGM=IDCAMS
//SYSPRINT DD SYSOUT=*
//SYSIN    DD *
  LISTCAT ENTRIES(&GDGARC) GDG ALL
  LISTCAT ENTRIES(&GDGBKP) GDG ALL
/*
//*
//*================================================================*
//*  STEP040 - ALTER GDG LIMIT (USE WHEN EXPANDING)                *
//*  UNCOMMENT AND MODIFY AS NEEDED                                *
//*================================================================*
//*STEP040 EXEC PGM=IDCAMS
//*SYSPRINT DD SYSOUT=*
//*SYSIN   DD *
//* ALTER &GDGARC                            -
//*   LIMIT(45)
//*
//
