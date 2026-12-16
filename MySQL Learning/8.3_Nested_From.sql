DROP DATABASE IF EXISTS Room;
CREATE DATABASE Room;
USE Room;

CREATE TABLE People(
    ID INT PRIMARY KEY,
    Name VARCHAR(50),
    Marks INT NOT NULL,
    Grade VARCHAR(1),
    City VARCHAR(50)
);

INSERT INTO People (ID, Name, Marks, Grade, City)
VALUES
(101, 'Alif', 30, 'F', 'Rangpur'),
(102, 'Nice', 45, 'D', 'Dinajpur'),
(103, 'Sahin', 55, 'C', 'Dhaka'),
(104, 'Ripon', 68, 'B', 'Dinajpur'),
(105, 'Prince', 89, 'A', 'Dhaka'),
(106, 'Nayeem', 72, 'A', 'Chittagong'),
(107, 'Rafi', 39, 'F', 'Khulna'),
(108, 'Imran', 81, 'A', 'Rangpur'),
(109, 'Tanvir', 60, 'B', 'Barisal'),
(110, 'Fahim', 47, 'D', 'Sylhet');

SELECT * FROM People;

SELECT p.ID, p.Name, p.Marks
FROM People AS P,(						-- Nested Query From
	SELECT AVG(Marks) AS Avg_Marks 
    FROM People) AS a
WHERE p.Marks > a.Avg_Marks;