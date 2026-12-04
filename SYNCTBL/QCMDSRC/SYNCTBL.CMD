     /*%CSTD===========================================================*      */
     /** Application. : EXPLOIT    Exploitation                        *      */
     /** Composant. . : SYNCTBL                       Type: CMD        *      */
     /**===============================================================*      */
     /** Sous-système :                                                *      */
     /** Fonction . . : Table synchronization (insert / update only)   *      */
     /** Sous-fonction:                                                *      */
     /**%S=============================================================*      */
     /** Description:                                                  *      */
     /**  Synchronizes a table from a source library to a target       *      */
     /**  library: new rows are inserted, changed rows are updated.    *      */
     /**  By design, rows are never deleted from the target table.     *      */
     /**  Processing program: SYNCTBLC                                 *      */
     /**%E=============================================================*      */
     /** AUTEUR:    CSEPCHAT   20/04/2026                              *      */
     /** MODIFS: ** CSEPCHAT   04/12/2026                              *      */
     /**           Code review, English translation                    *      */
     /*%ECSTD==========================================================*      */
   /*================================================================*/
   /* COMPILER ATTRIBUTES:                                           */
   /* %ATTR PGM(SYNCTBLC)                                            */
   /*================================================================*/
             CMD        PROMPT('Synchronize two tables')

             /* Table (file) to synchronize */
             PARM       KWD(TABLE) TYPE(*NAME) LEN(10) MIN(1) +
                          PROMPT('Table')

             /* Source library (A) */
             PARM       KWD(BIBLIO_A) TYPE(*NAME) LEN(10) MIN(1) +
                          PROMPT('Source library')

             /* Target library (B) */
             PARM       KWD(BIBLIO_B) TYPE(*NAME) LEN(10) MIN(1) +
                          PROMPT('Target library')

             /* Library of the log table SYNC_LOG */
             PARM       KWD(BIBLIO_LOG) TYPE(*NAME) LEN(10) DFT(QTEMP) +
                          MIN(0) PROMPT('Log table library')
