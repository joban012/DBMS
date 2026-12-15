USE takopi_db;

DROP PROCEDURE IF EXISTS SellerListingReport;

DELIMITER $$

CREATE PROCEDURE SellerListingReport()
BEGIN

    DECLARE v_seller_id INT;
    DECLARE v_student_id INT;
    DECLARE v_total_listings INT;
    DECLARE v_done INT DEFAULT 0;

    DECLARE seller_cursor CURSOR FOR
        SELECT Seller_ID, Student_ID
        FROM Seller;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SELECT 'An error occurred while generating the report.'
        AS Error_Message;
    END;

    DROP TEMPORARY TABLE IF EXISTS Seller_Report;

    CREATE TEMPORARY TABLE Seller_Report (
        Seller_ID INT,
        Student_ID INT,
        Total_Listings INT
    );

    OPEN seller_cursor;

    seller_loop: LOOP

        FETCH seller_cursor
        INTO v_seller_id, v_student_id;

        IF v_done = 1 THEN
            LEAVE seller_loop;
        END IF;

        SELECT COUNT(*)
        INTO v_total_listings
        FROM Listing
        WHERE Seller_ID = v_seller_id;

        INSERT INTO Seller_Report
        VALUES (v_seller_id, v_student_id, v_total_listings);

    END LOOP;

    CLOSE seller_cursor;

    SELECT * FROM Seller_Report;

END $$

DELIMITER ;

CALL SellerListingReport();



USE takopi_db;

DROP PROCEDURE IF EXISTS PendingReportsReview;

DELIMITER $$

CREATE PROCEDURE PendingReportsReview()
BEGIN
    DECLARE v_report_id INT;
    DECLARE v_reporter_id INT;
    DECLARE v_reason VARCHAR(255);
    DECLARE v_done INT DEFAULT 0;

    DECLARE report_cursor CURSOR FOR
        SELECT Report_ID, Reporter_ID, Reason
        FROM Report
        WHERE Report_Status = 'Pending';

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SELECT 'An error occurred while retrieving pending reports.'
        AS Error_Message;
    END;

    DROP TEMPORARY TABLE IF EXISTS Pending_Report_Result;

    CREATE TEMPORARY TABLE Pending_Report_Result (
        Report_ID INT,
        Reporter_ID INT,
        Reason VARCHAR(255)
    );

    OPEN report_cursor;

    report_loop: LOOP

        FETCH report_cursor
        INTO v_report_id, v_reporter_id, v_reason;

        IF v_done = 1 THEN
            LEAVE report_loop;
        END IF;

        INSERT INTO Pending_Report_Result
        VALUES (v_report_id, v_reporter_id, v_reason);

    END LOOP;

    CLOSE report_cursor;

    SELECT * FROM Pending_Report_Result;

END $$

DELIMITER ;


CALL PendingReportsReview();




USE takopi_db;

DROP PROCEDURE IF EXISTS UpdateListingStatus;

DELIMITER $$

CREATE PROCEDURE UpdateListingStatus(
    IN p_listing_id INT,
    IN p_new_status VARCHAR(20),
    OUT p_message VARCHAR(100)
)
BEGIN
    DECLARE v_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_message = 'An error occurred while updating the listing.';
    END;

    SELECT COUNT(*)
    INTO v_count
    FROM Listing
    WHERE Listing_ID = p_listing_id;

    IF v_count = 0 THEN
        SET p_message = 'Listing ID does not exist.';

    ELSEIF p_new_status NOT IN ('Available', 'Sold Out', 'Paused') THEN
        SET p_message = 'Invalid listing status.';

    ELSE
        UPDATE Listing
        SET Listing_Status = p_new_status
        WHERE Listing_ID = p_listing_id;

        SET p_message = 'Listing status updated successfully.';
    END IF;

END $$

DELIMITER ;

SELECT Listing_ID, Title, Listing_Status
FROM Listing;

CALL UpdateListingStatus(1, 'Paused', @message);

SELECT @message AS Result;

SELECT Listing_ID, Title, Listing_Status
FROM Listing
WHERE Listing_ID = 1;


USE takopi_db;

DROP PROCEDURE IF EXISTS ReviewStudentReport;

DELIMITER $$

CREATE PROCEDURE ReviewStudentReport(
    IN p_report_id INT,
    IN p_admin_id INT,
    IN p_new_status VARCHAR(15),
    OUT p_message VARCHAR(150)
)
BEGIN
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_admin_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_message = 'An error occurred while reviewing the report.';
    END;

    SELECT COUNT(*)
    INTO v_count
    FROM Report
    WHERE Report_ID = p_report_id;

    SELECT COUNT(*)
    INTO v_admin_count
    FROM Admin
    WHERE Admin_ID = p_admin_id;

    IF v_count = 0 THEN
        SET p_message = 'Report ID does not exist.';

    ELSEIF v_admin_count = 0 THEN
        SET p_message = 'Admin ID does not exist.';

    ELSEIF p_new_status NOT IN ('Reviewed', 'Action Taken') THEN
        SET p_message = 'Invalid report status.';

    ELSE
        UPDATE Report
        SET Report_Status = p_new_status,
            Reviewed_By = p_admin_id
        WHERE Report_ID = p_report_id;

        SET p_message = 'Report reviewed successfully.';
    END IF;

END $$

DELIMITER ;

SELECT Report_ID, Reason, Report_Status, Reviewed_By
FROM Report;

SELECT Admin_ID, Admin_Email
FROM Admin;

CALL ReviewStudentReport(1, 1, 'Action Taken', @message);

SELECT @message AS Result;

SELECT Report_ID, Reason, Report_Status, Reviewed_By
FROM Report
WHERE Report_ID = 1;

USE takopi_db;

DROP FUNCTION IF EXISTS CalculateOrderAmount;

DELIMITER $$

CREATE FUNCTION CalculateOrderAmount(p_order_id INT)
RETURNS DECIMAL(10,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10,2) DEFAULT 0;
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_count
    FROM Orders
    WHERE Order_ID = p_order_id;

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Order ID does not exist.';
    END IF;

    SELECT COALESCE(SUM(Quantity * Price_At_Order), 0)
    INTO v_total
    FROM Order_Item
    WHERE Order_ID = p_order_id;

    RETURN v_total;

END $$

DELIMITER ;


SELECT * FROM Orders;

SELECT CalculateOrderAmount(1) AS Total_Order_Amount;



USE takopi_db;

DROP FUNCTION IF EXISTS CountSellerListings;
DELIMITER $$
CREATE FUNCTION CountSellerListings(p_seller_id INT)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_seller_count INT DEFAULT 0;
    DECLARE v_total INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_seller_count
    FROM Seller
    WHERE Seller_ID = p_seller_id;

    IF v_seller_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Seller ID does not exist.';
    END IF;

    SELECT COUNT(*)
    INTO v_total
    FROM Listing
    WHERE Seller_ID = p_seller_id;

    RETURN v_total;
END $$
DELIMITER ;

SELECT Seller_ID, Student_ID FROM Seller;

SELECT CountSellerListings(1) AS Total_Listings;

SELECT Seller_ID, Student_ID, CountSellerListings(Seller_ID) AS Total_Listings
FROM Seller;

SELECT CountSellerListings(999) AS Total_Listings;



USE takopi_db;
DROP TRIGGER IF EXISTS ValidateOrderBeforeInsert;
DELIMITER $$
CREATE TRIGGER ValidateOrderBeforeInsert
BEFORE INSERT ON Orders
FOR EACH ROW
BEGIN
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_status VARCHAR(10);
    DECLARE v_otp BOOLEAN;
    SELECT COUNT(*)
    INTO v_count
    FROM Student
    WHERE Student_ID = NEW.Buyer_ID;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Buyer does not exist.';
    END IF;
    SELECT Account_Status, OTP_Verified
    INTO v_status, v_otp
    FROM Student
    WHERE Student_ID = NEW.Buyer_ID;
    IF v_status = 'Blocked' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Blocked student cannot place an order.';
    ELSEIF v_otp = FALSE THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Unverified student cannot place an order.';
    END IF;
END $$
DELIMITER ;


INSERT INTO Student (Chitkara_Email, OTP_Verified, Hostel_Block, Room_Number)
VALUES ('test.student@chitkara.edu.in', FALSE, 'A', '101');

SELECT Student_ID, Chitkara_Email, OTP_Verified, Account_Status
FROM Student
WHERE Chitkara_Email = 'test.student@chitkara.edu.in';

INSERT INTO Orders (Buyer_ID)
VALUES ((SELECT Student_ID FROM Student WHERE Chitkara_Email = 'test.student@chitkara.edu.in'));



UPDATE Student
SET OTP_Verified = TRUE, Account_Status = 'Blocked'
WHERE Chitkara_Email = 'test.student@chitkara.edu.in';

INSERT INTO Orders (Buyer_ID)
VALUES ((SELECT Student_ID FROM Student WHERE Chitkara_Email = 'test.student@chitkara.edu.in'));


UPDATE Student
SET Account_Status = 'Active'
WHERE Chitkara_Email = 'test.student@chitkara.edu.in';

INSERT INTO Orders (Buyer_ID)
VALUES ((SELECT Student_ID FROM Student WHERE Chitkara_Email = 'test.student@chitkara.edu.in'));

SELECT * FROM Orders
WHERE Buyer_ID = (SELECT Student_ID FROM Student WHERE Chitkara_Email = 'test.student@chitkara.edu.in');


DELETE FROM Orders
WHERE Buyer_ID = (SELECT Student_ID FROM Student WHERE Chitkara_Email = 'test.student@chitkara.edu.in');



USE takopi_db;

DROP TRIGGER IF EXISTS BlockStudentAfterReportAction;

DELIMITER $$

CREATE TRIGGER BlockStudentAfterReportAction
AFTER UPDATE ON Report
FOR EACH ROW
BEGIN
    IF NEW.Report_Status = 'Action Taken'
       AND OLD.Report_Status <> 'Action Taken' THEN

        UPDATE Student
        SET Account_Status = 'Blocked'
        WHERE Student_ID = NEW.Reported_ID;

    END IF;
END $$

DELIMITER ;

SELECT Student_ID, Chitkara_Email, Account_Status FROM Student;
SELECT Admin_ID, Admin_Email FROM Admin;

INSERT INTO Report (Reporter_ID, Reported_ID, Reason)
VALUES (
    (SELECT MIN(Student_ID) FROM Student WHERE Chitkara_Email <> 'test.student@chitkara.edu.in'),
    (SELECT Student_ID FROM Student WHERE Chitkara_Email = 'test.student@chitkara.edu.in'),
    'Test report for trigger demonstration'
);


UPDATE Student
SET Account_Status = 'Active'
WHERE Chitkara_Email = 'test.student@chitkara.edu.in';

SELECT Student_ID, Chitkara_Email, Account_Status
FROM Student
WHERE Chitkara_Email = 'test.student@chitkara.edu.in';



UPDATE Report
SET Report_Status = 'Action Taken'
WHERE Reason = 'Test report for trigger demonstration';


SELECT Student_ID, Chitkara_Email, Account_Status
FROM Student
WHERE Chitkara_Email = 'test.student@chitkara.edu.in';
SET SQL_SAFE_UPDATES = 0;

DELETE FROM Report
WHERE Reason = 'Test report for trigger demonstration';

DELETE FROM Student
WHERE Chitkara_Email = 'test.student@chitkara.edu.in';

SET SQL_SAFE_UPDATES = 1;

SELECT * FROM Orders
WHERE Buyer_ID = (SELECT Student_ID FROM Student WHERE Chitkara_Email = 'test.student@chitkara.edu.in');

SELECT * FROM Report
WHERE Reported_ID = (SELECT Student_ID FROM Student WHERE Chitkara_Email = 'test.student@chitkara.edu.in');