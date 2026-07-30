# Digital Art Gallery & Auction Bidding Platform

**Course:** DPR400210 — Database Programming | Final Examination (Capstone Project)
**Student:** Ndayishimiye Alain Christian
**Student ID:** 31626/2025
**Database:** Oracle Database Free (schema: `Alain_ArtGallery_DB`, naming convention `31626_2025_Alain_ArtGallery_DB`)
**Academic Year:** 2025–2026

---

## 1. Problem Statement

Rwanda's growing base of visual artists has no trustworthy, verifiable platform to catalog their work, run competitive timed auctions, and prove ownership after a sale. Most art transactions today happen informally — with no audit trail, no certificate of provenance, and no transparent price discovery.

This project implements a relational database system — enforced by real business rules — to solve this: verified artist profiles, timed competitive auctions, automatic provenance certification on sale, and a fully audited transaction trail.

**Target Users:**
- **Verified Artists** — catalogue original work and track sales
- **Collectors / Bidders** — compete in timed auctions for authenticated pieces
- **Gallery Administrators** — manage auctions, artist verification, and records

See `docs/ProblemStatement.pptx` for the full Phase I submission.

---

## 2. System Design

### Entities

| Table | Purpose |
|---|---|
| `ARTIST` | Artist profiles, verification status |
| `BIDDER` | Registered collectors/bidders |
| `ARTWORK` | Catalogued pieces, linked to an artist |
| `AUCTION` | Timed bidding cycles for an artwork |
| `BID` | Individual bids placed on an auction |
| `PAYMENT` | Payment record for a closed, won auction |
| `PROVENANCE_RECORD` | Ownership certificate generated on sale |
| `PUBLIC_HOLIDAY` | Reference table for the business-rule trigger |
| `AUDIT_LOG` | Trigger-populated record of table changes |

Schema is normalized to 3NF — see `docs/ERDiagram.svg` for the full entity-relationship diagram with primary/foreign keys and cardinalities, and `docs/BusinessProcess.svg` for the Phase II business process model (BPMN-style, swimlanes by actor).

### Business Rule

INSERT, UPDATE, and DELETE on `AUCTION` and `BID` are blocked on weekdays (Monday–Friday) and on dates listed in `PUBLIC_HOLIDAY`, enforced by `fn_is_restricted_day()` and two `BEFORE` triggers.

---

## 3. Repository Structure

```
31626_2025_Alain_ArtGallery_DB/
├── README.md
├── sql/
│   ├── 31626_2025_Alain_ArtGallery_DB_Schema.sql       -- Phase IV + V: user, tables, constraints, sample data
│   ├── 31626_2025_Alain_ArtGallery_DB_PLSQL.sql        -- Phase VI: functions, procedure, PKG_AUCTION package
│   ├── 31626_2025_Alain_ArtGallery_DB_Triggers.sql     -- Phase VII: business rule, audit, security triggers
│   ├── 31626_2025_Alain_ArtGallery_DB_Views.sql        -- Innovation: analytics views powering the dashboard
│   └── 31626_2025_Alain_ArtGallery_DB_MoreData.sql     -- Additional realistic sample data
├── web/
│   ├── 31626_2025_Alain_ArtGallery_DB_Dashboard.html   -- Analytics dashboard (charts, CSV refresh)
│   ├── 31626_2025_Alain_ArtGallery_Website.html        -- Public gallery site (browse, bid, sign-in)
│   └── 31626_2025_Alain_ArtGallery_Admin.html          -- Admin console (accept bids, schedule, verify, audit)
├── docs/
│   ├── 31626_2025_Alain_ArtGallery_DB_ProblemStatement.pptx        -- Phase I
│   ├── 31626_2025_Alain_ArtGallery_DB_BusinessProcess.svg          -- Phase II diagram
│   ├── 31626_2025_Alain_ArtGallery_DB_BusinessProcessExplanation.docx -- Phase II one-page explanation
│   ├── 31626_2025_Alain_ArtGallery_DB_ERDiagram.svg                -- Phase III (coming next)
│   ├── 31626_2025_Alain_ArtGallery_DB_FinalPresentation.pptx       -- Phase VIII (coming next)
│   └── screenshots/               -- Execution screenshots (add your own before submitting)
└── report/
    └── 31626_2025_Alain_ArtGallery_DB_FinalReport.docx  -- Full written report (coming next)
```

---

## 4. PL/SQL Programming (Phase VI)

**Package `PKG_AUCTION`:**
| Member | Type | Purpose |
|---|---|---|
| `place_bid` | Procedure | Validates a bid via cursor, rejects if it doesn't beat the current highest bid and reserve; raises custom exception `e_insufficient_stock`-equivalent (`e_bid_too_low`, ORA-20010) |
| `schedule_auction` | Procedure | Creates a new auction for an artwork |
| `close_auction` | Procedure | Closes bidding, marks artwork Sold, auto-generates a `PROVENANCE_RECORD` |
| `process_payment` | Procedure | Records payment for a closed, won auction |
| `print_active_auctions_report` | Procedure | Explicit cursor loop reporting live/scheduled auctions |
| `get_artist_total_sales` | Function | Aggregate sales total for an artist |

Standalone: `fn_get_auction_winner_amount` (function), `proc_verify_artist` (procedure).

All use exception handling with `ROLLBACK` on error and explicit `COMMIT` on success (transaction control).

---

## 5. Triggers & Auditing (Phase VII)

| Trigger | Type | Purpose |
|---|---|---|
| `trg_block_auction_dml` | Simple | Enforces the weekday/holiday business rule on `AUCTION` |
| `trg_block_bid_dml` | Simple | Enforces the weekday/holiday business rule on `BID` |
| `trg_bid_audit_compound` | **Compound** | Full audit trail on `BID` using all four timing sections |
| `trg_artwork_audit` | Simple | Audit trail on `ARTWORK` changes |
| `trg_payment_no_delete` | Security | `PAYMENT` records can never be deleted (financial integrity) |

All auditing writes to `AUDIT_LOG` (table, operation, user, timestamp, details) automatically — no application code needs to remember to log anything.

---

## 6. Innovation Component (8 marks)

Three connected web tools, each documented with reasoning in-repo:

1. **Analytics Dashboard** (`web/31626_2025_Alain_ArtGallery_DB_Dashboard.html`) — charts sourced from 4 SQL views (`VW_ARTIST_SALES`, `VW_AUCTION_STATUS_SUMMARY`, `VW_TOP_BIDDERS`, `VW_ARTWORK_INVENTORY`), refreshable live via CSV export from SQL Developer.
2. **Public Gallery Website** (`web/31626_2025_Alain_ArtGallery_Website.html`) — browsable catalogue, artist profiles, sign-in, and a bidding UI that generates the real PL/SQL needed to apply actions for real.
3. **Admin Console** (`web/31626_2025_Alain_ArtGallery_Admin.html`) — accept/close auctions, schedule new ones, verify artists, add artworks, and view the audit log — every action generates the exact PL/SQL statement to run against the live database.

All three are standalone HTML files (no server required) using the browser's File System Access API for live CSV refresh.

---

## 7. How to Run This Project

1. Install Oracle Database (Free edition recommended) and SQL Developer.
2. Connect as `system`, create the schema: run the `CREATE USER` / `GRANT` block at the top of `sql/31626_2025_Alain_ArtGallery_DB_Schema.sql`.
3. Reconnect as the new schema user, run the rest of that script (tables + sample data).
4. Run `31626_2025_Alain_ArtGallery_DB_PLSQL.sql`, then `..._Triggers.sql`, then `..._Views.sql`, in that order.
5. (Optional) Run `..._MoreData.sql` for richer demo data — note it temporarily disables/re-enables the business-rule triggers, since it inserts data outside the allowed window.
6. Open any file in `web/` directly in a browser — no server needed.

---

## 8. Sample Query Explanations

```sql
-- Who is currently winning a given auction, and by how much?
SELECT a.AuctionID, aw.Title, bd.Name AS CurrentWinner, a.CurrentHighestBid
FROM AUCTION a
JOIN ARTWORK aw ON aw.ArtworkID = a.ArtworkID
JOIN BIDDER bd ON bd.BidderID = a.WinningBidderID
WHERE a.AuctionID = 1;
```
This proves `AUCTION.WinningBidderID` stays in sync automatically — it's maintained entirely by `PKG_AUCTION.place_bid`, never set directly by the application.

```sql
-- Full bid history for a specific auction, most competitive bid first
SELECT b.BidID, bd.Name AS BidderName, b.BidAmount, b.BidTime
FROM BID b
JOIN BIDDER bd ON bd.BidderID = b.BidderID
WHERE b.AuctionID = 1
ORDER BY b.BidAmount DESC;
```

---

## 9. Academic Integrity

This is individual work for DPR400210. AI tools (Claude) were used for learning support, environment troubleshooting, and code generation under my direction — all logic was reviewed and I can explain every design decision and query during the live demonstration, as required.
