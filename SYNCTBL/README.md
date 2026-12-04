# SYNCTBL – Table synchronization for IBM i

`SYNCTBL` copies the content of a table from a **source library** to a **target library**, even if the target table is locked by users::

- rows that exist in the source but not in the target are **inserted**;
- rows that exist in both but have different values are **updated**;
- rows that are identical are left as they are and counted as **unchanged**.

> **No deletion, by design.**
> Rows that exist only in the target table are **never deleted**. SYNCTBL only adds and updates rows.
> The target may therefore contain more rows than the source after a run. This is intentional:
> it lets you refresh a test or reference environment from another one without losing rows
> that were created locally in the target.

---

## Components

| Source member | Type | Object | Role |
|---|---|---|---|
| [QCMDSRC/SYNCTBL.CMD](QCMDSRC/SYNCTBL.CMD) | CMD | `SYNCTBL` | Command interface (parameters and prompts) |
| [QCLSRC/SYNCTBLC.CLLE](QCLSRC/SYNCTBLC.CLLE) | CLLE | `SYNCTBLC` | Command processing program: prepares the environment, calls the procedure, checks the result |
| [QSQLPRC/SYNCTBLPRC.SQLPRC](QSQLPRC/SYNCTBLPRC.SQLPRC) | SQL procedure | `SYNCTBLPRC` | Builds and runs the dynamic SQL (compare, insert, update, log) |

---

## Parameters

| Keyword | Type | Required | Default | Description |
|---|---|---|---|---|
| `TABLE` | `*NAME` (10) | Yes | – | Table (file) to synchronize. It must exist in both libraries and have a key. |
| `BIBLIO_A` | `*NAME` (10) | Yes | – | Source library (read only). |
| `BIBLIO_B` | `*NAME` (10) | Yes | – | Target library (rows are inserted / updated here). |
| `BIBLIO_LOG` | `*NAME` (10) | No | `QTEMP` | Library of the log table `SYNC_LOG`. With `QTEMP`, the log is lost at the end of the job. |

---

## How it works

### 1. SYNCTBLC (CL program)

1. Sends a start message to the job log.
2. Creates two aliases in `QTEMP`:
   - `QTEMP.SYNC_SRC` → `BIBLIO_A/TABLE`
   - `QTEMP.SYNC_TGT` → `BIBLIO_B/TABLE`
3. Creates the log table `BIBLIO_LOG/SYNC_LOG` if it does not exist
   (`CREATE OR REPLACE ... ON REPLACE PRESERVE ROWS`: the history of earlier runs is kept).
4. Lists the key fields of the source file with `DSPFD TYPE(*ACCPTH)` into `QTEMP/FILEKEY`.
5. Calls the SQL procedure `SYNCTBLPRC`, then reads the job log: if the procedure wrote a message
   starting with `**`, the program ends with an escape message.
6. Drops the two aliases.
7. Sends a completion message.

Any unexpected error (`CPF*`, `SQL*`, `MCH*`) is caught and sent back as an escape message:
`SYNCTBL - Unexpected error [msgid] ...`.

### 2. SYNCTBLPRC (SQL procedure)

1. **Keys**: reads the key fields from `QTEMP.FILEKEY` and builds the join condition
   `B.KEY1 = A.KEY1 AND B.KEY2 = A.KEY2 ...`. There is no limit on the number of key fields.
   If the file has no key, it writes `** Error, no key defined on table ...` to the job log and stops.
2. **Columns**: reads the other columns of the source table from the system catalog
   `QSYS.QADBIFLD` and builds a NULL-safe "is different" test per column:
   - date / time / timestamp: compared as character strings;
   - numeric types: `COALESCE(col, 0)`;
   - other types: `COALESCE(col, '')`.
3. **Start log**: one `INFO` row in `SYNC_LOG`.
4. **Detail log and unchanged count** (before any change is applied):
   - one `UPDATE` row in `SYNC_LOG` for each key that differs between source and target;
   - one `INSERT` row for each key that exists only in the source;
   - count of the identical rows.
5. **INSERT** of the rows missing in the target.
6. **UPDATE** of the rows that differ. All non-key columns are copied from the source.
7. **Summary** written to the job log and as an `INFO` row in `SYNC_LOG`.

If the INSERT or the UPDATE fails, the error is caught, an `ERROR` row is written to `SYNC_LOG`
(with the message and the SQLCODE) and the procedure continues with the next step.

**Not done on purpose: DELETE.** No statement removes rows from the target table.

---

## Log table SYNC_LOG

| Column | Type | Content |
|---|---|---|
| `LOG_ID` | INT identity | Unique ID |
| `LOG_TS` | TIMESTAMP | Date and time of the row |
| `TABLE_NOM` | CHAR(10) | Name of the synchronized table |
| `OPERATION` | CHAR(6) | `INFO`, `INSERT`, `UPDATE` or `ERROR` |
| `CLE_COMPOSITE` | VARCHAR(200) | Key value (`val1/val2/...`), `---` for `INFO`, `INSERT BATCH` / `UPDATE BATCH` for `ERROR` |
| `CHAMPS_MODIF` | VARCHAR(500) | `Inserted`, `Updated` or the information / summary text |
| `VALEURS_AVT` | VARCHAR(500) | Reserved, not used |
| `VALEURS_APR` | VARCHAR(500) | Reserved, not used |
| `MSG_ERREUR` | VARCHAR(300) | Error message (`ERROR` rows) |
| `SQLCODE_VAL` | INT | SQLCODE (`ERROR` rows), `-99999` if the error had no SQLCODE |
| `JOB_NAME` | VARCHAR(28) | Qualified name of the job that ran the synchronization |

Column names are kept in their original (French) form so that existing log tables and queries keep working.

Example query:

```sql
SELECT LOG_TS, TABLE_NOM, OPERATION, CLE_COMPOSITE, CHAMPS_MODIF, MSG_ERREUR
  FROM SYNCLOG.SYNC_LOG
 WHERE OPERATION <> 'INFO'
 ORDER BY LOG_ID DESC
 FETCH FIRST 100 ROWS ONLY;
```

---

## Usage

```
SYNCTBL TABLE(CUSTOMERS) BIBLIO_A(PRODLIB) BIBLIO_B(TESTLIB) BIBLIO_LOG(SYNCLOG)
```

Job log output:

```
SYNCTBL - Start of synchronization PRODLIB/CUSTOMERS -> TESTLIB/CUSTOMERS
INSERT . . : 15 row(s) inserted
UPDATE . . : 8 row(s) updated
UNCHANGED  : 127 row(s) unchanged
ERROR  . . : 0 failed statement(s)
SYNCTBL - Completed: results in SYNCLOG/SYNC_LOG and in the job log
```

For large tables, submit the command in batch (`SBMJOB`) and use a permanent log library.

---

## Installation

Replace `MYLIB` with the library where the tool is installed (it must be in the library list at run time).

1. **SQL procedure.** The procedure reads `QTEMP/FILEKEY` in static SQL, so this file must exist
   when the procedure is created (see the `%EXEC` directive at the top of the source):

   ```
   DSPFD FILE(*LIBL/QSQLSRC) TYPE(*ACCPTH) OUTPUT(*OUTFILE) OUTFILE(QTEMP/FILEKEY)
   RUNSQLSTM SRCFILE(MYLIB/QSQLPRC) SRCMBR(SYNCTBLPRC) COMMIT(*NONE) NAMING(*SQL) DFTRDBCOL(MYLIB)
   ```

2. **CL program.**

   ```
   CRTBNDCL PGM(MYLIB/SYNCTBLC) SRCFILE(MYLIB/QCLSRC) SRCMBR(SYNCTBLC)
   ```

3. **Command.**

   ```
   CRTCMD CMD(MYLIB/SYNCTBL) PGM(MYLIB/SYNCTBLC) SRCFILE(MYLIB/QCMDSRC) SRCMBR(SYNCTBL)
   ```

---

## Requirements and limits

- The table must have a key (primary key, unique key or keyed DDS physical file).
  The key fields are taken from the **source** file.
- Source and target must have the same column names. Columns that exist only in the target
  keep their current values on update and get their default on insert.
- **Rows present only in the target are never deleted** (see above).
- Rows are matched only on the key: if a key value is changed in the source, the old key stays
  in the target and the new one is inserted.
- The comparison treats `NULL` as `0` (numeric) or `''` (other types): a change from `NULL` to `0` / blank
  is not detected.
- Not supported: LOB columns (they cannot be compared with `<>`), and identity columns defined as
  `GENERATED ALWAYS` in the target (they cannot be inserted or updated).
- INSERT and UPDATE are each run as a single set-based statement without commitment control:
  if one of them fails, the rows already processed by that statement are not rolled back.
- The '`**`' error check in `SYNCTBLC` reads the last message of the job log (`QSYS2.JOBLOG_INFO`, logged commands excluded); keep this in mind
  if you change the messages sent by `SYNCTBLPRC`.
