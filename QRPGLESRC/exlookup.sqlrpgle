      ****************************************************************
      *      ________________                                        *
      *      |Classic        |    Classic Consulting LLC.            * 
      *      |   Software    |    4777 W. Daybreak Rim way.          *
      *      |      Solutions|    South Jordan, UT 84009             *
      *      |_______________|                                       *
      *                                                              *
      *            Program Name:  EXLOOKUP                           *
      *                                                              *
      *     Program Description:  Lookup: Retrieve Supplier          *
      *                           for InStock App                    *
      *                                                              *
      *              Programmer:  Brian Lannoye                      *
      *              Date Coded:  11/21/2026                         *
      *                                                              *
      *                                                              *
      * ----------------------  Modifications  --------------------- *
      *                                                              *
      *   Date    Pgmr  Req     Description                          *
      ****************************************************************
**free
// Control Options
ctl-opt option(*srcstmt : *nodebugio) dftactgrp(*no) actgrp(*new);
ctl-opt cvtopt(*VARCHAR);

dcl-pr main extpgm('EXLOOKUP');
  *n       char(4);
  *n       char(45);
end-pr;

dcl-pi main;
  inExNum    char(4);
  inSupplier char(45);
end-pi;

// File Declarations
dcl-f dexclookup workstn indds(dspfInds) sfile(LKPREC:rrn);

dcl-ds dspfInds len(99);
  cancel       ind pos(12);
  sfldsp       ind pos(31);
  sflDspCtl    ind pos(32);
  sflclr       ind pos(33);
  sflEnd       ind pos(34);
end-ds;

// Standalone Variables
dcl-s rrn    zoned(4:0);

//-------------------------------------------------------
//          /*         SQL Select            */
//-------------------------------------------------------
       exec sql declare ex1 cursor
            for select supnumber, supdesc
                  from supplier
              order by supdesc
                for read only;

       exec sql declare ex2 cursor
            for select supnumber, supdesc
                  from supplier
                 where supdesc like '%' || rtrim(:srchSupplr) || '%'
              order by supdesc
                for read only;
//--------------------------------------------------------
//          /*       Main Processing       */
//--------------------------------------------------------
dow not cancel;
  initSubfile();
  exfmt LKPCTL;

  if cancel = *on;
    leave;
  endif;

  // Process any action options or search requests
  if sfldsp;
    ProcessSubfileSelections();
  endif;
enddo;

*inlr = *on;
return;

// =================================================================*
// Procedure: Initialize, Clear, and Load the Subfile List
// =================================================================*
dcl-proc InitSubfile;

  // 1. Clear the Subfile
  sfldsp = *off;
  sflDspCtl = *off;
  sflEnd     = *off;
  sflclr   = *on;
  write LKPCTL;

  sflclr = *off;
  rrn = 0;

  // 2. Query/Read from Database Table
  if srchSupplr <> *blanks;
    exec sql close ex2;
    exec sql open ex2;
    exec sql fetch ex2 into :lkpSupNum, :lkpSupDesc;
    dow SQLSTATE <> '02000' and %subst(SQLSTATE:1:2) < '03';
      lkpopt = ' ';
      rrn += 1;

      write LKPREC;
      exec sql fetch stk2 into :lkpSupNum, :lkpSupDesc;
    enddo;
    exec sql close ex2;
  else;
    exec sql close ex1;
    exec sql open ex1;
    exec sql fetch ex1 into :lkpSupNum, :lkpSupDesc;
    dow SQLSTATE <> '02000' and %subst(SQLSTATE:1:2) < '03';
      lkpopt = ' ';
      rrn += 1;

      write LKPREC;
      exec sql fetch ex1 into :lkpSupNum, :lkpSupDesc;
    enddo;
    exec sql close ex1;
  endif;

  // 4. Reset indicators based on whether items were found
  if rrn > 0;
    sfldsp = *on;
    sflDspCtl = *on;
    sflEnd     = *on;
  else;
    sflDspCtl = *on; // Keep header visible even if grid empty
  endif;

end-proc;

// =================================================================*
// PROCEDURE: Read Modified Rows to Route Actions into the Form
// =================================================================*
dcl-proc ProcessSubfileSelections;
  dcl-pi *n;
  end-pi;

  // Read next row changed by user entry
  readc LKPREC;

  dow not %eof;
    select;
      when lkpopt = '1';
        inExNum = lkpSupNum;
        inSupplier = lkpSupDesc;
        cancel = *on;
    endsl;
    // Reset option column and update row status buffer
    lkpopt = ' ';
    update LKPREC;

    readc LKPREC;
  enddo;

end-proc;

