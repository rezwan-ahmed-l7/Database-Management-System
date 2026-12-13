DROP DATABASE IF EXISTS University;
CREATE DATABASE University;
USE University;

CREATE TABLE Manager(
    ID INT PRIMARY KEY,
    Name VARCHAR(50)
);

INSERT INTO Manager (ID, Name)
VALUES
(1, 'Karim'),
(2, 'Rahim'),
(3, 'Jamal');

CREATE TABLE Employee(
    ID INT PRIMARY KEY,
    Name VARCHAR(50)
);

INSERT INTO Employee (ID, Name)
VALUES
(101, 'Abir'),
(102, 'Badhon'),
(103, 'Fahim'),
(104, 'Karim');

-- UNION Example
SELECT Name FROM Manager
UNION All					-- Duplicates
SELECT Name FROM Employee;