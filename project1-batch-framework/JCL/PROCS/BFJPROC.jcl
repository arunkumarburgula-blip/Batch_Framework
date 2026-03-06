//*================================================================*
//*  PROC : BFJPROC                                                *
//*  DESC : REUSABLE COBOL EXECUTION PROC WITH DB2 SUPPORT         *
//*         HANDLES STEPLIB, DB2 ATTACHMENT, REGION SIZING          *
//*                                                                 *
//*  PARAMETERS:                                                    *
//*    PROG    - PROGRAM NAME TO EXECUTE                            *
//*    DB2SYS  - DB2 SUBSYSTEM (DB2D/DB2Q/DB2P)                   *
//*    PLAN    - DB2 PLAN NAME (DEFAULT=PROG NAME)                 *
//*    PARM    - PROGRAM PARAMETERS                                 *
//*    RGN     - REGION SIZE (DEFAULT=0M)                          *
//*    COND    - CONDITION CODE CHECK                               *
//*================================================================*
//BFJPROC  PROC PROG=,
//         DB2SYS=DB2P,
//         PLAN=&PROG,
//         PARM=,
//         RGN=0M,
//         COND=(4,LT)
//*
//*------- DB2 EXECUTION USING IKJEFT01 (TSO BATCH) -------*
//RUN      EXEC PGM=IKJEFT01,
//         REGION=&RGN,
//         COND=&COND,
//         DYNAMNBR=20
//*
//STEPLIB  DD DSN=PROD.BATCH.LOADLIB,DISP=SHR
//         DD DSN=DB2.&DB2SYS..RUNLIB.LOAD,DISP=SHR
//         DD DSN=CEE.SCEERUN,DISP=SHR
//*
//SYSTSPRT DD SYSOUT=*
//SYSPRINT DD SYSOUT=*
//SYSOUT   DD SYSOUT=*
//SYSUDUMP DD SYSOUT=*
//CEEDUMP  DD SYSOUT=*
//*
//SYSTSIN  DD *
  DSN SYSTEM(&DB2SYS)
  RUN PROGRAM(&PROG)           -
      PLAN(&PLAN)              -
      PARM('&PARM')
  END
/*
//*
//         PEND
