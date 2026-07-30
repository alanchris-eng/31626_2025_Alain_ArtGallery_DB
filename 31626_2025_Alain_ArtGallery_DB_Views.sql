/*
============================================================
 Project      : Digital Art Gallery & Auction Bidding Platform
 Database     : Alain_ArtGallery_DB
 Student ID   : 31626/2025
 Student Name : Ndayishimiye Alain Christian
 Course       : DPR400210 - Database Programming (Capstone)
 Component    : Innovation - Analytics Views (powers the dashboard)
============================================================
*/

-- ------------------------------------------------------------
-- VW_ARTIST_SALES: total revenue generated per artist
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW VW_ARTIST_SALES AS
SELECT
    ar.ArtistID,
    ar.Name AS ArtistName,
    COUNT(DISTINCT w.ArtworkID) AS ArtworksSold,
    NVL(SUM(p.Amount), 0) AS TotalSales
FROM ARTIST ar
LEFT JOIN ARTWORK w ON w.ArtistID = ar.ArtistID AND w.Status = 'Sold'
LEFT JOIN AUCTION a ON a.ArtworkID = w.ArtworkID AND a.Status = 'Closed'
LEFT JOIN PAYMENT p ON p.AuctionID = a.AuctionID
GROUP BY ar.ArtistID, ar.Name;

-- ------------------------------------------------------------
-- VW_AUCTION_STATUS_SUMMARY: count of auctions by status
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW VW_AUCTION_STATUS_SUMMARY AS
SELECT
    Status,
    COUNT(*) AS AuctionCount
FROM AUCTION
GROUP BY Status;

-- ------------------------------------------------------------
-- VW_TOP_BIDDERS: most active bidders by total bid value
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW VW_TOP_BIDDERS AS
SELECT
    b.BidderID,
    bd.Name AS BidderName,
    COUNT(*) AS TotalBids,
    SUM(b.BidAmount) AS TotalBidValue,
    MAX(b.BidAmount) AS HighestSingleBid
FROM BID b
JOIN BIDDER bd ON bd.BidderID = b.BidderID
GROUP BY b.BidderID, bd.Name
ORDER BY TotalBidValue DESC;

-- ------------------------------------------------------------
-- VW_ARTWORK_INVENTORY: current status breakdown of artworks
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW VW_ARTWORK_INVENTORY AS
SELECT
    Status,
    COUNT(*) AS ArtworkCount,
    ROUND(AVG(StartingPrice), 2) AS AvgStartingPrice
FROM ARTWORK
GROUP BY Status;

-- Quick check
SELECT * FROM VW_ARTIST_SALES;
SELECT * FROM VW_AUCTION_STATUS_SUMMARY;
SELECT * FROM VW_TOP_BIDDERS;
SELECT * FROM VW_ARTWORK_INVENTORY;
