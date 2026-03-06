# Batch Processing Framework (Z/OS)

## Overview
A production-grade **batch processing framework** for Z/OS that handles nightly account statement generation for a financial institution. Processes millions of customer records through a multi-step batch chain with full restart/recovery capability, GDG-managed outputs, and conditional step execution.

## Architecture

```
 ┌─────────────────────────────────────────────────────────┐
 │                  CA-7 / TWS SCHEDULER                    │
 │                  Job: NIGHTLY-STMT-GEN                   │
 └────────────────────────┬────────────────────────────────┘
                          │
     ┌────────────────────┼────────────────────────┐
     ▼                    ▼                         ▼
 ┌────────┐        ┌───────────┐            ┌────────────┐
 │ STEP010 │──────▶│  STEP020   │──────────▶│  STEP030    │
 │ EXTRACT │       │  VALIDATE  │           │  SORT/MERGE │
 │ BFEXT01 │       │  BFVAL01   │           │  DFSORT     │
 └────────┘        └───────────┘            └─────┬──────┘
                                                   │
     ┌─────────────────────────────────────────────┘
     ▼                    ▼                         ▼
 ┌────────────┐    ┌───────────┐            ┌────────────┐
 │  STEP040    │──▶│  STEP050   │──────────▶│  STEP060    │
 │  TRANSFORM  │   │  REPORT    │           │  ARCHIVE    │
 │  BFTRN01    │   │  BFRPT01   │           │  GDG ROLL   │
 └────────────┘    └───────────┘            └────────────┘
```

## Components

### JCL
| Member       | Description                                        |
|-------------|-----------------------------------------------------|
| `BFJMAIN`   | Master job stream — 6-step chain with restart logic |
| `BFJREST`   | Restart job — parameterized for any step restart    |
| `BFJGDG`    | GDG base/generation management                     |
| `BFJPROC`   | Cataloged PROC — reusable COBOL execution proc     |

### COBOL Programs
| Program      | Description                                        |
|-------------|-----------------------------------------------------|
| `BFEXT01`   | DB2 extract — reads CUSTOMER/ACCOUNT tables         |
| `BFVAL01`   | Record validation — edits, cross-checks, error file |
| `BFTRN01`   | Business transformation — calcs, formatting         |
| `BFRPT01`   | Report generator — control breaks, page headers     |

### SORT Control Cards
| Member       | Description                                        |
|-------------|-----------------------------------------------------|
| `SRTMRG01`  | Merge/dedup extracted files by account key          |
| `SRTRPT01`  | Pre-report sort by region/branch/account            |

### Copybooks
| Member       | Description                                        |
|-------------|-----------------------------------------------------|
| `CPYCUST`   | Customer master record layout (200 bytes)           |
| `CPYACCT`   | Account detail record layout (300 bytes)            |
| `CPYRPT`    | Report line layout — header/detail/trailer          |
| `CPYERR`    | Error record layout with reason codes               |

## Key Senior-Level Patterns Demonstrated

- **Restart/Recovery**: RESTART parameter, GDG version-aware rollback, checkpoint logic
- **Conditional Execution**: IF/THEN/ELSE based on RC from prior steps
- **GDG Management**: Rolling generations, EMPTY vs NOEMPTY, catalog cleanup
- **Symbolic Parameterization**: Single JCL drives DEV/QA/PROD via PROC overrides
- **ABEND Handling**: S0C7, S222, S806 detection with automated notification
- **Sort as ETL**: DFSORT INREC/OUTREC/OUTFIL for data transformation
- **Control-Break Reporting**: Multi-level breaks with subtotals and grand totals
- **Production Standards**: MSGCLASS, NOTIFY, TIME limits, REGION sizing

## How to Deploy
1. Upload JCL members to `SYS1.JCLLIB` or project PDS
2. Upload COBOL source to `SYS1.SRCLIB`
3. Upload copybooks to `SYS1.COPYLIB`
4. Upload SORT cards to `SYS1.SORTLIB`
5. Customize symbolics in `BFJMAIN` for your environment
6. Define GDG base using `BFJGDG`
7. Submit `BFJMAIN` or schedule via CA-7/TWS
