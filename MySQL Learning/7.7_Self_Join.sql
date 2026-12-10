DROP DATABASE IF EXISTS Room;
CREATE DATABASE Room;
USE Room;

CREATE TABLE People(
    ID INT PRIMARY KEY,
    Name VARCHAR(50),
    City VARCHAR(50)
);

INSERT INTO People (ID, Name, City)
VALUES
(101, 'Alif', 'Rangpur'),
(102, 'Nice', 'Dinajpur'),
(103, 'Sahin', 'Dhaka'),
(104, 'Ripon', 'Dinajpur'),
(105, 'Prince', 'Dhaka'),
(106, 'Nayeem', 'Chittagong'),
(107, 'Rafi', 'Khulna'),
(108, 'Imran', 'Rangpur');

SELECT 
    A.Name AS Student1,
    B.Name AS Student2,
    A.City
FROM People AS A
JOIN People AS B
ON A.City = B.City
AND A.ID < B.ID;