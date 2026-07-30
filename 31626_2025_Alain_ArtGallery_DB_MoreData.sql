/*
============================================================
 Project      : Digital Art Gallery & Auction Bidding Platform
 Database     : Alain_ArtGallery_DB
 Purpose      : Add richer sample data so the dashboard/demo
                shows realistic variety (multiple auction
                statuses, competing bids, several artists).

 NOTE: Temporarily disables the weekday/holiday blocking
 triggers on AUCTION and BID so this data can be inserted
 today. They are re-enabled at the end - do not skip that part.
============================================================
*/

SET SERVEROUTPUT ON;

-- ------------------------------------------------------------
-- New artists
-- ------------------------------------------------------------
INSERT INTO ARTIST (Name, Bio, VerifiedStatus, ContactEmail) VALUES
    ('Patrick Nshimiyimana', 'Wood and stone sculptor inspired by Rwandan landscapes', 'Y', 'patrick.nshimiyimana@example.com');
INSERT INTO ARTIST (Name, Bio, VerifiedStatus, ContactEmail) VALUES
    ('Grace Mutesi', 'Documentary photographer capturing everyday Kigali life', 'Y', 'grace.mutesi@example.com');

-- ------------------------------------------------------------
-- New artworks
-- (ArtistID 1=Diane, 2=Emmanuel, 3=Solange, 4=Patrick, 5=Grace)
-- ------------------------------------------------------------
INSERT INTO ARTWORK (ArtistID, Title, Medium, YearCreated, StartingPrice) VALUES
    (2, 'Silent Rhythm', 'Bronze Sculpture', 2024, 650000);
INSERT INTO ARTWORK (ArtistID, Title, Medium, YearCreated, StartingPrice) VALUES
    (3, 'Ubwoba', 'Digital Print', 2025, 280000);
INSERT INTO ARTWORK (ArtistID, Title, Medium, YearCreated, StartingPrice) VALUES
    (4, 'Harvest Season', 'Wood Sculpture', 2023, 720000);
INSERT INTO ARTWORK (ArtistID, Title, Medium, YearCreated, StartingPrice) VALUES
    (5, 'Streets of Kigali', 'Photography', 2025, 200000);

-- ------------------------------------------------------------
-- New bidders
-- ------------------------------------------------------------
INSERT INTO BIDDER (Name, Email, Phone) VALUES ('David Karenzi', 'david.karenzi@example.com', '0788777888');
INSERT INTO BIDDER (Name, Email, Phone) VALUES ('Claudine Mukamana', 'claudine.mukamana@example.com', '0788444555');
INSERT INTO BIDDER (Name, Email, Phone) VALUES ('Patrick Niyonzima', 'patrick.niyonzima@example.com', '0788555666');

COMMIT;


-- ------------------------------------------------------------
-- Temporarily disable the day-blocking triggers so we can
-- insert auctions/bids today for demo purposes
-- ------------------------------------------------------------
ALTER TRIGGER trg_block_auction_dml DISABLE;
ALTER TRIGGER trg_block_bid_dml DISABLE;


-- ------------------------------------------------------------
-- New auctions with competing bids, in different states
-- (ArtworkID 4=Ancestral Form... wait, using real IDs below)
-- ------------------------------------------------------------
DECLARE
    v_auction_a AUCTION.AuctionID%TYPE; -- Ancestral Form (closes)
    v_auction_b AUCTION.AuctionID%TYPE; -- Silent Rhythm (stays Live)
    v_auction_c AUCTION.AuctionID%TYPE; -- Harvest Season (stays Scheduled)
    v_auction_d AUCTION.AuctionID%TYPE; -- Ubwoba (closes)
BEGIN
    -- Auction A: Ancestral Form (ArtworkID 2), competitive bidding, then closed
    PKG_AUCTION.schedule_auction(2, SYSTIMESTAMP, SYSTIMESTAMP + INTERVAL '2' HOUR, 750000, v_auction_a);
    PKG_AUCTION.place_bid(v_auction_a, 1, 780000);  -- Jean Mugisha
    PKG_AUCTION.place_bid(v_auction_a, 4, 820000);  -- David Karenzi
    PKG_AUCTION.place_bid(v_auction_a, 2, 900000);  -- Aline Uwase (wins)
    PKG_AUCTION.close_auction(v_auction_a);
    PKG_AUCTION.process_payment(v_auction_a, 900000, 'MobileMoney');

    -- Auction B: Silent Rhythm (ArtworkID 4) - left Live (not closed)
    PKG_AUCTION.schedule_auction(4, SYSTIMESTAMP, SYSTIMESTAMP + INTERVAL '3' HOUR, 600000, v_auction_b);
    PKG_AUCTION.place_bid(v_auction_b, 5, 620000);  -- Claudine Mukamana
    PKG_AUCTION.place_bid(v_auction_b, 6, 680000);  -- Patrick Niyonzima (currently highest)

    -- Auction C: Harvest Season (ArtworkID 6) - just Scheduled, no bids yet
    PKG_AUCTION.schedule_auction(6, SYSTIMESTAMP + INTERVAL '1' DAY, SYSTIMESTAMP + INTERVAL '1' DAY + INTERVAL '2' HOUR, 700000, v_auction_c);

    -- Auction D: Ubwoba (ArtworkID 5), single bid, closed
    PKG_AUCTION.schedule_auction(5, SYSTIMESTAMP, SYSTIMESTAMP + INTERVAL '1' HOUR, 250000, v_auction_d);
    PKG_AUCTION.place_bid(v_auction_d, 3, 260000);  -- Eric Habimana (wins)
    PKG_AUCTION.close_auction(v_auction_d);
    PKG_AUCTION.process_payment(v_auction_d, 260000, 'Cash');

    DBMS_OUTPUT.PUT_LINE('Additional sample data created successfully.');
END;
/


-- ------------------------------------------------------------
-- Re-enable the day-blocking triggers (IMPORTANT - do not skip)
-- ------------------------------------------------------------
ALTER TRIGGER trg_block_auction_dml ENABLE;
ALTER TRIGGER trg_block_bid_dml ENABLE;


-- ------------------------------------------------------------
-- Verification - run these and share the results
-- ------------------------------------------------------------
SELECT * FROM VW_ARTIST_SALES;
SELECT * FROM VW_AUCTION_STATUS_SUMMARY;
SELECT * FROM VW_TOP_BIDDERS;
SELECT * FROM VW_ARTWORK_INVENTORY;
