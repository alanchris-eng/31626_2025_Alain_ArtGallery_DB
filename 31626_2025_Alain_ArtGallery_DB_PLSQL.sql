/*
============================================================
 Project      : Digital Art Gallery & Auction Bidding Platform
 Database     : Alain_ArtGallery_DB
 Student ID   : 31626/2025
 Student Name : Ndayishimiye Alain Christian
 Course       : DPR400210 - Database Programming (Capstone)
 Phase        : VI (PL/SQL Programming)

 Contents:
   1. Standalone FUNCTION  - fn_get_auction_winner_amount
   2. Standalone PROCEDURE - proc_verify_artist
   3. Package PKG_AUCTION
        - schedule_auction   (parameterized procedure)
        - place_bid          (cursor + custom exception + business rule)
        - close_auction      (procedure, generates provenance record)
        - process_payment    (procedure with exception handling)
        - print_active_auctions_report (explicit cursor loop)
        - get_artist_total_sales (function)
============================================================
*/

SET SERVEROUTPUT ON;

-- ============================================================
-- 1. STANDALONE FUNCTION
-- ============================================================
CREATE OR REPLACE FUNCTION fn_get_auction_winner_amount (
    p_auction_id IN AUCTION.AuctionID%TYPE
) RETURN NUMBER
IS
    v_amount NUMBER(12,2);
BEGIN
    SELECT CurrentHighestBid INTO v_amount
    FROM AUCTION
    WHERE AuctionID = p_auction_id;

    RETURN v_amount;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Error in fn_get_auction_winner_amount: ' || SQLERRM);
        RETURN NULL;
END fn_get_auction_winner_amount;
/


-- ============================================================
-- 2. STANDALONE PROCEDURE
-- ============================================================
CREATE OR REPLACE PROCEDURE proc_verify_artist (
    p_artist_id IN ARTIST.ArtistID%TYPE
) IS
    v_exists NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_exists FROM ARTIST WHERE ArtistID = p_artist_id;

    IF v_exists = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Artist ID ' || p_artist_id || ' does not exist.');
    END IF;

    UPDATE ARTIST
    SET VerifiedStatus = 'Y'
    WHERE ArtistID = p_artist_id;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Artist ' || p_artist_id || ' is now verified.');

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error in proc_verify_artist: ' || SQLERRM);
        RAISE;
END proc_verify_artist;
/


-- ============================================================
-- 3. PACKAGE: PKG_AUCTION
-- ============================================================
CREATE OR REPLACE PACKAGE PKG_AUCTION AS

    e_bid_too_low EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_bid_too_low, -20010);

    PROCEDURE schedule_auction (
        p_artwork_id   IN AUCTION.ArtworkID%TYPE,
        p_start_time   IN AUCTION.StartTime%TYPE,
        p_end_time     IN AUCTION.EndTime%TYPE,
        p_reserve      IN AUCTION.ReservePrice%TYPE,
        p_auction_id   OUT AUCTION.AuctionID%TYPE
    );

    PROCEDURE place_bid (
        p_auction_id IN BID.AuctionID%TYPE,
        p_bidder_id  IN BID.BidderID%TYPE,
        p_amount     IN BID.BidAmount%TYPE
    );

    PROCEDURE close_auction (
        p_auction_id IN AUCTION.AuctionID%TYPE
    );

    PROCEDURE process_payment (
        p_auction_id IN PAYMENT.AuctionID%TYPE,
        p_amount     IN PAYMENT.Amount%TYPE,
        p_method     IN PAYMENT.PaymentMethod%TYPE
    );

    PROCEDURE print_active_auctions_report;

    FUNCTION get_artist_total_sales (
        p_artist_id IN ARTIST.ArtistID%TYPE
    ) RETURN NUMBER;

END PKG_AUCTION;
/


CREATE OR REPLACE PACKAGE BODY PKG_AUCTION AS

    -- --------------------------------------------------------
    -- schedule_auction: creates a new auction for an artwork
    -- --------------------------------------------------------
    PROCEDURE schedule_auction (
        p_artwork_id   IN AUCTION.ArtworkID%TYPE,
        p_start_time   IN AUCTION.StartTime%TYPE,
        p_end_time     IN AUCTION.EndTime%TYPE,
        p_reserve      IN AUCTION.ReservePrice%TYPE,
        p_auction_id   OUT AUCTION.AuctionID%TYPE
    ) IS
    BEGIN
        INSERT INTO AUCTION (ArtworkID, StartTime, EndTime, ReservePrice, CurrentHighestBid, Status)
        VALUES (p_artwork_id, p_start_time, p_end_time, p_reserve, 0, 'Scheduled')
        RETURNING AuctionID INTO p_auction_id;

        UPDATE ARTWORK SET Status = 'InAuction' WHERE ArtworkID = p_artwork_id;

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Auction #' || p_auction_id || ' scheduled for Artwork ' || p_artwork_id);

    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Error in schedule_auction: ' || SQLERRM);
            RAISE;
    END schedule_auction;


    -- --------------------------------------------------------
    -- place_bid: validates and records a bid.
    -- Uses a CURSOR to check the auction's current state before
    -- accepting the bid, and raises a custom exception if the
    -- bid does not beat the current highest bid.
    -- --------------------------------------------------------
    PROCEDURE place_bid (
        p_auction_id IN BID.AuctionID%TYPE,
        p_bidder_id  IN BID.BidderID%TYPE,
        p_amount     IN BID.BidAmount%TYPE
    ) IS
        CURSOR c_auction IS
            SELECT CurrentHighestBid, ReservePrice, Status
            FROM AUCTION
            WHERE AuctionID = p_auction_id
            FOR UPDATE;

        v_current_bid  AUCTION.CurrentHighestBid%TYPE;
        v_reserve      AUCTION.ReservePrice%TYPE;
        v_status       AUCTION.Status%TYPE;
    BEGIN
        OPEN c_auction;
        FETCH c_auction INTO v_current_bid, v_reserve, v_status;

        IF c_auction%NOTFOUND THEN
            CLOSE c_auction;
            RAISE_APPLICATION_ERROR(-20011, 'Auction ' || p_auction_id || ' not found.');
        END IF;

        IF v_status NOT IN ('Scheduled','Live') THEN
            CLOSE c_auction;
            RAISE_APPLICATION_ERROR(-20012, 'Auction ' || p_auction_id || ' is not open for bidding (status: ' || v_status || ').');
        END IF;

        IF p_amount <= v_current_bid OR p_amount < v_reserve THEN
            CLOSE c_auction;
            RAISE_APPLICATION_ERROR(-20010,
                'Bid too low. Must exceed current highest bid (' || v_current_bid ||
                ') and meet reserve price (' || v_reserve || ').');
        END IF;

        -- Bid accepted: record it and update the auction
        INSERT INTO BID (AuctionID, BidderID, BidAmount, BidTime)
        VALUES (p_auction_id, p_bidder_id, p_amount, SYSTIMESTAMP);

        UPDATE AUCTION
        SET CurrentHighestBid = p_amount,
            WinningBidderID = p_bidder_id,
            Status = 'Live'
        WHERE AuctionID = p_auction_id;

        CLOSE c_auction;
        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Bid of ' || p_amount || ' accepted for Auction ' || p_auction_id ||
                              ' by Bidder ' || p_bidder_id);

    EXCEPTION
        WHEN e_bid_too_low THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Bid rejected: ' || SQLERRM);
            RAISE;
        WHEN OTHERS THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Error in place_bid: ' || SQLERRM);
            RAISE;
    END place_bid;


    -- --------------------------------------------------------
    -- close_auction: closes bidding, marks artwork Sold, and
    -- automatically creates a provenance record for the winner.
    -- --------------------------------------------------------
    PROCEDURE close_auction (
        p_auction_id IN AUCTION.AuctionID%TYPE
    ) IS
        v_artwork_id     ARTWORK.ArtworkID%TYPE;
        v_winner_id      AUCTION.WinningBidderID%TYPE;
        v_winner_name    BIDDER.Name%TYPE;
        v_cert_number    VARCHAR2(50);
    BEGIN
        SELECT ArtworkID, WinningBidderID
        INTO v_artwork_id, v_winner_id
        FROM AUCTION
        WHERE AuctionID = p_auction_id;

        UPDATE AUCTION SET Status = 'Closed' WHERE AuctionID = p_auction_id;

        IF v_winner_id IS NOT NULL THEN
            UPDATE ARTWORK SET Status = 'Sold' WHERE ArtworkID = v_artwork_id;

            SELECT Name INTO v_winner_name FROM BIDDER WHERE BidderID = v_winner_id;

            v_cert_number := 'CERT-' || p_auction_id || '-' || TO_CHAR(SYSDATE, 'YYYYMMDD');

            INSERT INTO PROVENANCE_RECORD (ArtworkID, OwnerName, TransferDate, CertificateNumber)
            VALUES (v_artwork_id, v_winner_name, SYSDATE, v_cert_number);

            DBMS_OUTPUT.PUT_LINE('Auction ' || p_auction_id || ' closed. Winner: ' || v_winner_name ||
                                  '. Certificate: ' || v_cert_number);
        ELSE
            UPDATE ARTWORK SET Status = 'Available' WHERE ArtworkID = v_artwork_id;
            DBMS_OUTPUT.PUT_LINE('Auction ' || p_auction_id || ' closed with no bids. Artwork relisted as Available.');
        END IF;

        COMMIT;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Auction ' || p_auction_id || ' not found.');
            RAISE;
        WHEN OTHERS THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Error in close_auction: ' || SQLERRM);
            RAISE;
    END close_auction;


    -- --------------------------------------------------------
    -- process_payment
    -- --------------------------------------------------------
    PROCEDURE process_payment (
        p_auction_id IN PAYMENT.AuctionID%TYPE,
        p_amount     IN PAYMENT.Amount%TYPE,
        p_method     IN PAYMENT.PaymentMethod%TYPE
    ) IS
        v_status    AUCTION.Status%TYPE;
        v_winner_id AUCTION.WinningBidderID%TYPE;
    BEGIN
        SELECT Status, WinningBidderID INTO v_status, v_winner_id
        FROM AUCTION WHERE AuctionID = p_auction_id;

        IF v_status != 'Closed' THEN
            RAISE_APPLICATION_ERROR(-20013, 'Cannot pay for an auction that is not Closed (current status: ' || v_status || ').');
        END IF;

        IF v_winner_id IS NULL THEN
            RAISE_APPLICATION_ERROR(-20014, 'Auction ' || p_auction_id || ' has no winning bidder to bill.');
        END IF;

        INSERT INTO PAYMENT (AuctionID, BidderID, Amount, PaymentDate, PaymentMethod)
        VALUES (p_auction_id, v_winner_id, p_amount, SYSDATE, p_method);

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Payment of ' || p_amount || ' recorded for Auction ' || p_auction_id);

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Auction ' || p_auction_id || ' does not exist.');
            RAISE;
        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Auction ' || p_auction_id || ' already has a payment recorded.');
            RAISE;
        WHEN OTHERS THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Error in process_payment: ' || SQLERRM);
            RAISE;
    END process_payment;


    -- --------------------------------------------------------
    -- print_active_auctions_report: explicit cursor loop
    -- --------------------------------------------------------
    PROCEDURE print_active_auctions_report IS
        CURSOR c_active IS
            SELECT a.AuctionID, w.Title, a.CurrentHighestBid, a.Status
            FROM AUCTION a
            JOIN ARTWORK w ON w.ArtworkID = a.ArtworkID
            WHERE a.Status IN ('Scheduled','Live');

        v_count NUMBER := 0;
    BEGIN
        DBMS_OUTPUT.PUT_LINE('--- ACTIVE AUCTIONS REPORT ---');
        FOR rec IN c_active LOOP
            DBMS_OUTPUT.PUT_LINE('Auction #' || rec.AuctionID || ' - "' || rec.Title ||
                                  '" - Current bid: ' || rec.CurrentHighestBid || ' - Status: ' || rec.Status);
            v_count := v_count + 1;
        END LOOP;

        IF v_count = 0 THEN
            DBMS_OUTPUT.PUT_LINE('No active auctions at this time.');
        END IF;
    END print_active_auctions_report;


    -- --------------------------------------------------------
    -- get_artist_total_sales
    -- --------------------------------------------------------
    FUNCTION get_artist_total_sales (
        p_artist_id IN ARTIST.ArtistID%TYPE
    ) RETURN NUMBER IS
        v_total NUMBER(12,2);
    BEGIN
        SELECT NVL(SUM(p.Amount), 0)
        INTO v_total
        FROM PAYMENT p
        JOIN AUCTION a ON a.AuctionID = p.AuctionID
        JOIN ARTWORK w ON w.ArtworkID = a.ArtworkID
        WHERE w.ArtistID = p_artist_id;

        RETURN v_total;
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('Error in get_artist_total_sales: ' || SQLERRM);
            RETURN NULL;
    END get_artist_total_sales;

END PKG_AUCTION;
/


-- ============================================================
-- DEMO / TEST BLOCK
-- ============================================================
DECLARE
    v_auction_id AUCTION.AuctionID%TYPE;
BEGIN
    -- Schedule an auction for Artwork 1, running for the next hour
    PKG_AUCTION.schedule_auction(1, SYSTIMESTAMP, SYSTIMESTAMP + INTERVAL '1' HOUR, 400000, v_auction_id);

    -- Place bids (Bidder 1 and Bidder 2, IDs from sample data)
    PKG_AUCTION.place_bid(v_auction_id, 1, 450000);
    PKG_AUCTION.place_bid(v_auction_id, 2, 500000);

    -- Close and pay
    PKG_AUCTION.close_auction(v_auction_id);
    PKG_AUCTION.process_payment(v_auction_id, fn_get_auction_winner_amount(v_auction_id), 'Card');

    -- Reports
    PKG_AUCTION.print_active_auctions_report;
    DBMS_OUTPUT.PUT_LINE('Artist 1 total sales: ' || PKG_AUCTION.get_artist_total_sales(1));
END;
/
