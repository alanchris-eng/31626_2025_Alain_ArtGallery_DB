/*
============================================================
 Project      : Digital Art Gallery & Auction Bidding Platform
 Database     : Alain_ArtGallery_DB (Oracle Database Free, service: orclpdb)
 Student ID   : 31626/2025
 Student Name : Ndayishimiye Alain Christian
 Course       : DPR400210 - Database Programming (Capstone)
 Phase        : IV (Database Creation) + V (Table Implementation)
============================================================
*/

-- ============================================================
-- PHASE IV: DATABASE / USER CREATION
-- In SQL Developer, connect as "system" first:
--   Hostname: localhost | Port: 1521 | Service name: orclpdb
-- Open a SQL Worksheet on that connection and run this section.
-- ============================================================

CREATE USER Alain_ArtGallery_DB IDENTIFIED BY ArtGallery#2025;

GRANT CONNECT, RESOURCE TO Alain_ArtGallery_DB;
GRANT CREATE VIEW TO Alain_ArtGallery_DB;
GRANT CREATE SEQUENCE TO Alain_ArtGallery_DB;
GRANT CREATE TRIGGER TO Alain_ArtGallery_DB;
GRANT CREATE PROCEDURE TO Alain_ArtGallery_DB;
GRANT UNLIMITED TABLESPACE TO Alain_ArtGallery_DB;

-- ============================================================
-- Now create a NEW connection in SQL Developer for
-- Alain_ArtGallery_DB / ArtGallery#2025 (same host/port/service),
-- open a worksheet on THAT connection, and run everything below.
-- ============================================================


-- ============================================================
-- PHASE V: TABLE IMPLEMENTATION
-- ============================================================

DROP TABLE AUDIT_LOG PURGE;
DROP TABLE PAYMENT PURGE;
DROP TABLE PROVENANCE_RECORD PURGE;
DROP TABLE BID PURGE;
DROP TABLE AUCTION PURGE;
DROP TABLE ARTWORK PURGE;
DROP TABLE BIDDER PURGE;
DROP TABLE ARTIST PURGE;
DROP TABLE PUBLIC_HOLIDAY PURGE;

-- ------------------------------------------------------------
-- ARTIST
-- ------------------------------------------------------------
CREATE TABLE ARTIST (
    ArtistID        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    Name            VARCHAR2(100) NOT NULL,
    Bio             VARCHAR2(1000),
    VerifiedStatus  CHAR(1) DEFAULT 'N' NOT NULL,
    ContactEmail    VARCHAR2(100) UNIQUE NOT NULL,
    JoinDate        DATE DEFAULT SYSDATE,
    CONSTRAINT chk_artist_verified CHECK (VerifiedStatus IN ('Y','N'))
);

-- ------------------------------------------------------------
-- BIDDER
-- ------------------------------------------------------------
CREATE TABLE BIDDER (
    BidderID        NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    Name            VARCHAR2(100) NOT NULL,
    Email           VARCHAR2(100) UNIQUE NOT NULL,
    Phone           VARCHAR2(20),
    RegisteredDate  DATE DEFAULT SYSDATE
);

-- ------------------------------------------------------------
-- ARTWORK
-- ------------------------------------------------------------
CREATE TABLE ARTWORK (
    ArtworkID     NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ArtistID      NUMBER NOT NULL,
    Title         VARCHAR2(150) NOT NULL,
    Medium        VARCHAR2(50),
    YearCreated   NUMBER(4),
    StartingPrice NUMBER(12,2) NOT NULL,
    Status        VARCHAR2(20) DEFAULT 'Available' NOT NULL,
    CONSTRAINT fk_artwork_artist FOREIGN KEY (ArtistID) REFERENCES ARTIST(ArtistID),
    CONSTRAINT chk_artwork_price CHECK (StartingPrice > 0),
    CONSTRAINT chk_artwork_status CHECK (Status IN ('Available','InAuction','Sold'))
);

-- ------------------------------------------------------------
-- AUCTION
-- ------------------------------------------------------------
CREATE TABLE AUCTION (
    AuctionID         NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ArtworkID         NUMBER NOT NULL,
    StartTime         TIMESTAMP NOT NULL,
    EndTime           TIMESTAMP NOT NULL,
    ReservePrice      NUMBER(12,2) NOT NULL,
    CurrentHighestBid NUMBER(12,2) DEFAULT 0,
    WinningBidderID   NUMBER,
    Status            VARCHAR2(20) DEFAULT 'Scheduled' NOT NULL,
    CONSTRAINT fk_auction_artwork FOREIGN KEY (ArtworkID) REFERENCES ARTWORK(ArtworkID),
    CONSTRAINT fk_auction_bidder FOREIGN KEY (WinningBidderID) REFERENCES BIDDER(BidderID),
    CONSTRAINT chk_auction_status CHECK (Status IN ('Scheduled','Live','Closed')),
    CONSTRAINT chk_auction_dates CHECK (EndTime > StartTime)
);

-- ------------------------------------------------------------
-- BID
-- ------------------------------------------------------------
CREATE TABLE BID (
    BidID     NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    AuctionID NUMBER NOT NULL,
    BidderID  NUMBER NOT NULL,
    BidAmount NUMBER(12,2) NOT NULL,
    BidTime   TIMESTAMP DEFAULT SYSTIMESTAMP,
    CONSTRAINT fk_bid_auction FOREIGN KEY (AuctionID) REFERENCES AUCTION(AuctionID),
    CONSTRAINT fk_bid_bidder FOREIGN KEY (BidderID) REFERENCES BIDDER(BidderID),
    CONSTRAINT chk_bid_amount CHECK (BidAmount > 0)
);

-- ------------------------------------------------------------
-- PAYMENT
-- ------------------------------------------------------------
CREATE TABLE PAYMENT (
    PaymentID     NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    AuctionID     NUMBER NOT NULL UNIQUE,
    BidderID      NUMBER NOT NULL,
    Amount        NUMBER(12,2) NOT NULL,
    PaymentDate   DATE DEFAULT SYSDATE,
    PaymentMethod VARCHAR2(20) NOT NULL,
    CONSTRAINT fk_payment_auction FOREIGN KEY (AuctionID) REFERENCES AUCTION(AuctionID),
    CONSTRAINT fk_payment_bidder FOREIGN KEY (BidderID) REFERENCES BIDDER(BidderID),
    CONSTRAINT chk_payment_method CHECK (PaymentMethod IN ('Card','BankTransfer','MobileMoney'))
);

-- ------------------------------------------------------------
-- PROVENANCE_RECORD
-- ------------------------------------------------------------
CREATE TABLE PROVENANCE_RECORD (
    ProvenanceID     NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ArtworkID        NUMBER NOT NULL,
    OwnerName        VARCHAR2(100) NOT NULL,
    TransferDate     DATE DEFAULT SYSDATE,
    CertificateNumber VARCHAR2(50) UNIQUE NOT NULL,
    CONSTRAINT fk_provenance_artwork FOREIGN KEY (ArtworkID) REFERENCES ARTWORK(ArtworkID)
);

-- ------------------------------------------------------------
-- PUBLIC_HOLIDAY (reference table for business-rule trigger)
-- ------------------------------------------------------------
CREATE TABLE PUBLIC_HOLIDAY (
    HolidayDate   DATE PRIMARY KEY,
    Description   VARCHAR2(100) NOT NULL
);

-- ------------------------------------------------------------
-- AUDIT_LOG
-- ------------------------------------------------------------
CREATE TABLE AUDIT_LOG (
    AuditID       NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    TableName     VARCHAR2(50) NOT NULL,
    Operation     VARCHAR2(10) NOT NULL,
    ChangedBy     VARCHAR2(50) DEFAULT USER,
    ChangeDate    TIMESTAMP DEFAULT SYSTIMESTAMP,
    Details       VARCHAR2(4000)
);

COMMIT;


-- ============================================================
-- SAMPLE DATA
-- ============================================================

-- Artists
INSERT INTO ARTIST (Name, Bio, VerifiedStatus, ContactEmail) VALUES
    ('Diane Uwimana', 'Contemporary painter known for abstract cityscapes', 'Y', 'diane.uwimana@example.com');
INSERT INTO ARTIST (Name, Bio, VerifiedStatus, ContactEmail) VALUES
    ('Emmanuel Rugamba', 'Sculptor working primarily in bronze and wood', 'Y', 'emmanuel.rugamba@example.com');
INSERT INTO ARTIST (Name, Bio, VerifiedStatus, ContactEmail) VALUES
    ('Solange Keza', 'Digital artist exploring African futurism', 'N', 'solange.keza@example.com');

-- Bidders
INSERT INTO BIDDER (Name, Email, Phone) VALUES ('Jean Mugisha', 'jean.mugisha@example.com', '0788111222');
INSERT INTO BIDDER (Name, Email, Phone) VALUES ('Aline Uwase', 'aline.uwase@example.com', '0788222333');
INSERT INTO BIDDER (Name, Email, Phone) VALUES ('Eric Habimana', 'eric.habimana@example.com', '0788333444');

-- Artworks (ArtistID references insert order 1-3)
INSERT INTO ARTWORK (ArtistID, Title, Medium, YearCreated, StartingPrice) VALUES
    (1, 'City at Dusk', 'Oil on Canvas', 2024, 500000);
INSERT INTO ARTWORK (ArtistID, Title, Medium, YearCreated, StartingPrice) VALUES
    (2, 'Ancestral Form', 'Bronze Sculpture', 2023, 800000);
INSERT INTO ARTWORK (ArtistID, Title, Medium, YearCreated, StartingPrice) VALUES
    (1, 'Kigali Mornings', 'Acrylic on Canvas', 2025, 350000);

-- Public Holidays 2026
INSERT INTO PUBLIC_HOLIDAY (HolidayDate, Description) VALUES (DATE '2026-01-01', 'New Year');
INSERT INTO PUBLIC_HOLIDAY (HolidayDate, Description) VALUES (DATE '2026-07-04', 'Liberation Day');
INSERT INTO PUBLIC_HOLIDAY (HolidayDate, Description) VALUES (DATE '2026-12-25', 'Christmas Day');

COMMIT;

-- ============================================================
-- Quick verification
-- ============================================================
SELECT table_name FROM user_tables ORDER BY table_name;
SELECT * FROM ARTIST;
SELECT * FROM ARTWORK;
