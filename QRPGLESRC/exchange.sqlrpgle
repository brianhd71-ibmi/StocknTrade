      ****************************************************************
      *      ________________                                        * 
      *      |Classic        |    R.P. Classic LLC.                  *
      *      |   Software    |    4777 W. Daybreak Rim way.          *
      *      |      Solutions|    South Jordan, UT 84009             *
      *      |_______________|                                       *
      *                                                              *
      *            Program Name:  Exchange                           *
      *                                                              *
      *     Program Description:  Utility: Maintain Supplier         *
      *                           Information                        *
      *                                                              *
      *              Programmer:  Brian Lannoye                      *
      *              Date Coded:  10/31/2026                         *
      *                 Request:  Add Supplier Information for       *
      *                           InStock                            *
      * ----------------------  Modifications  --------------------- *
      *   Date     Pgmr  Req    Description                          *
      *                                                              *
      ****************************************************************
**FREE
ctl-opt dftactgrp(*no) actgrp(*caller);


// Define Files
dcl-f dExchange workstn indds(dspfInds) sfile(SFLREC: rrn);
dcl-f supplier02 disk(*ext) keyed usage(*input:*update:*output);

// Named Display Indicators Mapping (INDDS)
dcl-ds dspfInds len(99);
  exit         ind pos(03);
  save         ind pos(05);
  add          ind pos(06);
  cancel       ind pos(12);
  sflDisplay   ind pos(31);
  sflCtlDisp   ind pos(32);
  sflClear     ind pos(33);
  sflEnd       ind pos(34);
  altclr       ind pos(40);
end-ds;

// Standalone Variables
dcl-s rrn          int(5);
dcl-s nextSupplier char(4) dtaara('BRIANHD711/NEXTXCHG');
dcl-s wkSearch     char(45);

exec sql SET OPTION COMMIT = *NONE;
//--------------------------------------------------------
//          /*       Main Processing       */
//--------------------------------------------------------
today = %char(%date(): *usa);

dow not exit;
  exsr initSubfile;
  // Write the lower input/edit form, then EXFMT the upper Subfile Control
  write FOOTER;
  EXFMT SFLCTL;
  msg = '';

  if exit;
    leave;
  endif;

  // Process any action options or search requests
  if sflDisplay;
    ProcessSubfileSelections();
  endif;
  if add;
    exsr clearFormFields;
    addSupplier();
  endif;

  if srchSupplr <> *blanks;
    exsr InitSubfile;
  endif;
enddo;

*inlr = *on;
return;

// =================================================================*
// SUBROUTINE: Clear fields to make way for new record
// =================================================================*
begsr clearFormFields;
    w1SupNum = '';
    w1SupDesc = '';
    w1SupAddr = '';
    w1SupCity = '';
    w1SupState = '';
    w1SupZip = '';
    w1SupMail = '';
    w1SupPhone = '';
    w1SupCntct = '';

endsr;
// =================================================================*
// SUBROUTINE: Initialize, Clear, and Load the Subfile List
// =================================================================*
begsr InitSubfile;

  // 1. Clear the Subfile
  sflDisplay = *off;
  sflCtlDisp = *off;
  sflEnd     = *off;
  sflClear   = *on;
  write SFLCTL;

  sflClear   = *off;
  rrn        = 0;

  // 2. Query/Read from Database Table
  if srchSupplr <> *blanks;
    wkSearch = srchSupplr;
    setll wkSearch supp02;
  else;
    setll *loval supp02;
  endif;
  read supp02;

  // 3. Populate up to SFLPAG size constraints (7 items maximum)
  dow not %eof(supplier02);
    rrn += 1;
    // Map Db Table fields to display subfile grid row fields
    sflopt  = ' ';
    sflsupnum  = supnumber;
    sflsupdesc = %subst(supdesc: 1: %min(45: %len(supdesc)));

    write sflrec;
    read supp02;
  enddo;


  // 4. Reset indicators based on whether items were found
  if rrn > 0;
    sflDisplay = *on;
    sflCtlDisp = *on;
    sflEnd     = *on;
  else;
    sflCtlDisp = *on; // Keep header visible even if grid empty
  endif;

endsr;

// =================================================================*
// SUBROUTINE: Read Modified Rows to Route Actions into the Form
// =================================================================*
dcl-proc ProcessSubfileSelections;
  dcl-pi *n;
  end-pi;

  // Read next row changed by user entry
  readc SFLREC;

  dow not %eof;
    select;
      when sflopt = '1';
       clear supwin00;
       w0SupNum = sflSupNum;
       w0SupDesc = sflSupDesc;
       exec sql select supaddr, supcity, supstate, supzip, supphone, supmail, supcontact
                  into :w0SupAddr, :w0SupCity, :w0SUPState, :w0SupZip,
                       :w0SupPhone, :w0SupMail, :w0SupCntct
                  from supplier
                where supnumber = :w0SupNum;

         exfmt supwin00;

      when sflopt = '2';
        w1header = 'Edit Supplier';
        w1SupNum = sflSupNum;
        w1SupDesc = sflSupDesc;
        exec sql select supaddr, supcity, supstate, supzip, supphone, supmail, supcontact
                  into :w1SupAddr, :w1SupCity, :w1SupState, :w1SupZip,
                       :w1SupPhone, :w1SupMail, :w1SupCntct
                  from supplier
                where supnumber = :w1SupNum;

        dow not cancel and not save;
          exfmt supwin01;
        enddo;

        if save and w1SupDesc <> *blanks;
          exec sql
            update supplier
            set (supdesc, supaddr, supcity, supstate, supzip, supphone, supmail, supcontact) =
                 (:w1SupDesc, :w1SupAddr, :w1SupCity, :w1SupState, :w1SupZip,
                  :w1SupPhone, :w1SupMail, :w1SupCntct)
          where supnumber = :w1SupNum;

          if sqlstate = '02000' or %subst(sqlstate:1:2) >= '03';
            msg = 'Update for supplier ' + %trim(w1SupNum) + ' failed... SQLSTATE: ' + sqlstate;
          else;
            msg =  'Update for supplier ' + %trim(w1SupNum) + ' complete....';
          endif;
        endif;
    endsl;

    // Reset option column and update row status buffer
    sflopt = ' ';
    update SFLREC;

    readc SFLREC;
  enddo;

end-proc;

// =================================================================*
// PROCEDURE: Add item to inventory master
// =================================================================*
dcl-proc addSupplier;
    in *lock nextSupplier;
    w1SupNum = nextSupplier;
    out nextSupplier;
    w1header = 'Add Supplier';

    dow cancel = *off and  save = *off;
      exfmt supwin01;
    enddo;

    if cancel = *off and w1SupDesc <> *blanks;
      exec sql insert into supplier (supnumber, supdesc, supaddr, supcity,
                                     supstate, supzip, supphone, supmail, supcontact)
              values(:w1SupNum, :w1SupDesc, :w1SupAddr, :w1SupCity, :w1SupState, :w1SupZip,
                      :w1SupPhone, :w1SupMail, :w1SupCntct);

      if sqlstate = '00000';
        in *lock nextSupplier;
        evalr nextSupplier = %editc(%int(nextSupplier) + 1 : 'X');
        out nextSupplier;
        msg = 'New Supplier ' + %trim(w1SupDesc) + ' added....';
      else;
        msg = 'New Supplier failed to add... SQLSTATE: ' + sqlstate;
      endif;
    endif;

end-proc;

// =================================================================*
// PROCEDURE: Loads form with data for editing
// =================================================================*
dcl-proc loadFormFields;

  clear supwin01;
  w1header = 'Edit Supplier';
  exec sql select supdesc, supaddr
             into :w1SupDesc, :w1SupAddr
             from supplier
             where supnum = sflSupNum;

end-proc;

