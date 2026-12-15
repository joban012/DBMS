-- TAKOPI DBMS PROJECT - MYSQL WORKBENCH COMPLETE SCRIPT
-- Based on the uploaded Takopi Case Study PDF (Phases 2, 3 and 4)
-- Run in MySQL Workbench. This creates the schema, sample records,
-- verification queries, 2 cursor procedures, 2 regular procedures,
-- 2 functions and 2 triggers.
-- Note: Run the schema + sample-data section first. Stored programs follow.
-- If rerunning on an existing database, this script drops and recreates takopi_db.

DROP DATABASE IF EXISTS takopi_db;
CREATE DATABASE takopi_db;
USE takopi_db;

-- ===================== TABLE CREATION =====================
CREATE TABLE Student (
    Student_ID INT PRIMARY KEY AUTO_INCREMENT,
    Chitkara_Email VARCHAR(100) NOT NULL UNIQUE,
    OTP_Verified BOOLEAN NOT NULL DEFAULT FALSE,
    Hostel_Block VARCHAR(20) NOT NULL,
    Room_Number VARCHAR(10) NOT NULL,
    Registration_Date DATE NOT NULL DEFAULT CURRENT_DATE,
    Account_Status VARCHAR(10) NOT NULL DEFAULT 'Active',
    CHECK (Account_Status IN ('Active','Blocked'))
);

CREATE TABLE Seller (
    Seller_ID INT PRIMARY KEY AUTO_INCREMENT,
    Student_ID INT NOT NULL UNIQUE,
    Seller_Registration_Date DATE NOT NULL DEFAULT CURRENT_DATE,
    Seller_Bio VARCHAR(255),
    FOREIGN KEY (Student_ID) REFERENCES Student(Student_ID)
);

CREATE TABLE Admin (
    Admin_ID INT PRIMARY KEY AUTO_INCREMENT,
    Admin_Email VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE Category (
    Category_ID INT PRIMARY KEY AUTO_INCREMENT,
    Category_Name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE Listing (
    Listing_ID INT PRIMARY KEY AUTO_INCREMENT,
    Seller_ID INT NOT NULL,
    Category_ID INT NOT NULL,
    Title VARCHAR(100) NOT NULL,
    Price DECIMAL(8,2) NOT NULL,
    Description VARCHAR(500),
    Listing_Status VARCHAR(15) NOT NULL DEFAULT 'Available',
    Posted_Date DATE NOT NULL DEFAULT CURRENT_DATE,
    CHECK (Price > 0),
    CHECK (Listing_Status IN ('Available','Sold Out','Paused')),
    FOREIGN KEY (Seller_ID) REFERENCES Seller(Seller_ID),
    FOREIGN KEY (Category_ID) REFERENCES Category(Category_ID)
);

-- Separate table for the multivalued Listing.Photo attribute
CREATE TABLE Listing_Photo (
    Photo_ID INT PRIMARY KEY AUTO_INCREMENT,
    Listing_ID INT NOT NULL,
    Photo_URL VARCHAR(255) NOT NULL,
    FOREIGN KEY (Listing_ID) REFERENCES Listing(Listing_ID) ON DELETE CASCADE
);

-- "Order" is reserved in SQL, so table is named Orders
CREATE TABLE Orders (
    Order_ID INT PRIMARY KEY AUTO_INCREMENT,
    Buyer_ID INT NOT NULL,
    Order_Date DATE NOT NULL DEFAULT CURRENT_DATE,
    Order_Status VARCHAR(20) NOT NULL DEFAULT 'Placed',
    CHECK (Order_Status IN ('Placed','Accepted','Out for Delivery','Delivered')),
    FOREIGN KEY (Buyer_ID) REFERENCES Student(Student_ID)
);

-- Weak entity / junction table for Order-to-Listing many-to-many relationship
CREATE TABLE Order_Item (
    Order_ID INT NOT NULL,
    Item_No INT NOT NULL,
    Listing_ID INT NOT NULL,
    Quantity INT NOT NULL,
    Price_At_Order DECIMAL(8,2) NOT NULL,
    PRIMARY KEY (Order_ID, Item_No),
    CHECK (Quantity >= 1),
    CHECK (Price_At_Order >= 0),
    FOREIGN KEY (Order_ID) REFERENCES Orders(Order_ID) ON DELETE CASCADE,
    FOREIGN KEY (Listing_ID) REFERENCES Listing(Listing_ID)
);

CREATE TABLE Payment (
    Payment_ID INT PRIMARY KEY AUTO_INCREMENT,
    Order_ID INT NOT NULL UNIQUE,
    Razorpay_Transaction_ID VARCHAR(50) NOT NULL UNIQUE,
    Amount DECIMAL(8,2) NOT NULL,
    Payment_Status VARCHAR(10) NOT NULL DEFAULT 'Pending',
    Payment_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,