# Stock'n Trade — Enterprise IBM i POS & Inventory System

An end-to-end Point-of-Sale and Inventory Management application engineered natively for IBM i using **100% Free-Format RPGLE**, **Embedded SQL (SQLRPGLE)**, and **DDS Display/Printer Files**.

## 📸 Application Showcase
*(Tip: Rename your uploaded screenshots in your repo to descriptive names like `main-menu.png`, `inventory-grid.png`, and `pos-checkout.png` and link them right here so recruiters see the green-screen UI immediately.)*

## 🏗️ Technical & Architectural Highlights
* **Modern RPG Development:** Built entirely in Free-Format RPGLE and SQLRPGLE with modular subprogram architecture and embedded SQL cursors—avoiding legacy fixed-format syntax.
* **Concurrency & Record Locking:** Implements explicit file lock management (`UNLOCK`) across `F3` and `F12` exit routines to safely support multi-user terminal sessions without deadlocks.
* **Defensive Input Validation:** Features interactive modal subfile lookups (`0000` trigger) and graceful error interception that redirects invalid foreign-key entries into selection windows rather than throwing hard program halts.
* **Parameterized Batch & Interactive Reporting:** Separates UI prompt logic (`OSALESRPT`) from core report generation (`SALESRPT`), supporting dynamic runtime `PARM` filtering by transaction ID, summary/detail scope, or date range.
* **Atomic ID Generation:** Uses IBM i Data Areas (`*DTAARA`) to manage sequential, thread-safe primary keys across items, categories, origins, and sales headers/details.

## 📂 Repository Structure
* `SQL/` — DDL scripts defining master inventory, lookup, and transaction header/detail tables.
* `QDDSSRC/` — Display files (`*DSPF`) with subfile grids and modal popups, plus externally described printer files (`*PRTF`).
* `QRPGLESRC/` — Core business logic for inventory maintenance, POS checkout, lookup helpers, and report generators.
* `Test Plan/` — Quality assurance test cases verifying transaction math, voiding, and lock releases.

## ⚙️ Quick Deployment Guide
1. **Provision Data Areas:** Create and seed character data areas (`CRTDTAARA`) in your target library for item, category, origin, and transaction numbering, then update library references in the RPG source members.
2. **Build Database Schema:** Execute the DDL scripts inside the `SQL/` directory to generate the physical tables.
3. **Compile Objects:** Compile all display and printer files using `CRTDSPF` and `CRTPRTF`, followed by compiling the SQLRPGLE modules via `CRTSQLRPGI` and standard RPGLE menus via `CRTPGM`.
4. **Seed Reference Tables:** Run the category, origin, and supplier maintenance programs (`F6` to add) before launching the main inventory dashboard or POS terminal.

*(Keep your existing **User Operations Manual** and **CLI Parameter Examples** sections below this fold as reference documentation!)*
