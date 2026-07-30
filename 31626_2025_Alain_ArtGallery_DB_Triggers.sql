/*
============================================================
 Project      : Digital Art Gallery & Auction Bidding Platform
 Database     : Alain_ArtGallery_DB
 Student ID   : 31626/2025
 Student Name : Ndayishimiye Alain Christian
 Course       : DPR400210 - Database Programming (Capstone)
 Phase        : VII (Advanced Database Programming)

 Contents:
   1. FUNCTION  fn_is_restricted_day   - checks weekday/public holiday
   2. Simple trigger  - blocks DML on AUCTION during restricted days
   3. Simple trigger  - blocks DML on BID during restricted days
   4. Compound trigger - audits BID changes into AUDIT_LOG
   5. Simple trigger  - audits ARTWORK changes into AUDIT_LOG
   6. Security trigger - prevents deletion of PAYMENT records (always)
============================================================
*/

SET SERVEROUTPUT ON;

-- ============================================================
-- 1. REUSABLE FUNCTION: fn_is_restricted_day
-- ============================================================
CREATE OR REPLACE FUNCTION fn_is_restricted_day
RETURN VARCHAR2
IS
    v_day_name   VARCHAR2(10);
    v_is_holiday NUMBER;
BEGIN
    SELECT TO_CHAR(SYSDATE, 'D') INTO v_day_name FROM DUAL;

    SELECT COUNT(*) INTO v_is_holiday
    FROM PUBLIC_HOLIDAY
    WHERE HolidayDate = TRUNC(SYSDATE);

    -- Default NLS_TERRITORY: D=1 Sunday ... D=7 Saturday. Weekday = 2..6.
    IF v_day_name IN ('2','3','4','5','6') OR v_is_holiday > 0 THEN
        RETURN 'Y';
    ELSE
        RETURN 'N';
    END IF;
END fn_is_restricted_day;
/


-- ============================================================
-- 2. SIMPLE TRIGGER: block DML on AUCTION during restricted days
-- ============================================================
CREATE OR REPLACE TRIGGER trg_block_auction_dml
BEFORE INSERT OR UPDATE OR DELETE ON AUCTION
FOR EACH ROW
BEGIN
    IF fn_is_restricted_day = 'Y' THEN
        RAISE_APPLICATION_ERROR(-20020,
            'Operation blocked: AUCTION table cannot be modified on weekdays or public holidays.');
    END IF;
END trg_block_auction_dml;
/


-- ============================================================
-- 3. SIMPLE TRIGGER: block DML on BID during restricted days
-- ============================================================
CREATE OR REPLACE TRIGGER trg_block_bid_dml
BEFORE INSERT OR UPDATE OR DELETE ON BID
FOR EACH ROW
BEGIN
    IF fn_is_restricted_day = 'Y' THEN
        RAISE_APPLICATION_ERROR(-20021,
            'Operation blocked: BID table cannot be modified on weekdays or public holidays.');
    END IF;
END trg_block_bid_dml;
/


-- ============================================================
-- 4. COMPOUND TRIGGER: audits BID changes into AUDIT_LOG
-- ============================================================
CREATE OR REPLACE TRIGGER trg_bid_audit_compound
FOR INSERT OR UPDATE OR DELETE ON BID
COMPOUND TRIGGER

    TYPE t_log_rec IS RECORD (
        op    VARCHAR2(10),
        info  VARCHAR2(4000)
    );
    TYPE t_log_tab IS TABLE OF t_log_rec INDEX BY PLS_INTEGER;
    g_logs t_log_tab;

    BEFORE STATEMENT IS
    BEGIN
        g_logs.DELETE;
    END BEFORE STATEMENT;

    AFTER EACH ROW IS
        v_idx PLS_INTEGER;
    BEGIN
        v_idx := NVL(g_logs.LAST, 0) + 1;

        IF INSERTING THEN
            g_logs(v_idx).op   := 'INSERT';
            g_logs(v_idx).info := 'BidID=' || :NEW.BidID ||
                                   ' AuctionID=' || :NEW.AuctionID ||
                                   ' BidderID=' || :NEW.BidderID ||
                                   ' Amount=' || :NEW.BidAmount;
        ELSIF UPDATING THEN
            g_logs(v_idx).op   := 'UPDATE';
            g_logs(v_idx).info := 'BidID=' || :OLD.BidID ||
                                   ' OldAmount=' || :OLD.BidAmount ||
                                   ' NewAmount=' || :NEW.BidAmount;
        ELSIF DELETING THEN
            g_logs(v_idx).op   := 'DELETE';
            g_logs(v_idx).info := 'BidID=' || :OLD.BidID ||
                                   ' AuctionID=' || :OLD.AuctionID;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
    BEGIN
        FOR i IN 1 .. NVL(g_logs.LAST, 0) LOOP
            INSERT INTO AUDIT_LOG (TableName, Operation, ChangedBy, ChangeDate, Details)
            VALUES ('BID', g_logs(i).op, USER, SYSTIMESTAMP, g_logs(i).info);
        END LOOP;
        g_logs.DELETE;
    END AFTER STATEMENT;

END trg_bid_audit_compound;
/


-- ============================================================
-- 5. SIMPLE TRIGGER: audits ARTWORK changes into AUDIT_LOG
-- ============================================================
CREATE OR REPLACE TRIGGER trg_artwork_audit
AFTER INSERT OR UPDATE OR DELETE ON ARTWORK
FOR EACH ROW
DECLARE
    v_op   VARCHAR2(10);
    v_info VARCHAR2(4000);
BEGIN
    IF INSERTING THEN
        v_op := 'INSERT';
        v_info := 'ArtworkID=' || :NEW.ArtworkID || ' Title=' || :NEW.Title || ' Status=' || :NEW.Status;
    ELSIF UPDATING THEN
        v_op := 'UPDATE';
        v_info := 'ArtworkID=' || :OLD.ArtworkID ||
                  ' OldStatus=' || :OLD.Status || ' NewStatus=' || :NEW.Status;
    ELSIF DELETING THEN
        v_op := 'DELETE';
        v_info := 'ArtworkID=' || :OLD.ArtworkID || ' Title=' || :OLD.Title;
    END IF;

    INSERT INTO AUDIT_LOG (TableName, Operation, ChangedBy, ChangeDate, Details)
    VALUES ('ARTWORK', v_op, USER, SYSTIMESTAMP, v_info);
END trg_artwork_audit;
/


-- ============================================================
-- 6. SECURITY TRIGGER: PAYMENT records can never be deleted
-- ============================================================
CREATE OR REPLACE TRIGGER trg_payment_no_delete
BEFORE DELETE ON PAYMENT
FOR EACH ROW
BEGIN
    RAISE_APPLICATION_ERROR(-20030,
        'Security restriction: PAYMENT records cannot be deleted.');
END trg_payment_no_delete;
/


-- ============================================================
-- 7. TEST / DEMO
-- ============================================================

SELECT fn_is_restricted_day AS today_restricted FROM DUAL;

-- This will FAIL on a weekday/holiday (expected), succeed on a
-- non-holiday weekend:
-- INSERT INTO AUCTION (ArtworkID, StartTime, EndTime, ReservePrice)
-- VALUES (2, SYSTIMESTAMP, SYSTIMESTAMP + INTERVAL '1' HOUR, 600000);

SELECT * FROM AUDIT_LOG ORDER BY ChangeDate DESC;

/*
  Same note as before: since the exam day is a Thursday, the block
  trigger will correctly reject AUCTION/BID inserts that day - this
  IS the expected behavior. To demo a successful insert:
    ALTER TRIGGER trg_block_auction_dml DISABLE;
    -- demo insert here --
    ALTER TRIGGER trg_block_auction_dml ENABLE;
*/
